# frozen_string_literal: true

module People
  # Canonical student enrolment and class placement lifecycle. Preserves history; never rewrites rows.
  class StudentEnrolmentManager
    class Error < StandardError; end

    def initialize(organisation:, school:, actor: nil)
      @organisation = organisation
      @school = school
      @actor = actor
    end

    def enrol!(student:, campus:, academic_year:, enrolled_on: Date.current)
      pupil = @school.students.find(student.id)
      site = @school.campuses.find(campus.id)
      year = @school.academic_years.find(academic_year.id)
      raise Error, "Student already has an active enrolment for this academic year" if active_enrolment_for_year?(pupil, year)

      enrolment = Enrolment.create!(
        organisation: @organisation,
        school: @school,
        campus: site,
        student: pupil,
        academic_year: year,
        status: "active",
        enrolled_on: enrolled_on
      )
      pupil.update!(primary_campus: site) if pupil.primary_campus_id.blank?
      enrolment
    rescue ActiveRecord::RecordInvalid => error
      raise Error, error.record.errors.full_messages.to_sentence
    end

    def assign_class!(enrolment:, class_section:, placed_on: Date.current)
      record = find_enrolment!(enrolment)
      section = find_class_section!(class_section)
      assert_class_matches_enrolment!(record, section)

      current = record.class_placements.current.first
      if current&.class_section_id == section.id
        return current
      end
      return change_class!(enrolment: record, class_section: section, placed_on: placed_on) if current

      ClassPlacement.create!(
        organisation: @organisation,
        school: @school,
        enrolment: record,
        class_section: section,
        status: "current",
        placed_on: placed_on
      )
    rescue ActiveRecord::RecordInvalid => error
      raise Error, error.record.errors.full_messages.to_sentence
    end

    def change_class!(enrolment:, class_section:, placed_on: Date.current)
      record = find_enrolment!(enrolment)
      raise Error, "Only active enrolments can change class" unless record.status == "active"

      section = find_class_section!(class_section)
      assert_class_matches_enrolment!(record, section)

      current = record.class_placements.current.first
      if current&.class_section_id == section.id
        return current
      end

      ActiveRecord::Base.transaction do
        if current
          current.update!(status: "historical", ended_on: placed_on)
        end
        ClassPlacement.create!(
          organisation: @organisation,
          school: @school,
          enrolment: record,
          class_section: section,
          status: "current",
          placed_on: placed_on
        )
      end
    rescue ActiveRecord::RecordInvalid => error
      raise Error, error.record.errors.full_messages.to_sentence
    end

    def transfer_campus!(student:, enrolment:, new_campus:, transferred_on: Date.current, class_section: nil)
      pupil = @school.students.find(student.id)
      source = find_enrolment!(enrolment)
      raise Error, "Only active enrolments can be transferred" unless source.status == "active"
      raise Error, "Enrolment does not belong to this student" unless source.student_id == pupil.id

      destination = @school.campuses.find(new_campus.id)
      raise Error, "Student is already enrolled at this campus for the academic year" if source.campus_id == destination.id

      section = class_section.present? ? find_class_section!(class_section) : nil
      if section
        assert_class_matches_enrolment!(source, section, campus: destination)
      end

      new_enrolment = nil
      ActiveRecord::Base.transaction do
        close_enrolment_placements!(source, ended_on: transferred_on)
        source.update!(status: "transferred", ended_on: transferred_on)

        new_enrolment = Enrolment.create!(
          organisation: @organisation,
          school: @school,
          campus: destination,
          student: pupil,
          academic_year: source.academic_year,
          status: "active",
          enrolled_on: transferred_on
        )

        if section
          ClassPlacement.create!(
            organisation: @organisation,
            school: @school,
            enrolment: new_enrolment,
            class_section: section,
            status: "current",
            placed_on: transferred_on
          )
        end

        pupil.update!(primary_campus: destination)
      end
      new_enrolment
    rescue ActiveRecord::RecordInvalid => error
      raise Error, error.record.errors.full_messages.to_sentence
    end

    def withdraw!(enrolment:, withdrawn_on: Date.current)
      record = find_enrolment!(enrolment)
      raise Error, "Enrolment is not active" unless record.status == "active"

      ActiveRecord::Base.transaction do
        close_enrolment_placements!(record, ended_on: withdrawn_on)
        record.update!(status: "withdrawn", ended_on: withdrawn_on)
      end
      record
    rescue ActiveRecord::RecordInvalid => error
      raise Error, error.record.errors.full_messages.to_sentence
    end

    def complete_enrolment!(enrolment:, completed_on: Date.current)
      record = find_enrolment!(enrolment)
      raise Error, "Enrolment is not active" unless record.status == "active"

      ActiveRecord::Base.transaction do
        close_enrolment_placements!(record, ended_on: completed_on)
        record.update!(status: "completed", ended_on: completed_on)
      end
      record
    rescue ActiveRecord::RecordInvalid => error
      raise Error, error.record.errors.full_messages.to_sentence
    end

    private

    def find_enrolment!(enrolment)
      @school.enrolments.find(enrolment.id)
    end

    def find_class_section!(class_section)
      @school.class_sections.find(class_section.id)
    end

    def active_enrolment_for_year?(student, year)
      Enrolment.active.exists?(student_id: student.id, academic_year_id: year.id, school_id: @school.id)
    end

    def assert_class_matches_enrolment!(enrolment, class_section, campus: nil)
      campus_id = (campus || enrolment.campus).id
      raise Error, "Selected class does not match the enrolment campus" if class_section.campus_id != campus_id
      raise Error, "Selected class does not match the academic year" if class_section.academic_year_id != enrolment.academic_year_id
    end

    def close_enrolment_placements!(enrolment, ended_on:)
      enrolment.class_placements.current.find_each do |placement|
        placement.update!(status: "historical", ended_on: ended_on)
      end
    end
  end
end