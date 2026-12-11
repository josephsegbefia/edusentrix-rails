# frozen_string_literal: true

namespace :ed2 do
  namespace :h4 do
    desc "Read-only preflight for ED2-04-H4 extended relationship invariants (no mutations)"
    task integrity_preflight: :environment do
      checks = []

      # H3 ancestry baseline
      checks << [ "students.school/org mismatch", Student.joins(:school).where("students.organisation_id <> schools.organisation_id").count ]
      checks << [ "enrolments.school/org mismatch", Enrolment.joins(:school).where("enrolments.organisation_id <> schools.organisation_id").count ]
      checks << [ "enrolments.student school mismatch", Enrolment.joins(:student).where("enrolments.school_id <> students.school_id").count ]
      checks << [ "enrolments.year school mismatch", Enrolment.joins(:academic_year).where("enrolments.school_id <> academic_years.school_id").count ]
      checks << [ "enrolments.campus school mismatch", Enrolment.joins(:campus).where("enrolments.school_id <> campuses.school_id").count ]
      checks << [ "class_sections.year school mismatch", ClassSection.joins(:academic_year).where("class_sections.school_id <> academic_years.school_id").count ]
      checks << [ "class_sections.campus school mismatch", ClassSection.joins(:campus).where("class_sections.school_id <> campuses.school_id").count ]
      checks << [ "class_placements.enrolment school mismatch", ClassPlacement.joins(:enrolment).where("class_placements.school_id <> enrolments.school_id").count ]
      checks << [ "class_placements.class school mismatch", ClassPlacement.joins(:class_section).where("class_placements.school_id <> class_sections.school_id").count ]
      checks << [ "subject_offerings.year school mismatch", SubjectOffering.joins(:academic_year).where("subject_offerings.school_id <> academic_years.school_id").count ]
      checks << [ "teaching_assignments.year school mismatch", TeachingAssignment.joins(:academic_year).where("teaching_assignments.school_id <> academic_years.school_id").count ]
      checks << [ "guardian_relationships.student school mismatch", GuardianRelationship.joins(:student).where("guardian_relationships.school_id <> students.school_id").count ]
      checks << [ "guardian_relationships.guardian school mismatch", GuardianRelationship.joins(:guardian).where("guardian_relationships.school_id <> guardians.school_id").count ]

      # H4 extended compatibility
      if ActiveRecord::Base.connection.column_exists?(:academic_periods, :academic_year_id)
        checks << [
          "academic_periods.year school mismatch",
          AcademicPeriod.joins(:academic_year).where("academic_periods.school_id <> academic_years.school_id").count
        ]
      end

      if ActiveRecord::Base.connection.column_exists?(:class_sections, :education_level_id)
        checks << [
          "class_sections.level school mismatch",
          ClassSection.joins(:education_level).where("class_sections.school_id <> education_levels.school_id").count
        ]
      end

      if ActiveRecord::Base.connection.column_exists?(:subject_offerings, :subject_id)
        checks << [
          "subject_offerings.subject school mismatch",
          SubjectOffering.joins(:subject).where("subject_offerings.school_id <> subjects.school_id").count
        ]
      end

      if ActiveRecord::Base.connection.column_exists?(:subject_offerings, :class_section_id)
        checks << [
          "subject_offerings.class school mismatch (non-null)",
          SubjectOffering.joins(:class_section).where.not(class_section_id: nil)
            .where("subject_offerings.school_id <> class_sections.school_id").count
        ]
      end

      if ActiveRecord::Base.connection.column_exists?(:teaching_assignments, :staff_member_id)
        checks << [
          "teaching_assignments.staff school mismatch",
          TeachingAssignment.joins(:staff_member).where("teaching_assignments.school_id <> staff_members.school_id").count
        ]
      end

      if ActiveRecord::Base.connection.column_exists?(:teaching_assignments, :class_section_id)
        checks << [
          "teaching_assignments.class school mismatch (non-null)",
          TeachingAssignment.joins(:class_section).where.not(class_section_id: nil)
            .where("teaching_assignments.school_id <> class_sections.school_id").count
        ]
      end

      checks << [
        "placement campus vs enrolment campus",
        ClassPlacement.joins(:enrolment, :class_section)
          .where("class_sections.campus_id <> enrolments.campus_id").count
      ]
      checks << [
        "placement year vs enrolment year",
        ClassPlacement.joins(:enrolment, :class_section)
          .where("class_sections.academic_year_id <> enrolments.academic_year_id").count
      ]
      checks << [
        "duplicate active class_teacher assignments",
        TeachingAssignment.where(assignment_role: "class_teacher", status: "active")
          .where.not(class_section_id: nil)
          .group(:class_section_id).having("COUNT(*) > 1").count.size
      ]

      puts "ED2-04-H4 integrity preflight (read-only)"
      puts "=" * 60
      total = 0
      checks.each do |label, count|
        total += count
        puts format("%-52s %6d", label, count)
      end
      puts "=" * 60
      puts "Conflicting rows / groups: #{total}"
      puts total.zero? ? "SAFE for additive constraint migrations where columns exist." : "GATED: document conflicts before VALIDATE; do not silent-repair."
      exit(total.zero? ? 0 : 2)
    end

    desc "Read-only operational table counts (no-fake-data evidence)"
    task baseline_counts: :environment do
      tables = %w[
        organisations schools campuses students staff_members guardians
        enrolments class_sections class_placements academic_years academic_periods
        subjects subject_offerings teaching_assignments memberships invitations
      ]
      puts "ED2-04-H4 baseline counts"
      puts "=" * 50
      tables.each do |t|
        next unless ActiveRecord::Base.connection.data_source_exists?(t)

        puts format("%-28s %8d", t, ActiveRecord::Base.connection.select_value("SELECT COUNT(*) FROM #{t}"))
      end
    end

    desc "Read-only educational organisation governance misclassification report"
    task governance_misclassification_report: :environment do
      puts "ED2-04-H4 governance misclassification report (read-only)"
      puts "=" * 60
      Organisation.find_each do |org|
        school_count = org.schools.count
        mode = org.try(:governance_mode)
        org_owners = Membership.active.where(organisation_id: org.id, scope_type: "organisation")
          .joins(:role_assignments).where(role_assignments: { role_key: "organisation_owner" }).distinct.count
        school_owners = Membership.active.where(organisation_id: org.id, scope_type: "school")
          .joins(:role_assignments).where(role_assignments: { role_key: "school_owner" }).distinct.count
        flag = []
        flag << "edu_org_mode_without_org_owner" if mode == "educational_organisation" && org_owners.zero?
        flag << "multi_school_without_edu_mode" if school_count > 1 && mode != "educational_organisation"
        flag << "single_school_edu_mode" if school_count <= 1 && mode == "educational_organisation"
        next if flag.empty?

        puts "org_id=#{org.id} schools=#{school_count} mode=#{mode.inspect} org_owners=#{org_owners} school_owners=#{school_owners} flags=#{flag.join(',')}"
      end
      puts "=" * 60
      puts "No silent elevation performed."
    end
  end
end
