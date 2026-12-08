# frozen_string_literal: true

require "test_helper"

class InstitutionalHierarchyTest < ActiveSupport::TestCase
  setup do
    @graph = build_org_graph!
  end

  test "organisation school campus ancestry is consistent" do
    assert_equal @graph[:org_a].id, @graph[:school_a1].organisation_id
    assert_equal @graph[:org_a].id, @graph[:campus_a1_main].organisation_id
    assert_equal @graph[:school_a1].id, @graph[:campus_a1_main].school_id
  end

  test "rejects campus linked to unrelated organisation via database composite fk" do
    error = assert_raises(ActiveRecord::InvalidForeignKey) do
      ActiveRecord::Base.connection.execute(<<~SQL)
        INSERT INTO campuses (id, school_id, organisation_id, display_name, status, created_at, updated_at)
        VALUES (
          '#{SecureRandom.uuid}',
          '#{@graph[:school_a1].id}',
          '#{@graph[:org_b].id}',
          'Cross tenant campus',
          'active',
          NOW(),
          NOW()
        )
      SQL
    end
    assert_match(/fk_campuses_school_organisation_ancestry/, error.message)
  end



  test "rejects school without organisation" do
    school = School.new(display_name: "Orphan", country_code: "GH", timezone: "UTC")
    assert_not school.valid?
  end

  test "scoped queries stay within organisation" do
    schools = Tenancy::ScopedQuery.schools_for(@graph[:org_a])
    assert_includes schools, @graph[:school_a1]
    assert_includes schools, @graph[:school_a2]
    assert_not_includes schools, @graph[:school_b1]
  end

  test "missing tenant context fails closed for scoped helpers" do
    assert_raises(Authorization::ContextError) { Tenancy::ScopedQuery.schools_for(nil) }
  end

  test "institutional lifecycle statuses" do
    @graph[:school_a1].suspend!
    assert @graph[:school_a1].suspended?
    @graph[:school_a1].archive!
    assert @graph[:school_a1].archived?
  end

  test "destroying organisation with schools is restricted" do
    assert_raises(ActiveRecord::DeleteRestrictionError) { @graph[:org_a].destroy! }
  end

  test "country configuration is not a commercial claim by default" do
    gh = CountryConfiguration.find_by!(country_code: "GH")
    assert_not gh.commercially_supported?
  end

  test "database rejects invalid school classification" do
    assert_raises(ActiveRecord::StatementInvalid) do
      School.insert({
        id: SecureRandom.uuid,
        organisation_id: @graph[:org_a].id,
        display_name: "Bad class",
        school_classification: "ghana_only",
        country_code: "GH",
        timezone: "UTC",
        status: "active",
        created_at: Time.current,
        updated_at: Time.current
      })
    end
  end
end
