# frozen_string_literal: true

module Workspace::TasksHelper
  def task_title(task)
    task.task_type.to_s.tr("._", " ").squish.humanize
  end

  def task_status_class(task)
    { "completed" => "es-badge--ok", "failed" => "es-badge--danger", "running" => "es-badge--info", "queued" => "es-badge--warning" }.fetch(task.status, "es-badge--muted")
  end
end
