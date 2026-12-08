# frozen_string_literal: true

module Tasks
  # Demonstration job with measurable progress stages.
  class DemoProgressJob < ApplicationJob
    queue_as :tasks

    def perform(task_id)
      ctx = ExecutionContext.establish!(task_id: task_id)
      task = ctx.task
      task.mark_running!

      %w[prepare process finalize].each_with_index do |stage, index|
        percent = ((index + 1) * 100 / 3.0).round
        task.report_progress!(stage: stage, percent: percent)

        Events::OutboxPublisher.new.publish!(
          event_type: "platform.task.progress",
          organisation: ctx.organisation,
          school: ctx.school,
          actor: ctx.actor,
          resource: task,
          correlation_id: task.correlation_id,
          payload: { "task_id" => task.id, "stage" => stage, "percent" => percent }
        )
      end

      task.mark_completed!(result: { "stages" => 3 })
    rescue StandardError => e
      BackgroundTask.find_by(id: task_id)&.mark_failed!(e.message)
      raise
    end
  end
end
