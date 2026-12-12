# frozen_string_literal: true

module Teaching
  # Resolves a teacher's authorized teaching assignments and related records.
  # Visibility is assignment-derived — never school-wide by default.
  class AssignmentScope
    def initialize(user:, school:, academic_year: nil)
      @user = user
      @school = school
      @academic_year = academic_year || default_academic_year
    end

    def staff_member
      return @staff_member if defined?(@staff_member)

      @staff_member = StaffMember.find_by(user_id: @user.id, school_id: @school.id, employment_status: "active")
    end

    def assignments
      return TeachingAssignment.none unless staff_member && @academic_year

      TeachingAssignment.active
        .where(school_id: @school.id, staff_member_id: staff_member.id, academic_year_id: @academic_year.id)
        .includes(:class_section, :subject)
        .order(:created_at)
    end

    def class_sections
      ClassSection.where(id: assignments.where.not(class_section_id: nil).select(:class_section_id))
    end

    def subjects
      Subject.where(id: assignments.where.not(subject_id: nil).select(:subject_id))
    end

    def student_ids
      return Student.none if class_sections.blank?

      enrolment_ids = ClassPlacement.current
        .where(school_id: @school.id, class_section_id: class_sections.select(:id))
        .select(:enrolment_id)
      Enrolment.active.where(id: enrolment_ids).select(:student_id)
    end

    def students
      Student.where(id: student_ids).order(:family_name, :given_name)
    end


    def academic_year
      @academic_year
    end

    private

    def default_academic_year
      AcademicYear.where(school_id: @school.id, status: "active").order(starts_on: :desc).first ||
        AcademicYear.where(school_id: @school.id).order(starts_on: :desc).first
    end
  end
end
