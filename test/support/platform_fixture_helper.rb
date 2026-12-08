# frozen_string_literal: true

module PlatformFixtureHelper
  def create_country!(code: "GH", **attrs)
    CountryConfiguration.find_or_create_by!(country_code: code) do |country|
      country.display_name = attrs[:display_name] || (code == "GH" ? "Ghana" : "Country #{code}")
      country.default_currency = attrs[:default_currency] || (code == "GH" ? "GHS" : "USD")
      country.default_locale = attrs[:default_locale] || "en"
      country.default_timezone = attrs[:default_timezone] || "UTC"
      country.phone_country_code = attrs[:phone_country_code] || "+233"
      country.education_system_metadata = attrs[:education_system_metadata] || {}
      country.commercially_supported = attrs.fetch(:commercially_supported, false)
      country.status = attrs[:status] || "active"
    end
  end

  def build_org_graph!
    create_country!(code: "GH")
    create_country!(code: "NG")

    org_a = Organisation.create!(display_name: "Organisation A", country_code: "GH", default_timezone: "Africa/Accra")
    org_b = Organisation.create!(display_name: "Organisation B", country_code: "NG", default_timezone: "Africa/Lagos")

    school_a1 = School.create!(organisation: org_a, display_name: "School A1", school_classification: "primary", country_code: "GH", timezone: "Africa/Accra")
    school_a2 = School.create!(organisation: org_a, display_name: "School A2", school_classification: "secondary", country_code: "GH", timezone: "Africa/Accra")
    school_b1 = School.create!(organisation: org_b, display_name: "School B1", school_classification: "mixed", country_code: "NG", timezone: "Africa/Lagos")

    campus_a1_main = Campus.create!(school: school_a1, display_name: "A1 Main")
    campus_a1_east = Campus.create!(school: school_a1, display_name: "A1 East")
    campus_a2_main = Campus.create!(school: school_a2, display_name: "A2 Main")

    suspended_school = School.create!(organisation: org_a, display_name: "Suspended School", school_classification: "other", country_code: "GH", timezone: "Africa/Accra", status: "suspended")

    {
      org_a: org_a,
      org_b: org_b,
      school_a1: school_a1,
      school_a2: school_a2,
      school_b1: school_b1,
      campus_a1_main: campus_a1_main,
      campus_a1_east: campus_a1_east,
      campus_a2_main: campus_a2_main,
      suspended_school: suspended_school
    }
  end

  def create_user!(name:, email: nil, phone: nil, **attrs)
    User.create!(
      display_name: name,
      primary_email: email,
      primary_phone_e164: phone,
      status: attrs[:status] || "active",
      platform_operator: attrs.fetch(:platform_operator, false),
      email_verified_at: attrs[:email_verified_at],
      phone_verified_at: attrs[:phone_verified_at]
    )
  end

  def create_membership!(user:, organisation:, scope_type:, school: nil, campus: nil, status: "active", roles: [])
    membership = Membership.create!(
      user: user,
      organisation: organisation,
      school: school,
      campus: campus,
      scope_type: scope_type,
      status: status,
      activated_at: (status == "active" ? Time.current : nil)
    )
    Array(roles).each do |role_key|
      RoleAssignment.create!(membership: membership, role_key: role_key)
    end
    membership
  end

  def entitle!(organisation:, solution_key:, school: nil)
    SolutionEntitlement.create!(organisation: organisation, school: school, solution_key: solution_key, status: "active")
  end
end
