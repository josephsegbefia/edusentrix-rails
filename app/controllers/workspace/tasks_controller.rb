# frozen_string_literal: true

module Workspace
  class TasksController < BaseController
    def index
      return unless authorize_workspace!("tasks.read")

      set_page!(title: "Task centre", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Task centre" }
      ])
      @directory = Tasks::Directory.new(scope: task_scope, params: params)
    end

    def show
      return unless authorize_workspace!("tasks.read")

      @task = task_scope.find(params[:id])
      set_page!(title: "Task", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Task centre", path: workspace_tasks_path },
        { label: @task.task_type }
      ])
    rescue ActiveRecord::RecordNotFound
      redirect_to workspace_tasks_path, alert: "Task not found."
    end

    private

    def task_scope
      BackgroundTask.where(actor_id: current_user.id)
                    .where(organisation_id: [ nil, current_organisation.id ])
    end
  end
end
