# frozen_string_literal: true

module Auth
  class SessionManager
    COOKIE_NAME = "edusentrix_session"
    SLIDING_TTL = 30.days
    ABSOLUTE_TTL = 90.days

    SessionIssue = Data.define(:session, :raw_token)

    class << self
      def create_session!(user:, membership: nil, request: nil, rotate: true)
        rotate_sessions_for!(user) if rotate

        raw_token = SecureRandom.urlsafe_base64(32)
        now = Time.current

        session = AuthSession.create!(
          user: user,
          membership: membership,
          token_digest: token_digest(raw_token),
          ip: request&.remote_ip,
          user_agent_digest: digest_user_agent(request&.user_agent),
          expires_at: now + SLIDING_TTL,
          absolute_expires_at: now + ABSOLUTE_TTL,
          last_seen_at: now
        )

        SessionIssue.new(session: session, raw_token: raw_token)
      end

      def find_active_by_raw_token(raw_token)
        return if raw_token.blank?

        session = AuthSession.includes(membership: %i[organisation school campus]).find_by(token_digest: token_digest(raw_token))
        return unless session&.active?

        touch_last_seen!(session)
        session
      end

      def find_from_request(request, cookies = nil)
        cookie_jar = cookies || request.cookie_jar
        find_active_by_raw_token(cookie_jar[COOKIE_NAME])
      end

      def resolve_identity(raw_token)
        session = find_active_by_raw_token(raw_token)
        return if session.blank?

        user = session.user
        return if user.status != "active"

        membership = operable_membership(session.membership)
        Cable::Authenticator::Identity.new(user: user, membership: membership)
      end

      def switch_membership!(session:, membership:)
        raise ArgumentError, "membership required" if membership.blank?
        raise ArgumentError, "membership user mismatch" if membership.user_id != session.user_id
        raise ArgumentError, "membership inactive" unless membership.active?
        raise ArgumentError, "organisation inactive" unless membership.organisation.active?
        raise ArgumentError, "school inactive" if membership.school && !membership.school.active?

        session.update!(membership: membership)
        establish_current!(session.reload)
        session
      end

      def set_session_cookie(cookies, raw_token, request: nil)
        cookies[COOKIE_NAME] = {
          value: raw_token,
          httponly: true,
          secure: !(Rails.env.development? || Rails.env.test?),
          same_site: :lax,
          expires: ABSOLUTE_TTL.from_now,
          path: "/"
        }
      end

      def clear_session_cookie(cookies)
        cookies.delete(COOKIE_NAME, path: "/")
      end

      def revoke!(session)
        session.revoke! unless session.revoked_at?
      end

      def revoke_all_for_user!(user)
        AuthSession.where(user_id: user.id, revoked_at: nil).update_all(revoked_at: Time.current, updated_at: Time.current)
      end

      def establish_current!(session)
        user = session.user
        membership = operable_membership(session.membership)
        Current.establish!(
          actor: user,
          membership: membership,
          organisation: membership&.organisation,
          school: membership&.school,
          campus: membership&.campus,
          request_id: Current.request_id
        )
      end

      def token_digest(raw_token)
        OpenSSL::HMAC.hexdigest("SHA256", session_key, raw_token.to_s)
      end

      def operable_membership(membership)
        return if membership.blank?
        return unless membership.active?
        return unless membership.organisation&.active?
        return if membership.school && !membership.school.active?
        return if membership.campus && !membership.campus.active?

        membership
      end

      private

      def rotate_sessions_for!(user)
        revoke_all_for_user!(user)
      end

      def touch_last_seen!(session)
        now = Time.current
        return if session.last_seen_at && session.last_seen_at > 5.minutes.ago

        new_expires_at = [ session.expires_at, now + SLIDING_TTL ].min
        new_expires_at = [ new_expires_at, session.absolute_expires_at ].min
        session.update_columns(last_seen_at: now, expires_at: new_expires_at, updated_at: now)
      end

      def digest_user_agent(user_agent)
        return if user_agent.blank?

        Digest::SHA256.hexdigest(user_agent.to_s)
      end

      def session_key
        @session_key ||= ActiveSupport::KeyGenerator.new(Rails.application.secret_key_base).generate_key("auth_session", 32)
      end
    end
  end
end