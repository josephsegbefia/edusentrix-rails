# frozen_string_literal: true

module ApplicationCable
  # Canonical realtime connection boundary for ED2-03 authentication.
  # Production rejects unidentified connections until auth is plugged in.
  # Test/dev use controlled identities only — not a production auth bypass.
  class Connection < ActionCable::Connection::Base
    identified_by :current_user, :current_membership

    def connect
      identity = Cable::Authenticator.resolve(request)
      reject_unauthorized_connection if identity.blank?

      self.current_user = identity.user
      self.current_membership = identity.membership
    end
  end
end
