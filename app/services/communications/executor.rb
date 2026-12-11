# frozen_string_literal: true

module Communications
  # Performs one delivery attempt. OTP expiry and revoked sources are rechecked.
  class Executor
    class ExpiredCommunication < StandardError; end
    class AmbiguousOutcome < StandardError; end

    def perform!(delivery)
      delivery.with_lock do
        return delivery if DeliveryLifecycle.terminal?(delivery.status)
        return delivery if delivery.status == "processing" && delivery.processing_at && delivery.processing_at > 2.minutes.ago

        if delivery.status == "scheduled"
          DeliveryLifecycle.transition!(delivery, to: "queued", attrs: { available_at: Time.current })
        end

        unless delivery.status.in?(%w[pending queued failed unknown])
          return delivery
        end

        assert_not_expired!(delivery)
        revalidate_source!(delivery)

        DeliveryLifecycle.transition!(
          delivery,
          to: "processing",
          attrs: {
            processing_at: Time.current,
            attempt_count: delivery.attempt_count + 1,
            available_at: nil
          }
        )
      end

      body = delivery.decrypt_body.presence || ""
      transmit!(delivery, body)
      delivery.reload
    rescue ExpiredCommunication => error
      fail_delivery!(delivery, error, FailureClassifier::EXPIRED)
    rescue AmbiguousOutcome => error
      fail_delivery!(delivery, error, FailureClassifier::UNKNOWN_OUTCOME, status: "unknown")
    rescue StandardError => error
      failure = FailureClassifier.classify(error)
      fail_delivery!(delivery, error, failure)
      raise if delivery.operation_key.to_s.start_with?("auth.otp")
    end

    private

    def assert_not_expired!(delivery)
      return unless delivery.source_type == "OtpChallenge" && delivery.source_id.present?

      challenge = OtpChallenge.find_by(id: delivery.source_id)
      raise ExpiredCommunication, "OTP challenge missing" unless challenge
      raise ExpiredCommunication, "OTP challenge expired" if challenge.expires_at <= Time.current
      raise ExpiredCommunication, "OTP challenge no longer pending" unless challenge.status == "pending"
    end

    def revalidate_source!(delivery)
      return if delivery.operation_key.to_s.start_with?("auth.")
      return if delivery.organisation_id.blank?

      if delivery.source_type == "Invitation" && delivery.source_id.present?
        invitation = Invitation.find_by(id: delivery.source_id)
        raise ExpiredCommunication, "invitation no longer pending" unless invitation&.pending?
      end
    end

    def transmit!(delivery, body)
      case delivery.channel
      when "sms"
        result = SmsGateway.transmit_for_delivery!(delivery, body: body)
        apply_provider_result!(delivery, result)
      when "email"
        result = MailGateway.transmit_for_delivery!(delivery, body: body)
        apply_provider_result!(delivery, result)
      else
        raise ArgumentError, "unsupported channel=#{delivery.channel}"
      end
    rescue Net::OpenTimeout, Net::ReadTimeout, Errno::ECONNRESET
      raise AmbiguousOutcome, "provider timeout after possible acceptance"
    end

    def apply_provider_result!(delivery, result)
      status = result.fetch(:status)
      attrs = {
        provider: result[:provider],
        provider_message_id: result[:provider_message_id],
        metadata: delivery.metadata.merge(result[:metadata] || {}),
        last_error: nil,
        failure_class: nil
      }
      DeliveryLifecycle.transition!(delivery, to: status, attrs: attrs)
      UsageRecorder.record_estimated!(delivery) if status.in?(%w[simulated sandbox_accepted accepted])
    end

    def fail_delivery!(delivery, error, failure_class, status: nil)
      delivery.reload
      terminal = status || FailureClassifier.terminal_status(failure_class)
      retryable = FailureClassifier.retryable?(failure_class) && delivery.attempt_count < delivery.max_attempts

      if retryable && terminal == "failed"
        backoff = [ 2**delivery.attempt_count, 300 ].min.seconds
        DeliveryLifecycle.transition!(
          delivery,
          to: "failed",
          attrs: {
            failure_class: failure_class,
            last_error: error.to_s.truncate(500),
            available_at: Time.current + backoff,
            processing_at: nil
          }
        )
        Communications::DeliverJob.set(wait: backoff).perform_later(delivery.id)
      else
        to = retryable ? "unknown" : terminal
        to = terminal unless DeliveryLifecycle.allow?(delivery.status, to)
        to = "failed" unless DeliveryLifecycle.allow?(delivery.status, to)
        DeliveryLifecycle.transition!(
          delivery,
          to: to,
          attrs: {
            failure_class: failure_class,
            last_error: error.to_s.truncate(500),
            processing_at: nil
          }
        )
      end
      delivery
    end
  end
end
