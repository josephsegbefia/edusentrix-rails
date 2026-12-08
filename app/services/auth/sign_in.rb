# frozen_string_literal: true

module Auth
  class SignIn
    Result = Data.define(:ok, :user, :session_issue, :challenge, :error)

    # Public responses must not enumerate whether a phone exists.
    PUBLIC_START_MESSAGE = "If that number can receive codes, a verification message was sent."

    def start!(phone:, country_code:, request: nil)
      normalized = PhoneNormalizer.normalize!(phone, country_code: country_code)
      user = User.find_by(primary_phone_e164: normalized.e164, status: "active")

      if user&.phone_verified?
        challenge = OtpIssuer.new.issue!(
          destination: normalized.e164,
          purpose: "sign_in",
          country_code: normalized.country_code,
          user: user,
          request: request
        )
        Result.new(ok: true, user: user, session_issue: nil, challenge: challenge, error: nil)
      else
        # Issue a throwaway delayed no-op path: still apply rate limits via issuer against a synthetic
        # pending challenge only when user exists unverified — otherwise simulate success without leaking.
        begin
          OtpIssuer.new.issue!(
            destination: normalized.e164,
            purpose: "sign_in",
            country_code: normalized.country_code,
            user: user,
            request: request
          ) if user
        rescue OtpIssuer::IssueError
          # swallow for non-enumeration
        end
        Result.new(ok: true, user: nil, session_issue: nil, challenge: nil, error: nil)
      end
    rescue PhoneNormalizer::InvalidPhoneError
      Result.new(ok: false, user: nil, session_issue: nil, challenge: nil, error: :invalid_phone)
    rescue OtpIssuer::IssueError => e
      Result.new(ok: false, user: nil, session_issue: nil, challenge: nil, error: e.code)
    end

    def complete!(challenge_id:, code:, request: nil)
      verification = OtpVerifier.new.verify!(challenge_id: challenge_id, code: code, purpose: "sign_in")
      unless verification.success?
        return Result.new(ok: false, user: nil, session_issue: nil, challenge: verification.challenge, error: verification.error)
      end

      user = verification.challenge.user || User.find_by(primary_phone_e164: verification.challenge.destination_e164)
      if user.blank? || !user.active? || !user.phone_verified?
        return Result.new(ok: false, user: nil, session_issue: nil, challenge: verification.challenge, error: :inactive)
      end

      membership = user.memberships.active.includes(:organisation, :school, :campus).order(:created_at).first
      session_issue = SessionManager.create_session!(user: user, membership: membership, request: request)

      Audit::Recorder.new.record!(
        action: "auth.sign_in.completed",
        resource: user,
        actor: user,
        organisation: membership&.organisation,
        school: membership&.school,
        metadata: { "membership_id" => membership&.id }
      )

      Result.new(ok: true, user: user, session_issue: session_issue, challenge: verification.challenge, error: nil)
    end
  end
end
