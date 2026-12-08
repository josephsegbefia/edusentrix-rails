# frozen_string_literal: true

module Auth
  module OtpDigest
    module_function

    def digest(code:, challenge_id:)
      OpenSSL::HMAC.hexdigest("SHA256", hmac_key, [ challenge_id, code.to_s ].join(":"))
    end

    def verify(code:, challenge_id:, digest:)
      return false if digest.blank?

      expected = digest(code: code, challenge_id: challenge_id)
      ActiveSupport::SecurityUtils.secure_compare(expected, digest)
    end

    def hmac_key
      @hmac_key ||= ActiveSupport::KeyGenerator.new(Rails.application.secret_key_base).generate_key("otp", 32)
    end
  end
end