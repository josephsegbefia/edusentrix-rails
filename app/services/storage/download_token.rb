# frozen_string_literal: true

module Storage
  # Short-lived download authorization — signed id alone is insufficient.
  module DownloadToken
    PURPOSE = "institutional-file-download"
    TTL = 5.minutes

    module_function

    def issue(file:, user:, membership:, organisation:, school: nil)
      Rails.application.message_verifier("edusentrix/file-download").generate(
        {
          file_id: file.id,
          user_id: user.id,
          membership_id: membership.id,
          organisation_id: organisation.id,
          school_id: school&.id
        },
        purpose: PURPOSE,
        expires_in: TTL
      )
    end

    def verify(token)
      data = Rails.application.message_verifier("edusentrix/file-download").verify(token, purpose: PURPOSE)
      data.deep_symbolize_keys
    rescue ActiveSupport::MessageVerifier::InvalidSignature
      nil
    end
  end
end
