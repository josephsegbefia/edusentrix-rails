# frozen_string_literal: true

require "test_helper"
require Rails.root.join("lib/demo/scenario_catalogue")
require Rails.root.join("lib/demo/seeder")
require Rails.root.join("lib/demo/validator")
require Rails.root.join("lib/demo/restorer")

class DemoSeederTest < ActiveSupport::TestCase
  test "demo seed is idempotent and validates" do
    enquiry_count = MarketingEnquiry.count

    Demo::Seeder.seed!(verbose: false)
    first_org_id = Organisation.find_by!(demo_key: "sunrise_education_group").id

    Demo::Seeder.seed!(verbose: false)
    assert_equal first_org_id, Organisation.find_by!(demo_key: "sunrise_education_group").id
    assert Demo::Validator.new.validate.ok?
    assert_equal enquiry_count, MarketingEnquiry.count
  end

  test "demo restore requires confirmation and preserves marketing enquiries" do
    Demo::Seeder.seed!(verbose: false)
    MarketingEnquiry.create!(
      kind: "early_access",
      full_name: "Keep Me",
      organisation_name: "Real Enquiry School",
      country: "Ghana",
      contact: "keep@example.com"
    )
    enquiry_ids = MarketingEnquiry.pluck(:id)

    assert_raises(RuntimeError) { Demo::Restorer.restore!(confirm: "no") }

    Demo::Restorer.restore!(confirm: "yes")
    assert Organisation.exists?(demo_key: "sunrise_education_group")
    assert_equal enquiry_ids.sort, MarketingEnquiry.pluck(:id).sort
  end

  test "demo restore does not delete non-demo institutional records or users" do
    create_country!(code: "GH")
    real_org = Organisation.create!(
      display_name: "Real Non-Demo Org",
      country_code: "GH",
      default_timezone: "Africa/Accra",
      demo_key: nil
    )
    real_user = User.create!(
      display_name: "Real Non-Demo User",
      primary_email: "real-user@example.com",
      demo_key: nil
    )
    Demo::Seeder.seed!(verbose: false)

    Demo::Restorer.restore!(confirm: "yes")

    assert Organisation.exists?(id: real_org.id)
    assert_nil Organisation.find(real_org.id).demo_key
    assert User.exists?(id: real_user.id)
    assert_nil User.find(real_user.id).demo_key
    assert Organisation.exists?(demo_key: "sunrise_education_group")
  end


  test "empty demo school has no campuses" do
    Demo::Seeder.seed!(verbose: false)
    school = School.find_by!(demo_key: "empty_school")
    assert_equal 0, school.campuses.count
  end

  test "suspended and revoked memberships exist" do
    Demo::Seeder.seed!(verbose: false)
    assert Membership.find_by!(demo_key: "m_suspended_membership").suspended?
    assert Membership.find_by!(demo_key: "m_revoked_membership").revoked?
  end
end
