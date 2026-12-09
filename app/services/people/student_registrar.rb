# frozen_string_literal: true

module People
  # Transactional, idempotent student registration from authorized drafts.
  # Does not create authenticated identities or memberships for children.
  class StudentRegistrar
    class Error < StandardError; end

    DRAFT_TTL = 14.days

    def initialize(actor:, membership:, organisation:, school:)
      @actor = actor
      @membership = membership
      @organisation = organisation
      @school = school
    end

    def find_or_start_draft!(idempotency_key: SecureRandom.uuid)
      key = idempotency_key.to_s
      draft = StudentRegistrationDraft.find_by(idempotency_key: key)

      if draft
        assert_draft_access!(draft)
        expire_if_needed!(draft)
        raise Error, "Draft is no longer editable" unless draft.status == "draft"
        return draft
      end

      StudentRegistrationDraft.create!(
        organisation: @organisation,
        school: @school,
        actor_user_id: @actor.id,
        idempotency_key: key,
        current_step: "personal",
        completed_steps: [],
        payload: {},
        status: "draft",
        expires_at: DRAFT_TTL.from_now
      )
    end

    def load_draft!(idempotency_key:)
      draft = StudentRegistrationDraft.find_by!(
        idempotency_key: idempotency_key,
        school_id: @school.id,
        organisation_id: @organisation.id,
        actor_user_id: @actor.id
      )
      expire_if_needed!(draft)
      draft
    end

    def save_step!(draft, step:, attrs:)
      assert_draft_access!(draft)
      raise Error, "Draft is not editable" unless draft.status == "draft"
      expire_if_needed!(draft)
      raise Error, "Draft has expired" if draft.status == "abandoned"
      raise Error, "Unknown step" unless StudentRegistrationDraft::STEPS.include?(step.to_s)

      payload = draft.payload.deep_dup
      previous_placement = payload["placement"]
      payload[step.to_s] = if attrs.is_a?(Array)
                             attrs.map { |item| item.to_h.stringify_keys }
                           else
                             attrs.to_h.stringify_keys
                           end

      completed = Array(draft.completed_steps).map(&:to_s)
      completed |= [ step.to_s ]
      completed = invalidate_dependent_steps(completed, step.to_s, previous_placement, payload["placement"])

      draft.update!(
        payload: payload,
        current_step: step.to_s,
        completed_steps: completed,
        expires_at: DRAFT_TTL.from_now
      )
      draft
    end

    def complete!(draft)
      assert_draft_access!(draft)

      if draft.status == "completed" && draft.completed_student_id.present?
        return Student.find(draft.completed_student_id)
      end

      raise Error, "Draft is not completable" unless draft.status == "draft"
      expire_if_needed!(draft)
      raise Error, "Draft has expired" if draft.status == "abandoned"

      personal = draft.payload.fetch("personal", {})
      placement = draft.payload.fetch("placement", {})
      guardians = Array(draft.payload["guardians"])
      additional = draft.payload.fetch("additional", {})

      raise Error, "Personal details are required" if personal["given_name"].blank? || personal["family_name"].blank?
      raise Error, "Complete the personal details step before submitting" unless Array(draft.completed_steps).include?("personal")

      placement_requested = placement["campus_id"].present? || placement["academic_year_id"].present? || placement["class_section_id"].present?
      if placement_requested
        raise Error, "Campus and academic year are required when placing a student" if placement["campus_id"].blank? || placement["academic_year_id"].blank?
      end

      campus = placement["campus_id"].present? ? @school.campuses.find(placement["campus_id"]) : nil
      year = placement["academic_year_id"].present? ? @school.academic_years.find(placement["academic_year_id"]) : nil
      class_section = placement["class_section_id"].present? ? @school.class_sections.find(placement["class_section_id"]) : nil

      if class_section
        raise Error, "Selected class does not match the academic year" if year && class_section.academic_year_id != year.id
        raise Error, "Selected class does not match the campus" if campus && class_section.campus_id != campus.id
      end

      student = nil
      ActiveRecord::Base.transaction do
        locked = StudentRegistrationDraft.lock.find_by(id: draft.id)
        raise Error, "Draft is not completable" unless locked

        if locked.status == "completed" && locked.completed_student_id.present?
          student = Student.find(locked.completed_student_id)
          next
        end
        raise Error, "Draft is not completable" unless locked.status == "draft"

        student = Student.create!(
          organisation: @organisation,
          school: @school,
          primary_campus: campus,
          student_identifier: personal["student_identifier"].presence,
          given_name: personal["given_name"],
          family_name: personal["family_name"],
          other_names: personal["other_names"].presence,
          date_of_birth: personal["date_of_birth"].presence,
          gender: personal["gender"].presence,
          status: "active",
          notes: additional["notes"].presence
        )

        enrolment = nil
        if campus && year
          enrolment = Enrolment.create!(
            organisation: @organisation,
            school: @school,
            campus: campus,
            student: student,
            academic_year: year,
            status: "active",
            enrolled_on: placement["enrolled_on"].presence || Date.current
          )

          if class_section
            ClassPlacement.create!(
              organisation: @organisation,
              school: @school,
              enrolment: enrolment,
              class_section: class_section,
              status: "current",
              placed_on: placement["placed_on"].presence || Date.current
            )
          end
        end

        guardians.each do |entry|
          next if entry.blank?

          guardian = resolve_guardian!(entry)
          boolean = ActiveModel::Type::Boolean.new
          GuardianRelationship.find_or_create_by!(guardian: guardian, student: student) do |rel|
            rel.organisation = @organisation
            rel.school = @school
            rel.relationship_type = entry["relationship_type"].presence || "parent"
            rel.legal_guardian = boolean.cast(entry["legal_guardian"]) || false
            rel.emergency_contact = boolean.cast(entry["emergency_contact"]) || false
            rel.financial_responsibility = boolean.cast(entry["financial_responsibility"]) || false
            rel.portal_access_authorized = false
            rel.status = "active"
          end
        end

        locked.update!(
          status: "completed",
          completed_student: student,
          current_step: "review",
          completed_steps: StudentRegistrationDraft::STEPS
        )

        Audit::Recorder.new.record!(
          actor: @actor,
          organisation: @organisation,
          school: @school,
          campus: campus,
          action: "students.register",
          resource: student,
          outcome: "success",
          metadata: {
            "enrolment_id" => enrolment&.id,
            "draft_id" => locked.id,
            "placed" => enrolment.present?
          }
        )

        Events::OutboxPublisher.new.publish!(
          event_type: "institution.people.changed",
          organisation: @organisation,
          school: @school,
          campus: campus,
          actor: @actor,
          resource: student,
          payload: {
            "action" => "students.register",
            "resource_type" => "Student",
            "resource_id" => student.id,
            "enrolment_id" => enrolment&.id,
            "placed" => enrolment.present?
          }
        )
      end

      student || draft.reload.completed_student
    end

    private

    def assert_draft_access!(draft)
      unless draft.organisation_id == @organisation.id &&
             draft.school_id == @school.id &&
             draft.actor_user_id == @actor.id
        raise Error, "Draft is not available in this context"
      end
    end

    def expire_if_needed!(draft)
      return if draft.expires_at.blank? || draft.expires_at > Time.current
      return unless draft.status == "draft"

      draft.update!(status: "abandoned")
    end

    def invalidate_dependent_steps(completed, step, previous_placement, next_placement)
      return completed unless step == "placement"

      prev = (previous_placement || {}).stringify_keys
      nxt = (next_placement || {}).stringify_keys
      keys = %w[campus_id academic_year_id class_section_id]
      return completed if keys.all? { |key| prev[key].to_s == nxt[key].to_s }

      # Placement changes invalidate guardian/additional/review completion semantics for resume UX.
      completed - %w[guardians additional review]
    end

    def resolve_guardian!(entry)
      if entry["guardian_id"].present?
        return Guardian.for_school(@school.id).find(entry["guardian_id"])
      end

      raise Error, "Guardian name is required" if entry["display_name"].blank?

      Guardian.create!(
        organisation: @organisation,
        school: @school,
        display_name: entry["display_name"],
        given_name: entry["given_name"].presence,
        family_name: entry["family_name"].presence,
        contact_phone_e164: entry["contact_phone_e164"].presence,
        contact_email: entry["contact_email"].presence,
        status: "active"
      )
    end
  end
end
