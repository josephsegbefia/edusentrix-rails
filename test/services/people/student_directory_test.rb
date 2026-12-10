# frozen_string_literal: true

require "test_helper"

module People
  class StudentDirectoryTest < ActiveSupport::TestCase
    setup do
      @graph = build_org_graph!
      @organisation = @graph[:org_a]
      @school = @graph[:school_a1]
      @campus = @graph[:campus_a1_main]
      Institutions::EducationLevelSeeder.seed_for_school!(@school)
      @year = AcademicYear.create!(
        organisation: @organisation, school: @school, name: "Dir Year",
        starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
      )
      @level = @school.education_levels.active.first
      @section = ClassSection.create!(
        organisation: @organisation, school: @school, campus: @campus, academic_year: @year,
        education_level: @level, name: "Primary 5 A", status: "active"
      )

      @active = create_student!("Ama Mensah", status: "active", identifier: "AMA001")
      place_student!(@active, enrolled_on: Date.new(2026, 9, 5))

      @alumni = create_student!("Kwesi Alumni", status: "alumni", identifier: "ALM001")
      @recent = create_student!("Recent Kid", status: "active", identifier: "NEW001")
      place_student!(@recent, enrolled_on: Time.zone.today)

      @unplaced = create_student!("Unplaced Learner", status: "active", identifier: "UPL001")
    end

    test "all tab excludes archived and includes active" do
      archived = create_student!("Gone Student", status: "archived", identifier: "ARC001")
      directory = People::StudentDirectory.new(school: @school, organisation: @organisation, params: { tab: "all" })

      ids = directory.rows.map { |row| row.student.id }
      assert_includes ids, @active.id
      assert_includes ids, @recent.id
      refute_includes ids, archived.id
    end

    test "alumni tab only returns alumni" do
      directory = People::StudentDirectory.new(school: @school, organisation: @organisation, params: { tab: "alumni" })
      ids = directory.rows.map { |row| row.student.id }

      assert_equal [ @alumni.id ], ids
    end

    test "search matches class name" do
      directory = People::StudentDirectory.new(school: @school, organisation: @organisation, params: { q: "Primary 5" })
      ids = directory.rows.map { |row| row.student.id }

      assert_includes ids, @active.id
      refute_includes ids, @alumni.id
    end

    test "unplaced tab lists students without active enrolment" do
      directory = People::StudentDirectory.new(school: @school, organisation: @organisation, params: { tab: "unplaced" })
      ids = directory.rows.map { |row| row.student.id }

      assert_includes ids, @unplaced.id
      refute_includes ids, @active.id
      refute People::StudentDirectory::TABS.any? { |tab| tab[:key] == "fee-defaulters" }
      refute People::StudentDirectory::TABS.any? { |tab| tab[:key] == "top-performers" }
    end

    test "stats count real students without fabricated solution metrics" do
      directory = People::StudentDirectory.new(school: @school, organisation: @organisation)
      stats = directory.stats.index_by(&:key)

      assert_operator stats["total"].value, :>=, 2
      assert_operator stats["unplaced"].value, :>=, 1
      assert_operator stats["new_this_month"].value, :>=, 1
      assert stats["unplaced"].available
      refute stats.key?("fee_defaulters")
      refute stats.key?("top_performers")
    end

    test "export csv includes student rows" do
      directory = People::StudentDirectory.new(school: @school, organisation: @organisation)
      csv = People::StudentCsvExporter.new(directory: directory).call

      assert_includes csv, "given_name"
      assert_includes csv, "Ama"
      assert_includes csv, "Primary 5 A"
    end

    test "pagination clamps stale pages and keeps filters while counting only once" do
      directory = People::StudentDirectory.new(school: @school, organisation: @organisation,
        params: { page: 999_999, q: "Ama", view: "table", gender: "female" })
      counts = []
      callback = ->(*args) { counts << args.last[:sql] if args.last[:sql].match?(/SELECT COUNT\(\*\) FROM "students"/) }
      ActiveSupport::Notifications.subscribed(callback, "sql.active_record") do
        assert_equal 1, directory.total_count
        assert_equal 1, directory.total_pages
        assert_equal 1, directory.page
        assert_equal 1, directory.query_params[:page]
      end
      assert_equal 1, counts.size
      assert_equal [ @active.id ], directory.rows.map { |row| row.student.id }
      assert_equal "Ama", directory.query_params(page: 2)[:q]
      assert_equal "table", directory.query_params(page: 2)[:view]
      assert_equal "female", directory.query_params(page: 2)[:gender]
      assert_equal 2, directory.query_params(page: 2)[:page]
    end

    private

    def create_student!(name, status:, identifier:)
      given, family = name.split(" ", 2)
      Student.create!(
        organisation: @organisation,
        school: @school,
        primary_campus: @campus,
        given_name: given,
        family_name: family,
        student_identifier: identifier,
        status: status,
        gender: "female"
      )
    end

    def place_student!(student, enrolled_on:)
      enrolment = Enrolment.create!(
        organisation: @organisation,
        school: @school,
        campus: @campus,
        student: student,
        academic_year: @year,
        status: "active",
        enrolled_on: enrolled_on
      )
      ClassPlacement.create!(
        organisation: @organisation,
        school: @school,
        enrolment: enrolment,
        class_section: @section,
        status: "current",
        placed_on: enrolled_on
      )
    end
  end
end
