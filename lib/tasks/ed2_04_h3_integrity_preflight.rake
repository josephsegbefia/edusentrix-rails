# frozen_string_literal: true

namespace :ed2 do
  namespace :h3 do
    desc "Read-only preflight report for ED2-04-H3 composite ancestry constraints (no mutations)"
    task integrity_preflight: :environment do
      checks = []

      checks << [
        "students.school/org mismatch",
        Student.joins(:school).where("students.organisation_id <> schools.organisation_id").count
      ]
      checks << [
        "enrolments.school/org mismatch",
        Enrolment.joins(:school).where("enrolments.organisation_id <> schools.organisation_id").count
      ]
      checks << [
        "enrolments.student school mismatch",
        Enrolment.joins(:student).where("enrolments.school_id <> students.school_id").count
      ]
      checks << [
        "enrolments.year school mismatch",
        Enrolment.joins(:academic_year).where("enrolments.school_id <> academic_years.school_id").count
      ]
      checks << [
        "enrolments.campus school mismatch",
        Enrolment.joins(:campus).where("enrolments.school_id <> campuses.school_id").count
      ]
      checks << [
        "class_sections.year school mismatch",
        ClassSection.joins(:academic_year).where("class_sections.school_id <> academic_years.school_id").count
      ]
      checks << [
        "class_sections.campus school mismatch",
        ClassSection.joins(:campus).where("class_sections.school_id <> campuses.school_id").count
      ]
      checks << [
        "class_placements.enrolment school mismatch",
        ClassPlacement.joins(:enrolment).where("class_placements.school_id <> enrolments.school_id").count
      ]
      checks << [
        "class_placements.class school mismatch",
        ClassPlacement.joins(:class_section).where("class_placements.school_id <> class_sections.school_id").count
      ]
      checks << [
        "subject_offerings.year school mismatch",
        SubjectOffering.joins(:academic_year).where("subject_offerings.school_id <> academic_years.school_id").count
      ]
      checks << [
        "teaching_assignments.year school mismatch",
        TeachingAssignment.joins(:academic_year).where("teaching_assignments.school_id <> academic_years.school_id").count
      ]
      checks << [
        "guardian_relationships.student school mismatch",
        GuardianRelationship.joins(:student).where("guardian_relationships.school_id <> students.school_id").count
      ]
      checks << [
        "guardian_relationships.guardian school mismatch",
        GuardianRelationship.joins(:guardian).where("guardian_relationships.school_id <> guardians.school_id").count
      ]

      puts "ED2-04-H3 integrity preflight (read-only)"
      puts "=" * 60
      total = 0
      checks.each do |label, count|
        total += count
        puts format("%-48s %6d", label, count)
      end
      puts "=" * 60
      puts "Conflicting rows: #{total}"
      puts total.zero? ? "SAFE to VALIDATE staged constraints." : "GATED: resolve conflicts before VALIDATE."
      exit(total.zero? ? 0 : 2)
    end
  end
end
