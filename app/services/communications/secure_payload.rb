# frozen_string_literal: true

module Communications
  # Encrypts OTP inspection payloads for Dev Lab / local adapter inspection only.
  module SecurePayload
    module_function

    def encrypt(plaintext)
      return nil if plaintext.blank?

      encryptor.encrypt_and_sign(plaintext.to_s)
    end

    def decrypt(ciphertext)
      return nil if ciphertext.blank?

      encryptor.decrypt_and_verify(ciphertext)
    rescue ActiveSupport::MessageEncryptor::InvalidMessage
      nil
    end

    def encryptor
      @encryptor ||= ActiveSupport::MessageEncryptor.new(derived_key, cipher: "aes-256-gcm")
    end

    def derived_key
      ActiveSupport::KeyGenerator.new(Rails.application.secret_key_base).generate_key("otp_inspection", 32)
    end
  end
end