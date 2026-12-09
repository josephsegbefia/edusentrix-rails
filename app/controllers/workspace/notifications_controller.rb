# frozen_string_literal: true

module Workspace
  class NotificationsController < BaseController
    def index
      return unless authorize_workspace!("notifications.read")

      set_page!(title: "Notifications", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Notifications" }
      ])
      @notifications = Notification.for_recipient(current_user)
                                   .where(organisation_id: [ nil, current_organisation.id ])
                                   .order(created_at: :desc)
                                   .limit(50)
    end

    def mark_read
      return unless authorize_workspace!("notifications.read")

      notification = Notification.for_recipient(current_user).find(params[:id])
      notification.mark_read!
      redirect_to workspace_notifications_path, notice: "Marked as read."
    rescue ActiveRecord::RecordNotFound
      redirect_to workspace_notifications_path, alert: "Notification not found."
    end

    def mark_all_read
      return unless authorize_workspace!("notifications.read")

      Notification.for_recipient(current_user).unread
                  .where(organisation_id: [ nil, current_organisation.id ])
                  .find_each(&:mark_read!)
      redirect_to workspace_notifications_path, notice: "All notifications marked as read."
    end
  end
end
