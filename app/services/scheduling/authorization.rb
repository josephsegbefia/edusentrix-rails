# frozen_string_literal: true

module Scheduling
  # School-scoped authorization for free Core School week operations.
  class Authorization
    class Denied < StandardError; end

    def initialize(actor:, membership:, organisation:, school:)
      @gate = ::Authorization::Gate.new(
        actor: actor,
        membership: membership,
        organisation: organisation,
        school: school
      )
      @school = school
      @organisation = organisation
    end

    def manage?
      @gate.allow?("scheduling.week.manage")
    end

    def read?
      @gate.allow?("scheduling.week.read") || manage?
    end

    def confirm?
      @gate.allow?("scheduling.week.confirm") || manage?
    end

    def ensure_manage!
      raise Denied, "scheduling.week.manage required" unless manage?
    end

    def ensure_read!
      raise Denied, "scheduling.week.read required" unless read?
    end

    def ensure_confirm!
      raise Denied, "scheduling.week.confirm required" unless confirm?
    end

    def ensure_routine_tenant!(routine)
      if routine.organisation_id != @organisation.id || routine.school_id != @school.id
        raise Denied, "cross-tenant routine access rejected"
      end
    end

    def ensure_preview_authorized!
      ensure_manage!
    end
  end
end
