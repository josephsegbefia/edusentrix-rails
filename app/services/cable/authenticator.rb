# frozen_string_literal: true

module Cable
  # Integration boundary for Action Cable identity.
  class Authenticator
    Identity = Data.define(:user, :membership)

    def self.resolve(request)
      new(request).resolve
    end

    def initialize(request)
      @request = request
    end

    def resolve
      test_identity = resolve_test_identity
      return test_identity if test_identity

      session_identity = resolve_session_identity
      return session_identity if session_identity

      return development_signed_identity if Rails.env.development?

      nil
    end

    private

    def resolve_test_identity
      return nil unless Rails.env.test?

      user_id = @request.params["test_user_id"].presence || @request.env["HTTP_X_TEST_USER_ID"]
      membership_id = @request.params["test_membership_id"].presence || @request.env["HTTP_X_TEST_MEMBERSHIP_ID"]
      return nil if user_id.blank?

      user = User.find_by(id: user_id, status: "active")
      return nil unless user

      membership = membership_id.present? ? Membership.find_by(id: membership_id, user_id: user.id) : nil
      membership = nil unless membership&.active? && membership.organisation&.active?
      membership = nil if membership&.school && !membership.school.active?
      Identity.new(user: user, membership: membership)
    end

    def resolve_session_identity
      token = session_cookie_token
      return nil if token.blank?

      Auth::SessionManager.resolve_identity(token)
    end

    def session_cookie_token
      if @request.respond_to?(:cookie_jar)
        @request.cookie_jar[Auth::SessionManager::COOKIE_NAME].presence
      end || @request.cookies[Auth::SessionManager::COOKIE_NAME].presence
    end

    def development_signed_identity
      token = @request.params["dev_cable_token"].presence
      return nil if token.blank?

      payload = Cable::DevToken.verify(token)
      return nil if payload.blank?

      user = User.find_by(id: payload[:user_id], status: "active")
      return nil unless user

      membership = if payload[:membership_id].present?
        Membership.find_by(id: payload[:membership_id], user_id: user.id)
      end

      Identity.new(user: user, membership: membership)
    end
  end
end