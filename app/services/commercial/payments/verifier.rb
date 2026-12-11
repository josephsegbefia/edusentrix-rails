# frozen_string_literal: true

module Commercial
  module Payments
    # Server-side payment verification. Browser success pages are never sufficient.
    class Verifier
      Error = Class.new(StandardError)
      Rejected = Class.new(Error)

      def call(payment:, provider_reference:, amount_minor:, currency:, event_id: nil)
        raise Rejected, "payment invoice missing" if payment.invoice.blank?
        raise Rejected, "currency mismatch" if currency.to_s.upcase != payment.currency
        raise Rejected, "amount mismatch" if amount_minor.to_i != payment.amount_minor
        raise Rejected, "invoice ownership mismatch" if payment.organisation_id != payment.invoice.organisation_id
        raise Rejected, "payment environment blocked" unless Environment.allow_activation_for?(payment)

        if event_id.present?
          consumer = "commercial.payments.#{payment.provider}"
          # event_processing_receipts.event_id is uuid — derive deterministic UUID from provider event.
          event_uuid = Digest::UUID.uuid_v5(Digest::UUID::OID_NAMESPACE, "#{consumer}:#{event_id}")
          existing = EventProcessingReceipt.find_by(event_id: event_uuid, consumer_key: consumer)
          if existing
            return payment if payment.verified?

            raise Rejected, "duplicate event without verified payment"
          end
          EventProcessingReceipt.create!(
            event_id: event_uuid,
            consumer_key: consumer,
            processed_at: Time.current
          )
        end

        return payment if payment.verified?

        adapter = adapter_for(payment.provider)
        result = adapter.verify(
          payment: payment,
          provider_reference: provider_reference,
          amount_minor: amount_minor,
          currency: currency
        )

        unless result.ok
          payment.update!(status: "mismatched", provider_payload: payment.provider_payload.merge("error" => result.error))
          raise Rejected, result.error
        end

        ApplicationRecord.transaction do
          payment.update!(
            status: "verified",
            verified_at: Time.current,
            provider_reference: result.provider_reference,
            provider_payload: payment.provider_payload.merge(result.payload.stringify_keys)
          )
          Activation.new.call(payment: payment)
        end

        payment
      end

      private

      def adapter_for(provider)
        case provider.to_s
        when "recorded" then Adapters::Recorded
        when "paystack" then Adapters::PaystackStub
        else
          raise Rejected, "unknown provider"
        end
      end
    end
  end
end
