# frozen_string_literal: true

module Team
  class MembershipManager
    class Error < StandardError; end

    def initialize(actor:, membership:)
      @actor = actor
      @actor_membership = membership
    end

    def suspend!(target)
      authorize_manage!(target)
      raise Error, "cannot suspend yourself" if target.user_id == @actor.id
      raise Error, "cannot suspend essential school ownership" if last_active_school_owner?(target)

      ActiveRecord::Base.transaction do
        target.suspend!
        audit!(target, "memberships.suspend")
      end
      target
    end

    def restore!(target)
      authorize_manage!(target)
      raise Error, "cannot restore revoked membership without step-up" if target.status == "revoked"

      ActiveRecord::Base.transaction do
        target.activate!
        audit!(target, "memberships.restore")
      end
      target
    end

    private

    def authorize_manage!(target)
      raise Error, "cross-tenant membership" if target.organisation_id != @actor_membership.organisation_id
      unless @actor_membership.scope_type == "organisation" || target.school_id == @actor_membership.school_id || target.school_id.nil?
        raise Authorization::Denied, "membership does not cover school"
      end

      Authorization::Gate.new(
        actor: @actor,
        membership: @actor_membership,
        organisation: @actor_membership.organisation,
        school: @actor_membership.school,
        campus: @actor_membership.campus
      ).authorize!("people.memberships.manage")
    end

    def last_active_school_owner?(target)
      return false unless target.active?
      return false unless target.role_assignments.any? { |ra| ra.role_key == "school_owner" }

      owners = Membership.active
        .joins(:role_assignments)
        .where(organisation_id: target.organisation_id, school_id: target.school_id, role_assignments: { role_key: "school_owner" })
      owners.count <= 1
    end

    def audit!(target, action)
      Audit::Recorder.new.record!(
        action: action,
        resource: target,
        actor: @actor,
        organisation: target.organisation,
        school: target.school,
        campus: target.campus,
        metadata: { "membership_id" => target.id, "user_id" => target.user_id }
      )
    end
  end
end
