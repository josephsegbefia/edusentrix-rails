# frozen_string_literal: true

module Academics
  # Actual persisted setup progress — never marks complete from templates alone.
  # Current-year readiness uses the school's active academic year when present.
  class SetupProgress
    Step = Data.define(:key, :label, :description, :complete, :path)

    def initialize(school:, helpers:)
      @school = school
      @helpers = helpers
    end

    def current_year
      @current_year ||= AcademicYear.where(school_id: @school.id, status: "active").order(starts_on: :desc).first
    end

    def steps
      year = current_year
      [
        Step.new(
          "academic_year",
          "Academic year & periods",
          "Create a year and configure its terms or semesters.",
          year.present? && AcademicPeriod.where(school_id: @school.id, academic_year_id: year.id).exists?,
          @helpers.workspace_academic_years_path
        ),
        Step.new(
          "education_levels",
          "Education levels",
          "Choose the levels your school actually offers.",
          EducationLevel.where(school_id: @school.id, status: "active").exists?,
          @helpers.workspace_education_levels_path
        ),
        Step.new(
          "classes",
          "Classes & streams",
          year ? "Create class groups for #{year.name}." : "Activate an academic year, then create class groups.",
          year.present? && ClassSection.where(school_id: @school.id, academic_year_id: year.id, status: "active").exists?,
          @helpers.workspace_class_sections_path
        ),
        Step.new(
          "subjects",
          "Subjects & offerings",
          year ? "Catalogue subjects and create offerings for #{year.name}." : "Activate an academic year before configuring offerings.",
          year.present? &&
            Subject.where(school_id: @school.id, status: "active").exists? &&
            SubjectOffering.where(school_id: @school.id, academic_year_id: year.id, status: "active").exists?,
          @helpers.workspace_subjects_path
        ),
        Step.new(
          "assignments",
          "Teacher assignments",
          year ? "Assign teachers for #{year.name}." : "Activate an academic year before assigning teachers.",
          year.present? && TeachingAssignment.where(school_id: @school.id, academic_year_id: year.id, status: "active").exists?,
          @helpers.workspace_staff_members_path
        )
      ]
    end

    def complete_count
      steps.count(&:complete)
    end

    def percent
      return 0 if steps.empty?

      ((complete_count.to_f / steps.size) * 100).round
    end

    def next_step
      steps.find { |step| !step.complete }
    end
  end
end
