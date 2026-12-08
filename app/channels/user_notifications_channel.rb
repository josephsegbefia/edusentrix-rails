# frozen_string_literal: true

class UserNotificationsChannel < ApplicationCable::Channel
  def subscribed
    user_id = params[:user_id].presence || current_user&.id
    authorizer = Cable::SubscriptionAuthorizer.new(
      user: current_user,
      membership: current_membership
    )

    unless authorizer.allow_user_stream?(user_id)
      reject
      return
    end

    stream_from self.class.stream_name(user_id)
  end

  def self.stream_name(user_id)
    "user_notifications:user:#{user_id}"
  end
end
