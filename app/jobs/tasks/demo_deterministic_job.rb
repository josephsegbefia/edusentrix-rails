# frozen_string_literal: true

module Tasks
  # Harmless deterministic demonstration job — no business domain work.
  class DemoDeterministicJob < ApplicationJob
    queue_as :tasks

    def perform(task_id)
      ctx = ExecutionContext.establish!(task_id: task_id)
      task = ctx.task
      task.mark_running!

      result = {
        "message" => "demo deterministic completed",
        "input_echo" => task.input_payload,
        "processed_at" => Time.current.iso8601
      }

      Events::OutboxPublisher.new.publish!(
        event_type: "platform.task.progress",
        organisation: ctx.organisation,
        school: ctx.school,
        actor: ctx.actor,
        resource: task,
        correlation_id: task.correlation_id,
        payload: { "task_id" => task.id, "status" => "completed" }
      )

      task.mark_completed!(result: result)
    rescue StandardError => e
      BackgroundTask.find_by(id: task_id)&.mark_failed!(e.message)
      raise
    end
  end
end
