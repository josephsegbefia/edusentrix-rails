# frozen_string_literal: true

module Tasks
  # Reconstructs job execution context safely.
  # Does not trust serialized request-local authorization state.
  class ExecutionContext
    Context = Data.define(:task, :actor, :organisation, :school, :system_operation)

    def self.establish!(task_id:, system_operation: false)
      task = BackgroundTask.find(task_id)
      actor = task.actor_id.present? ? User.find_by(id: task.actor_id) : nil
      organisation = task.organisation_id.present? ? Organisation.find_by(id: task.organisation_id) : nil
      school = task.school_id.present? ? School.find_by(id: task.school_id) : nil

      unless system_operation
        raise Authorization::Denied, "inactive actor" if actor.blank? || !actor.active?
        if organisation && !organisation.active?
          raise Authorization::Denied, "inactive organisation"
        end
        if school && !school.active?
          raise Authorization::Denied, "inactive school"
        end

        # Re-verify current membership when actor+org present (stale auth protection).
        if actor && organisation
          membership = Membership.find_by(user_id: actor.id, organisation_id: organisation.id, status: "active")
          raise Authorization::Denied, "membership no longer active" if membership.blank?

          if school
            covers = membership.scope_type == "organisation" || membership.school_id == school.id
            raise Authorization::Denied, "membership no longer covers school" unless covers
          end

          Current.establish!(
            actor: actor,
            membership: membership,
            organisation: organisation,
            school: school,
            request_id: task.correlation_id
          )
        end
      end

      Context.new(
        task: task,
        actor: actor,
        organisation: organisation,
        school: school,
        system_operation: system_operation
      )
    end
  end
end
