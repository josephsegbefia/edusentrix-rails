# frozen_string_literal: true

module Auth
  class OtpIssuer
    OTP_TTL = 10.minutes
    RESEND_COOLDOWN = 45.seconds
    MAX_ISSUES_PER_DESTINATION_HOUR = 8
    MAX_ISSUES_PER_IP_HOUR = 20

    class IssueError < StandardError
      attr_reader :code

      def initialize(message, code: :issue_failed)
        super(message)
        @code = code
      end
    end

    def issue!(
      destination:,
      purpose:,
      country_code: nil,
      user: nil,
      request: nil,
      correlation_id: nil
    )
      normalized = PhoneNormalizer.normalize!(destination, country_code: country_code || PhoneNormalizer.default_country_code)
      raise IssueError.new("invalid purpose", code: :invalid_purpose) unless OtpChallenge::PURPOSES.include?(purpose.to_s)

      enforce_rate_limits!(normalized.e164, request)
      enforce_resend_cooldown!(normalized.e164, purpose)

      now = Time.current
      code = generate_code
      challenge_id = SecureRandom.uuid

      challenge = OtpChallenge.create!(
        id: challenge_id,
        purpose: purpose,
        destination_e164: normalized.e164,
        country_code: normalized.country_code,
        code_digest: OtpDigest.digest(code: code, challenge_id: challenge_id),
        user: user,
        expires_at: now + OTP_TTL,
        last_sent_at: now,
        request_ip: request&.remote_ip,
        user_agent_digest: digest_user_agent(request&.user_agent),
        correlation_id: correlation_id.presence || Current.request_id,
        status: "pending"
      )

      store_dev_inspection_code(challenge, code)

      Communications::Dispatch.sms!(
        destination: challenge.destination_e164,
        template_key: "otp.#{purpose}",
        body: otp_message_body(code),
        category: Communications::Categories::PLATFORM_ESSENTIAL,
        source: challenge,
        correlation_id: challenge.correlation_id,
        idempotency_key: "otp:#{challenge.id}:issue",
        metadata: {
          "masked_destination" => mask_destination(challenge.destination_e164),
          "challenge_id" => challenge.id,
          "inspection_code" => code
        }
      )

      bump_rate_limits!(normalized.e164, request)
      challenge
    end

    private

    def generate_code
      format("%06d", SecureRandom.random_number(1_000_000))
    end

    def otp_message_body(code)
      "Your EduSentrix verification code is #{code}. It expires in #{OTP_TTL.in_minutes.to_i} minutes."
    end

    def mask_destination(e164)
      return e164 if e164.length < 8

      "#{e164[0, 4]}****#{e164[-3, 3]}"
    end

    def digest_user_agent(user_agent)
      return if user_agent.blank?

      Digest::SHA256.hexdigest(user_agent.to_s)
    end

    def store_dev_inspection_code(challenge, code)
      return unless Rails.env.development? || Rails.env.test?

      Rails.cache.write(dev_cache_key(challenge.id), code, expires_in: OTP_TTL)
    end

    def dev_cache_key(challenge_id)
      "otp_dev:#{challenge_id}"
    end

    def enforce_resend_cooldown!(destination, purpose)
      recent = OtpChallenge.where(destination_e164: destination, purpose: purpose)
        .where("last_sent_at > ?", RESEND_COOLDOWN.ago)
        .exists?
      raise IssueError.new("Please wait before requesting another code.", code: :cooldown) if recent
    end

    def enforce_rate_limits!(destination, request)
      dest_key = "otp_rate:dest:#{destination}"
      dest_count = Rails.cache.read(dest_key).to_i
      if dest_count >= MAX_ISSUES_PER_DESTINATION_HOUR
        raise IssueError.new("Too many verification attempts. Try again later.", code: :rate_limited)
      end

      return if request&.remote_ip.blank?

      ip_key = "otp_rate:ip:#{request.remote_ip}"
      ip_count = Rails.cache.read(ip_key).to_i
      if ip_count >= MAX_ISSUES_PER_IP_HOUR
        raise IssueError.new("Too many verification attempts. Try again later.", code: :rate_limited)
      end
    end

    def bump_rate_limits!(destination, request)
      dest_key = "otp_rate:dest:#{destination}"
      Rails.cache.write(dest_key, Rails.cache.read(dest_key).to_i + 1, expires_in: 1.hour)
      return if request&.remote_ip.blank?

      ip_key = "otp_rate:ip:#{request.remote_ip}"
      Rails.cache.write(ip_key, Rails.cache.read(ip_key).to_i + 1, expires_in: 1.hour)
    end
  end
end
