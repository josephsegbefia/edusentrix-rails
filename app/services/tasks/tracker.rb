# frozen_string_literal: true

module Tasks
  # Lightweight persistent task-tracking foundation for future long-running operations.
  class Tracker
    DEMO_TASK_TYPES = %w[
      demo.deterministic
      demo.progress
      demo.failure
    ].freeze

    def enqueue!(
      task_type:,
      queue_name: "default",
      organisation: nil,
      school: nil,
      actor: nil,
      input_payload: {},
      progress_measurable: false,
      correlation_id: Current.request_id,
      system_operation: false,
      job_class:
    )
      unless system_operation
        raise Authorization::Denied, "actor required for user-initiated tasks" if actor.blank?
      end

      task = nil
      ActiveRecord::Base.transaction do
        task = BackgroundTask.create!(
          task_type: task_type,
          status: "queued",
          organisation: organisation,
          school: school,
          actor: actor,
          correlation_id: correlation_id,
          queue_name: queue_name,
          progress_measurable: progress_measurable,
          input_payload: input_payload,
          queued_at: Time.current
        )

        job = job_class.perform_later(task.id)
        task.update!(active_job_id: job.job_id)
      end

      task
    end

    def visible_to?(task, user:)
      return false if user.blank?
      return true if user.platform_operator? && Current.platform_context
      task.actor_id == user.id
    end

    def cancel!(task, actor:)
      raise Authorization::Denied, "not authorized to cancel task" unless visible_to?(task, user: actor)
      raise ArgumentError, "task cannot be cancelled" unless task.status.in?(%w[queued running])

      task.mark_cancelled!
      task
    end
  end
end
