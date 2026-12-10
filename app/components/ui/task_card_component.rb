# frozen_string_literal: true

module Ui
  # Operational progress record. Percentages must be supplied only when measurable.
  class TaskCardComponent < ApplicationComponent
    include Ui::CardStyleHelpers
    STATES = {
      "queued" => { tone: :amber, icon: "clock", badge: "es-badge--warning", hint: "Waiting to start" },
      "running" => { tone: :blue, icon: "loader", badge: "es-badge--info", hint: "Work is in progress" },
      "completed" => { tone: :cyan, icon: "check-square", badge: "es-badge--ok", hint: "Finished successfully" },
      "failed" => { tone: :slate, icon: "alert-circle", badge: "es-badge--danger", hint: "Open the task to review what happened" },
      "cancelled" => { tone: :slate, icon: "ban", badge: "es-badge--muted", hint: "This task was cancelled" }
    }.freeze

    def initialize(title:, href:, status:, timestamp: nil, progress: nil, stage: nil)
      @title, @href, @status = title, href, status
      @timestamp, @progress, @stage = timestamp, progress, stage
      @state = STATES.fetch(status)
    end
  end
end
