# frozen_string_literal: true

module Notifications
  # Persistent in-app notifications. Separate from toasts, task progress, and external delivery.
  class Creator
    def create!(
      recipient:,
      category:,
      title:,
      body:,
      organisation: nil,
      school: nil,
      resource: nil,
      dedupe_key: nil,
      publish_event: true
    )
      notification = nil

      ActiveRecord::Base.transaction do
        notification = Notification.create!(
          recipient: recipient,
          organisation: organisation,
          school: school,
          category: category,
          title: title,
          body: body,
          resource_type: resource&.class&.name,
          resource_id: resource&.id,
          dedupe_key: dedupe_key
        )

        if publish_event
          Events::OutboxPublisher.new.publish!(
            event_type: "platform.notification.created",
            organisation: organisation,
            school: school,
            actor: Current.actor,
            resource: notification,
            payload: {
              "recipient_id" => recipient.id,
              "notification_id" => notification.id,
              "category" => category
            }
          )
        end
      end

      notification
    rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid => e
      raise unless dedupe_key.present? && e.message.match?(/dedupe|unique/i)

      Notification.find_by!(dedupe_key: dedupe_key)
    end
  end
end
