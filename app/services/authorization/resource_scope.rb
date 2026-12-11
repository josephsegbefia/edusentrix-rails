# frozen_string_literal: true

module Authorization
  # Canonical relation scoping for institutional records.
  # Extends Gate — does not replace permission/entitlement checks.
  #
  # Campus restriction applies only when the membership itself is campus-scoped.
  # Invented UI "current campus" defaults for school/org memberships are ignored.
  class ResourceScope
    def initialize(membership:, organisation:, school: nil, campus: nil)
      @membership = membership
      @organisation = organisation
      @school = school
      @campus = campus
    end

    def relation(model)
      scope = model.all
      scope = scope.where(organisation_id: @organisation.id) if column?(model, :organisation_id)

      school_id = effective_school_id
      scope = scope.where(school_id: school_id) if school_id && column?(model, :school_id)

      apply_campus_restriction(scope, model)
    end

    def restrict_campus?
      @membership&.scope_type == "campus" && campus_boundary_id.present?
    end

    def campus_boundary_id
      @membership&.scope_type == "campus" ? @membership.campus_id : nil
    end

    def allows_record?(record)
      return false if record.blank?
      return false if record.respond_to?(:organisation_id) && record.organisation_id != @organisation.id

      school_id = effective_school_id
      return false if school_id && record.respond_to?(:school_id) && record.school_id != school_id
      return true unless restrict_campus?

      case record
      when Student
        student_visible?(record)
      when StaffMember
        record.campus_id.blank? || record.campus_id == campus_boundary_id
      when ClassSection, Enrolment
        record.campus_id == campus_boundary_id
      when Campus
        record.id == campus_boundary_id
      when Guardian
        GuardianRelationship.active.where(guardian_id: record.id, student_id: relation(Student).select(:id)).exists?
      when TeachingAssignment
        record.class_section_id.present? && record.class_section.campus_id == campus_boundary_id
      when ClassPlacement
        record.class_section.campus_id == campus_boundary_id ||
          record.enrolment.campus_id == campus_boundary_id
      when CommunicationDelivery
        record.campus_id.blank? || record.campus_id == campus_boundary_id
      else
        true
      end
    end

    private

    def effective_school_id
      return @school.id if @school
      return @membership.school_id if @membership && %w[school campus].include?(@membership.scope_type)

      nil
    end

    def apply_campus_restriction(scope, model)
      return scope unless restrict_campus?

      case model.name
      when "Student"
        campus_student_scope(scope)
      when "StaffMember"
        scope.where(campus_id: [ campus_boundary_id, nil ])
      when "Guardian"
        scope.where(
          id: GuardianRelationship.active.where(
            student_id: campus_student_scope(Student.where(organisation_id: @organisation.id, school_id: effective_school_id)).select(:id)
          ).select(:guardian_id)
        )
      when "Campus"
        scope.where(id: campus_boundary_id)
      when "ClassSection", "Enrolment"
        scope.where(campus_id: campus_boundary_id)
      when "CommunicationDelivery"
        scope.where(campus_id: [ campus_boundary_id, nil ])
      when "TeachingAssignment"
        scope.where(
          class_section_id: ClassSection.where(
            organisation_id: @organisation.id,
            school_id: effective_school_id,
            campus_id: campus_boundary_id
          ).select(:id)
        )
      when "ClassPlacement"
        scope.left_joins(:class_section, :enrolment).where(
          "class_sections.campus_id = :campus_id OR enrolments.campus_id = :campus_id",
          campus_id: campus_boundary_id
        )
      else
        # School-wide definitions (years, levels, subjects, offerings, assignments, drafts)
        # remain visible; resource mutations still re-check relationships.
        scope
      end
    end

    def campus_student_scope(scope)
      active_ids = Enrolment.active.where(campus_id: campus_boundary_id).select(:student_id)
      scope.where(primary_campus_id: campus_boundary_id).or(scope.where(id: active_ids))
    end

    def student_visible?(student)
      return true if student.primary_campus_id == campus_boundary_id

      student.enrolments.active.where(campus_id: campus_boundary_id).exists?
    end

    def column?(model, name)
      model.column_names.include?(name.to_s)
    end
  end
end
