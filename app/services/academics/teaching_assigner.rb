# frozen_string_literal: true

module Academics
  # Canonical teacher ↔ class/subject assignment. Does not claim timetable conflict resolution.
  class TeachingAssigner
    class Error < StandardError; end

    def initialize(organisation:, school:)
      @organisation = organisation
      @school = school
    end

    def assign!(staff_member:, academic_year:, class_section: nil, subject: nil, assignment_role: "subject_teacher")
      staff = @school.staff_members.find(staff_member.id)
      year = @school.academic_years.find(academic_year.id)
      klass = class_section.present? ? @school.class_sections.find(class_section.id) : nil
      subj = subject.present? ? @school.subjects.find(subject.id) : nil
      raise Error, "Assign a class, subject, or both" if klass.blank? && subj.blank?

      if klass && klass.academic_year_id != year.id
        raise Error, "Class does not belong to the selected academic year"
      end

      assert_staff_eligible!(staff)
      assert_campus_compatible!(staff, klass)
      assert_subject_offering!(year: year, klass: klass, subject: subj) if subj.present?

      existing = TeachingAssignment.find_by(
        staff_member_id: staff.id,
        academic_year_id: year.id,
        class_section_id: klass&.id,
        subject_id: subj&.id,
        assignment_role: assignment_role
      )
      if existing
        existing.update!(status: "active") if existing.status != "active"
        return existing
      end

      TeachingAssignment.create!(
        organisation: @organisation,
        school: @school,
        staff_member: staff,
        academic_year: year,
        class_section: klass,
        subject: subj,
        assignment_role: assignment_role,
        status: "active"
      )
    rescue ActiveRecord::RecordInvalid => error
      raise Error, error.record.errors.full_messages.to_sentence
    end

    # Keeps ClassSection.class_teacher_staff_member_id and TeachingAssignment in sync.
    def sync_class_teacher!(class_section:, staff_member: :unchanged)
      section = @school.class_sections.find(class_section.id)
      teacher =
        if staff_member == :unchanged
          section.class_teacher
        elsif staff_member.nil?
          nil
        else
          @school.staff_members.find(staff_member.id)
        end

      ActiveRecord::Base.transaction do
        previous_id = section.class_teacher_staff_member_id
        section.update!(class_teacher_staff_member_id: teacher&.id) unless staff_member == :unchanged

        archive_class_teacher_assignments!(section, except_staff_id: teacher&.id)

        if teacher
          assign!(
            staff_member: teacher,
            academic_year: section.academic_year,
            class_section: section,
            assignment_role: "class_teacher"
          )
        end

        previous_id
      end
    end

    def bulk_assign!(staff_member:, academic_year:, class_section_ids: [], subject_ids: [], assignment_role: "subject_teacher")
      created = []
      ActiveRecord::Base.transaction do
        classes = @school.class_sections.where(id: class_section_ids).to_a
        subjects = @school.subjects.where(id: subject_ids).to_a
        raise Error, "Select at least one class or subject" if classes.empty? && subjects.empty?

        if classes.any? && subjects.any?
          classes.product(subjects).each do |klass, subject|
            created << assign!(
              staff_member: staff_member,
              academic_year: academic_year,
              class_section: klass,
              subject: subject,
              assignment_role: assignment_role
            )
          end
        elsif classes.any?
          classes.each do |klass|
            created << assign!(
              staff_member: staff_member,
              academic_year: academic_year,
              class_section: klass,
              assignment_role: assignment_role
            )
          end
        else
          subjects.each do |subject|
            created << assign!(
              staff_member: staff_member,
              academic_year: academic_year,
              subject: subject,
              assignment_role: assignment_role
            )
          end
        end
      end
      created.uniq
    end

    private

    def assert_staff_eligible!(staff)
      raise Error, "Staff member must have active employment status" unless staff.employment_status == "active"
      raise Error, "Only teaching staff can be assigned to classes or subjects" unless staff.teacher?
    end

    def assert_campus_compatible!(staff, klass)
      return if klass.blank? || staff.campus_id.blank?

      return if staff.campus_id == klass.campus_id
      raise Error, "Staff member is not assigned to this class campus"
    end

    def assert_subject_offering!(year:, klass:, subject:)
      scope = SubjectOffering.active.where(
        school_id: @school.id,
        subject_id: subject.id,
        academic_year_id: year.id
      )
      if klass
        level_id = klass.education_level_id
        offered = scope.where(class_section_id: klass.id).exists? ||
                  scope.where(class_section_id: nil, education_level_id: level_id).exists?
        raise Error, "Subject is not offered for this class or grade in the selected year" unless offered
      elsif scope.where(class_section_id: nil).exists?
        return
      else
        raise Error, "Subject is not offered for the selected year"
      end
    end

    def archive_class_teacher_assignments!(section, except_staff_id:)
      scope = TeachingAssignment.where(
        school_id: @school.id,
        class_section_id: section.id,
        academic_year_id: section.academic_year_id,
        assignment_role: "class_teacher",
        status: "active"
      )
      scope = scope.where.not(staff_member_id: except_staff_id) if except_staff_id.present?
      scope.find_each { |row| row.update!(status: "archived") }
    end
  end
end