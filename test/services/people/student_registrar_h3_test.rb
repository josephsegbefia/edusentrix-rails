# frozen_string_literal: true

require "test_helper"

module People
  class StudentRegistrarH3Test < ActiveSupport::TestCase
    setup do
      @graph = build_org_graph!
      @org = @graph[:org_a]
      @school = @graph[:school_a1]
      @actor = create_user!(name: "Registrar", phone: "+233241000933", phone_verified_at: Time.current)
      @other = create_user!(name: "Other", phone: "+233241000934", phone_verified_at: Time.current)
      @membership = create_membership!(
        user: @actor, organisation: @org, scope_type: "school", school: @school, roles: %w[school_owner]
      )
      @registrar = People::StudentRegistrar.new(
        actor: @actor, membership: @membership, organisation: @org, school: @school
      )
    end

    test "draft cannot be opened by another actor with the same idempotency key" do
      draft = @registrar.find_or_start_draft!(idempotency_key: "shared-key-1")
      other_registrar = People::StudentRegistrar.new(
        actor: @other, membership: @membership, organisation: @org, school: @school
      )
      assert_raises(People::StudentRegistrar::Error) do
        other_registrar.find_or_start_draft!(idempotency_key: draft.idempotency_key)
      end
    end

    test "complete is idempotent for an already completed draft" do
      draft = @registrar.find_or_start_draft!(idempotency_key: "idem-complete-1")
      @registrar.save_step!(draft, step: "personal", attrs: {
        given_name: "Idem", family_name: "Potent"
      })
      first_student = @registrar.complete!(draft.reload)
      second_student = @registrar.complete!(draft.reload)

      assert_equal first_student.id, second_student.id
      assert_equal 1, Student.where(school_id: @school.id, family_name: "Potent").count
    end

    test "complete without placement creates unplaced student" do
      draft = @registrar.find_or_start_draft!(idempotency_key: "unplaced-1")
      @registrar.save_step!(draft, step: "personal", attrs: {
        given_name: "Kwame", family_name: "Mensah"
      })
      student = @registrar.complete!(draft.reload)
      assert_equal "Kwame", student.given_name
      assert_not student.placed?
      assert_nil student.current_enrolment
    end

    test "current enrolment does not fall back to historical" do
      student = Student.create!(
        organisation: @org, school: @school, given_name: "Past", family_name: "Pupil", status: "active"
      )
      year = AcademicYear.create!(
        organisation: @org, school: @school, name: "2024/25",
        starts_on: Date.new(2024, 9, 1), ends_on: Date.new(2025, 7, 31), status: "archived"
      )
      Enrolment.create!(
        organisation: @org, school: @school, campus: @graph[:campus_a1_main],
        student: student, academic_year: year, status: "completed", enrolled_on: Date.new(2024, 9, 2)
      )
      assert_nil student.current_enrolment
      assert_equal 1, student.historical_enrolments.size
    end
  end
end
