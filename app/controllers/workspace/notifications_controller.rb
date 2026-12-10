# frozen_string_literal: true

module Workspace
  class NotificationsController < BaseController
    def index
      return unless authorize_workspace!("notifications.read")

      set_page!(title: "Notifications", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Notifications" }
      ])
      @directory = Notifications::Directory.new(scope: notification_scope, params: params)
    end

    def mark_read
      return unless authorize_workspace!("notifications.read")

      notification = notification_scope.find(params[:id])
      notification.mark_read!
      redirect_to notification_return_path, notice: "Marked as read."
    rescue ActiveRecord::RecordNotFound
      redirect_to workspace_notifications_path, alert: "Notification not found."
    end

    def mark_all_read
      return unless authorize_workspace!("notifications.read")

      notification_scope.unread.find_each(&:mark_read!)
      redirect_to notification_return_path, notice: "All notifications marked as read."
    end

    private

    def notification_scope
      Notification.for_recipient(current_user).where(organisation_id: [ nil, current_organisation.id ])
    end

    def notification_return_path
      return workspace_notifications_path if params.slice(:tab, :q, :category, :page, :filters).values.all?(&:blank?)

      directory = Notifications::Directory.new(scope: notification_scope, params: params)
      workspace_notifications_path(directory.query_params)
    end
  end
end
