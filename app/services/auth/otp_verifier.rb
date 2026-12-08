# frozen_string_literal: true

module Auth
  class OtpVerifier
    Result = Data.define(:ok, :challenge, :error) do
      def success?
        ok
      end
    end

    def verify!(challenge_id:, code:, purpose:)
      challenge = OtpChallenge.find_by(id: challenge_id)
      return failure(:not_found, challenge) unless challenge
      return failure(:purpose_mismatch, challenge) unless challenge.purpose == purpose.to_s

      refresh_expiry_status!(challenge)
      return failure(:expired, challenge) if challenge.status == "expired" || challenge.expires_at <= Time.current
      return failure(:locked, challenge) if challenge.status == "locked"
      return failure(:consumed, challenge) if challenge.consumed_at.present?

      if OtpDigest.verify(code: code.to_s.strip, challenge_id: challenge.id, digest: challenge.code_digest)
        consumed = consume!(challenge)
        return failure(:replay, challenge) unless consumed

        challenge.reload
        Rails.cache.delete("otp_dev:#{challenge.id}")
        success(challenge)
      else
        locked = register_failed_attempt!(challenge)
        failure(locked ? :locked : :invalid_code, challenge.reload)
      end
    end

    private

    def refresh_expiry_status!(challenge)
      return unless challenge.status == "pending" && challenge.expires_at <= Time.current

      challenge.update!(status: "expired")
    end

    def register_failed_attempt!(challenge)
      challenge.with_lock do
        challenge.reload
        return true if challenge.status == "locked"

        next_count = challenge.attempt_count + 1
        attrs = { attempt_count: next_count, updated_at: Time.current }
        if next_count >= challenge.max_attempts
          attrs[:status] = "locked"
        end
        challenge.update!(attrs)
        attrs[:status] == "locked"
      end
    end

    def consume!(challenge)
      rows = OtpChallenge.where(id: challenge.id, consumed_at: nil, status: "pending")
        .where("expires_at > ?", Time.current)
        .update_all(consumed_at: Time.current, status: "consumed", updated_at: Time.current)
      rows == 1
    end

    def success(challenge)
      Result.new(ok: true, challenge: challenge, error: nil)
    end

    def failure(error, challenge)
      Result.new(ok: false, challenge: challenge, error: error)
    end
  end
end