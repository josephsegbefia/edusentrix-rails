# frozen_string_literal: true

module Demo
  # Deterministic fictional demo catalogue for development testing (ED2-DEV-01).
  module ScenarioCatalogue
    ORGANISATIONS = {
      "sunrise_education_group" => {
        display_name: "Sunrise Education Group",
        legal_name: "Sunrise Education Group Ltd",
        country_code: "GH",
        default_timezone: "Africa/Accra",
        governance_mode: "educational_organisation"
      },
      "oakwood_education_trust" => {
        display_name: "Oakwood Education Trust",
        legal_name: "Oakwood Education Trust",
        country_code: "NG",
        default_timezone: "Africa/Lagos",
        governance_mode: "educational_organisation"
      }
    }.freeze

    SCHOOLS = {
      "sunrise_academy" => {
        organisation_demo_key: "sunrise_education_group",
        display_name: "Sunrise Academy",
        school_classification: "primary",
        country_code: "GH",
        timezone: "Africa/Accra"
      },
      "sunrise_international" => {
        organisation_demo_key: "sunrise_education_group",
        display_name: "Sunrise International School",
        school_classification: "secondary",
        country_code: "GH",
        timezone: "Africa/Accra"
      },
      "oakwood_prep" => {
        organisation_demo_key: "oakwood_education_trust",
        display_name: "Oakwood Preparatory School",
        school_classification: "early_childhood",
        country_code: "NG",
        timezone: "Africa/Lagos"
      },
      "empty_school" => {
        organisation_demo_key: "oakwood_education_trust",
        display_name: "Empty Demo School",
        school_classification: "other",
        country_code: "NG",
        timezone: "Africa/Lagos"
      }
    }.freeze

    CAMPUSES = {
      "sunrise_academy_main" => { school_demo_key: "sunrise_academy", display_name: "Main Campus", location_label: "Accra" },
      "sunrise_academy_east" => { school_demo_key: "sunrise_academy", display_name: "East Campus", location_label: "Tema" },
      "sunrise_international_main" => { school_demo_key: "sunrise_international", display_name: "Main Campus", location_label: "Accra" },
      "oakwood_prep_main" => { school_demo_key: "oakwood_prep", display_name: "Main Campus", location_label: "Lagos" }
    }.freeze

    # Personas follow approved role catalogue. No competing role system.
    USERS = {
      "demo_platform_admin" => {
        display_name: "Ada Platform",
        primary_email: "ada.platform@demo.edusentrix.local",
        primary_phone_e164: "+233200000001",
        platform_operator: true
      },
      "demo_org_admin" => {
        display_name: "Kwame Org Owner",
        primary_email: "kwame.org@demo.edusentrix.local",
        primary_phone_e164: "+233200000002"
      },
      "demo_school_owner" => {
        display_name: "Ama School Owner",
        primary_email: "ama.owner@demo.edusentrix.local",
        primary_phone_e164: "+233200000003"
      },
      "demo_school_admin" => {
        display_name: "Kojo Administrator",
        primary_email: "kojo.admin@demo.edusentrix.local",
        primary_phone_e164: "+233200000004"
      },
      "demo_teacher" => {
        display_name: "Efua Teacher",
        primary_email: "efua.teacher@demo.edusentrix.local",
        primary_phone_e164: "+233200000005"
      },
      "demo_bursar" => {
        display_name: "Yaw Bursar",
        primary_email: "yaw.bursar@demo.edusentrix.local",
        primary_phone_e164: "+233200000006"
      },
      "demo_parent" => {
        display_name: "Akosua Parent",
        primary_email: "akosua.parent@demo.edusentrix.local",
        primary_phone_e164: "+233200000007"
      },
      "demo_student" => {
        display_name: "Kofi Student",
        primary_email: "kofi.student@demo.edusentrix.local",
        primary_phone_e164: "+233200000008"
      },
      "demo_multi_school" => {
        display_name: "Mensah Multi-School",
        primary_email: "mensah.multi@demo.edusentrix.local",
        primary_phone_e164: "+233200000009"
      },
      "demo_independent_learner" => {
        display_name: "Nana Independent",
        primary_email: "nana.learn@demo.edusentrix.local",
        primary_phone_e164: "+233200000010"
      },
      "demo_suspended_user" => {
        display_name: "Suspended Demo User",
        primary_email: "suspended.user@demo.edusentrix.local",
        primary_phone_e164: "+233200000011",
        status: "suspended"
      },
      "demo_oakwood_admin" => {
        display_name: "Chioma Oakwood Admin",
        primary_email: "chioma.admin@demo.edusentrix.local",
        primary_phone_e164: "+234800000001"
      }
    }.freeze

    MEMBERSHIPS = [
      { demo_key: "m_org_admin", user: "demo_org_admin", organisation: "sunrise_education_group", scope_type: "organisation", roles: %w[organisation_owner] },
      { demo_key: "m_school_owner", user: "demo_school_owner", organisation: "sunrise_education_group", school: "sunrise_academy", scope_type: "school", roles: %w[school_owner] },
      { demo_key: "m_school_admin", user: "demo_school_admin", organisation: "sunrise_education_group", school: "sunrise_academy", scope_type: "school", roles: %w[school_administrator] },
      { demo_key: "m_teacher", user: "demo_teacher", organisation: "sunrise_education_group", school: "sunrise_academy", campus: "sunrise_academy_main", scope_type: "campus", roles: %w[teacher] },
      { demo_key: "m_bursar", user: "demo_bursar", organisation: "sunrise_education_group", school: "sunrise_academy", scope_type: "school", roles: %w[bursar] },
      { demo_key: "m_parent", user: "demo_parent", organisation: "sunrise_education_group", school: "sunrise_academy", scope_type: "school", roles: %w[parent_guardian] },
      { demo_key: "m_student", user: "demo_student", organisation: "sunrise_education_group", school: "sunrise_academy", scope_type: "school", roles: %w[student] },
      { demo_key: "m_multi_a", user: "demo_multi_school", organisation: "sunrise_education_group", school: "sunrise_academy", scope_type: "school", roles: %w[teacher] },
      { demo_key: "m_multi_b", user: "demo_multi_school", organisation: "sunrise_education_group", school: "sunrise_international", scope_type: "school", roles: %w[parent_guardian] },
      { demo_key: "m_independent", user: "demo_independent_learner", organisation: "sunrise_education_group", scope_type: "organisation", roles: %w[independent_learner] },
      { demo_key: "m_suspended_membership", user: "demo_school_admin", organisation: "sunrise_education_group", school: "sunrise_international", scope_type: "school", roles: %w[school_administrator], status: "suspended" },
      { demo_key: "m_revoked_membership", user: "demo_teacher", organisation: "sunrise_education_group", school: "sunrise_international", scope_type: "school", roles: %w[teacher], status: "revoked" },
      { demo_key: "m_oakwood_admin", user: "demo_oakwood_admin", organisation: "oakwood_education_trust", school: "oakwood_prep", scope_type: "school", roles: %w[school_administrator] }
    ].freeze

    # Internal entitlement fixtures for ED2-04E scenarios (not customer subscriptions).
    # 1) Core-only → empty_school (no rows)
    # 2) Timetable-only → oakwood_prep
    # 3–5) Multi / Timetable+Finance → sunrise_academy (+ attendance)
    # 6) Expired/revoked → sunrise_international finance expired
    # 7) Entitled school + user lacking permission → teacher on sunrise_academy (timetable entitled; teacher lacks billing.subscription.read? has timetable.read)
    ENTITLEMENTS = [
      { demo_key: "ent_sunrise_academy_timetable", organisation: "sunrise_education_group", school: "sunrise_academy", solution_key: "timetable" },
      { demo_key: "ent_sunrise_academy_attendance", organisation: "sunrise_education_group", school: "sunrise_academy", solution_key: "attendance" },
      { demo_key: "ent_sunrise_academy_finance", organisation: "sunrise_education_group", school: "sunrise_academy", solution_key: "finance" },
      { demo_key: "ent_oakwood_prep_timetable_only", organisation: "oakwood_education_trust", school: "oakwood_prep", solution_key: "timetable" },
      { demo_key: "ent_sunrise_international_finance_expired", organisation: "sunrise_education_group", school: "sunrise_international", solution_key: "finance", status: "expired" }
    ].freeze

    module_function

    def allowlisted_user_demo_keys
      USERS.keys
    end
  end
end
