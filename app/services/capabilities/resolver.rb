# frozen_string_literal: true

module Capabilities
  # Coherent capability resolution across implementation, entitlement,
  # permission, institutional scope and setup readiness.
  # Extends existing Gate / Entitlements / Solutions registries — not a second auth system.
  class Resolver
    Decision = Data.define(
      :key, :allowed, :implemented, :entitled, :permitted, :ready,
      :authorized, :prerequisites_met, :operation_available, :prerequisites,
      :domain, :solution_key, :reason, :next_action
    )

    def initialize(gate:, organisation:, school: nil, helpers: nil)
      @gate = gate
      @organisation = organisation
      @school = school
      @helpers = helpers
    end

    def decide(capability_key)
      entry = Matrix.fetch(capability_key)
      implemented = entry.solution_key.blank? || Solutions::Catalogue.implemented?(entry.solution_key)
      entitled =
        if entry.solution_key.blank?
          true
        else
          Entitlements::Gate.enabled?(entry.solution_key, organisation: @organisation, school: @school)
        end
      permitted = entry.permission.blank? || @gate.allow?(entry.permission)
      prerequisites_met = readiness_for(entry)
      prerequisites = planned_prerequisites_for(entry, prerequisites_met)
      operation_available = implemented && entitled && permitted && prerequisites_met

      reasons = []
      reasons << "not_implemented" unless implemented
      reasons << "entitlement_missing" unless entitled
      reasons << "permission_missing" unless permitted
      reasons << "setup_incomplete" unless prerequisites_met

      Decision.new(
        entry.key,
        operation_available,
        implemented,
        entitled,
        permitted,
        prerequisites_met,
        permitted,
        prerequisites_met,
        operation_available,
        prerequisites,
        entry.domain,
        entry.solution_key,
        reasons.first || "allowed",
        next_action_for(entry, implemented, entitled, permitted, prerequisites_met)
      )
    end

    def allow?(capability_key)
      decide(capability_key).operation_available
    end

    def solution_readiness(solution_key)
      operate_key = Matrix.for_solution(solution_key).first&.key
      return decide(operate_key) if operate_key.present?

      nil
    end

    private

    def readiness_for(entry)
      return true if entry.readiness_check.blank? || @school.blank?

      case entry.readiness_check
      when :active_academic_year
        AcademicYear.where(school_id: @school.id, status: "active").exists?
      when :current_year_classes
        year = AcademicYear.where(school_id: @school.id, status: "active").order(starts_on: :desc).first
        year.present? && ClassSection.where(school_id: @school.id, academic_year_id: year.id, status: "active").exists?
      when :current_year_offerings
        year = AcademicYear.where(school_id: @school.id, status: "active").order(starts_on: :desc).first
        year.present? && SubjectOffering.where(school_id: @school.id, academic_year_id: year.id, status: "active").exists?
      when :active_students
        Student.where(school_id: @school.id, status: "active").exists?
      when :active_staff
        StaffMember.where(school_id: @school.id, employment_status: "active").exists?
      when :attendance_groups
        year = AcademicYear.where(school_id: @school.id, status: "active").order(starts_on: :desc).first
        people_ready = Student.where(school_id: @school.id, status: "active").exists? &&
                       StaffMember.where(school_id: @school.id, employment_status: "active").exists?
        classes_ready = year.present? &&
                          ClassSection.where(school_id: @school.id, academic_year_id: year.id, status: "active").exists?
        people_ready && classes_ready
      when :connect_contacts
        StaffMember.where(school_id: @school.id, employment_status: "active").exists? &&
          Guardian.where(school_id: @school.id, status: "active").exists?
      else
        true
      end
    end

    def planned_prerequisites_for(entry, met)
      return [] if met || entry.solution_key.blank?

      catalogue = Solutions::Catalogue.fetch(entry.solution_key)
      planned = Array(catalogue.mandatory_shared_records).map { |record| record.to_s.tr("_", " ") }
      planned = planned.presence || [ "institutional records described in the solution catalogue" ]
      planned.map { |label| "Planned prerequisite: #{label}" }
    rescue KeyError
      []
    end

    def next_action_for(entry, implemented, entitled, permitted, ready)
      return nil if implemented && entitled && permitted && ready
      return "Solution is not available in this release yet." unless implemented
      return "Browse Solutions to review commercial access." unless entitled
      return "You do not have permission for this capability." unless permitted

      case entry.readiness_check
      when :active_academic_year, :current_year_classes, :current_year_offerings
        "Complete academic setup for the current year."
      when :active_students
        "Register students before using this capability."
      when :active_staff
        "Add staff records before using this capability."
      when :attendance_groups
        "Add students, staff and classes for attendance capture."
      when :connect_contacts
        "Add staff and guardian contacts before sending school messages."
      else
        "Complete the required institutional setup."
      end
    end
  end
end