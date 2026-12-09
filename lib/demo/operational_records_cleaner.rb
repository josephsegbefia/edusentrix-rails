# frozen_string_literal: true

module Demo
  # Removes fabricated operational academic/people records from owner-managed DBs.
  # Preserves organisations, schools, campuses, users, memberships, entitlements,
  # invitations, and marketing enquiries.
  class OperationalRecordsCleaner
    class Error < StandardError; end

    def self.purge!(confirm:, environment: Rails.env)
      new(confirm: confirm, environment: environment).purge!
    end

    def initialize(confirm:, environment: Rails.env)
      @confirm = confirm
      @environment = environment.to_s
    end

    def purge!
      raise Error, "Refusing to run outside development/test (env=#{@environment})" unless %w[development test].include?(@environment)
      raise Error, "Set CONFIRM=yes to purge fabricated operational records" unless @confirm.to_s == "yes"

      before = snapshot
      ActiveRecord::Base.transaction do
        ClassPlacement.delete_all
        Enrolment.delete_all
        GuardianRelationship.delete_all
        TeachingAssignment.delete_all
        SubjectOffering.delete_all
        StudentRegistrationDraft.delete_all
        Student.delete_all
        Guardian.delete_all
        StaffMember.delete_all
        ClassSection.delete_all
        AcademicPeriod.delete_all
        AcademicYear.delete_all
        EducationLevel.delete_all
        Subject.delete_all
      end
      after = snapshot
      { before: before, after: after }
    end

    def snapshot
      {
        academic_years: AcademicYear.count,
        academic_periods: AcademicPeriod.count,
        education_levels: EducationLevel.count,
        class_sections: ClassSection.count,
        subjects: Subject.count,
        subject_offerings: SubjectOffering.count,
        students: Student.count,
        guardians: Guardian.count,
        staff_members: StaffMember.count,
        enrolments: Enrolment.count,
        teaching_assignments: TeachingAssignment.count
      }
    end
  end
end
