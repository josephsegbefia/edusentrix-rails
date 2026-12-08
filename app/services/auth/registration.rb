# frozen_string_literal: true

module Auth
  # School-owner registration: verify phone → create/attach global identity → session.
  # Does not create institutions (onboarding does). Does not merge on unverified contacts.
  class Registration
    Result = Data.define(:ok, :user, :session_issue, :challenge, :error, :existing)

    def start!(display_name:, phone:, country_code:, email: nil, request: nil)
      normalized = PhoneNormalizer.normalize!(phone, country_code: country_code)
      existing = User.find_by(primary_phone_e164: normalized.e164)

      if existing&.phone_verified?
        challenge = OtpIssuer.new.issue!(
          destination: normalized.e164,
          purpose: "sign_in",
          country_code: normalized.country_code,
          user: existing,
          request: request
        )
        return Result.new(ok: true, user: existing, session_issue: nil, challenge: challenge, error: nil, existing: true)
      end

      challenge = OtpIssuer.new.issue!(
        destination: normalized.e164,
        purpose: "registration",
        country_code: normalized.country_code,
        user: existing,
        request: request
      )

      Result.new(
        ok: true,
        user: existing,
        session_issue: nil,
        challenge: challenge,
        error: nil,
        existing: existing.present?
      )
    rescue PhoneNormalizer::InvalidPhoneError
      Result.new(ok: false, user: nil, session_issue: nil, challenge: nil, error: :invalid_phone, existing: false)
    rescue OtpIssuer::IssueError => e
      Result.new(ok: false, user: nil, session_issue: nil, challenge: nil, error: e.code, existing: false)
    end

    def complete!(challenge_id:, code:, display_name:, email: nil, request: nil)
      verification = OtpVerifier.new.verify!(challenge_id: challenge_id, code: code, purpose: "registration")
      unless verification.success?
        return Result.new(ok: false, user: nil, session_issue: nil, challenge: verification.challenge, error: verification.error, existing: false)
      end

      challenge = verification.challenge
      user = nil

      ActiveRecord::Base.transaction do
        user = User.find_by(primary_phone_e164: challenge.destination_e164)
        if user.nil?
          user = User.create!(
            display_name: display_name.to_s.strip.presence || "School owner",
            primary_phone_e164: challenge.destination_e164,
            primary_email: email.to_s.strip.downcase.presence,
            phone_verified_at: Time.current,
            status: "active"
          )
        else
          user.update!(
            display_name: display_name.to_s.strip.presence || user.display_name,
            primary_email: email.to_s.strip.downcase.presence || user.primary_email,
            phone_verified_at: Time.current,
            status: "active"
          )
        end

        challenge.update!(user: user)
        Audit::Recorder.new.record!(
          action: "auth.registration.completed",
          resource: user,
          actor: user,
          metadata: { "phone_country" => challenge.country_code }
        )
      end

      session_issue = SessionManager.create_session!(user: user, request: request)
      Result.new(ok: true, user: user, session_issue: session_issue, challenge: challenge, error: nil, existing: false)
    end
  end
end
