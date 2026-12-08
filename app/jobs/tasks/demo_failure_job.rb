# frozen_string_literal: true

module Tasks
  # Simulated failure for Dev Lab recovery demonstration.
  class DemoFailureJob < ApplicationJob
    queue_as :tasks

    retry_on StandardError, attempts: 1, wait: 1.second

    def perform(task_id)
      ctx = ExecutionContext.establish!(task_id: task_id)
      task = ctx.task
      task.mark_running!
      task.report_progress!(stage: "simulate-failure") if task.progress_measurable?

      raise StandardError, "simulated demo failure"
    rescue StandardError => e
      BackgroundTask.find_by(id: task_id)&.mark_failed!(e.message)
      # Do not re-raise endlessly for demo — failure is the expected outcome.
    end
  end
end
