# frozen_string_literal: true

# NOTE (ED2-04 modal redo): Do NOT auto-populate operational academic/people records.
# Demo::SharedRecordsSeeder is disabled and raises if called.
# Owner-managed development databases must not receive fabricated institutional data.
# Use: CONFIRM=yes bin/rails demo:purge_operational to remove prior fabrications.

module Demo
  class Seeder
    def self.seed!(verbose: true)
      new(verbose: verbose).seed!
    end

    def initialize(verbose: true)
      @verbose = verbose
    end

    def seed!
      ensure_countries!
      organisations = seed_organisations!
      schools = seed_schools!(organisations)
      campuses = seed_campuses!(schools)
      users = seed_users!
      seed_memberships!(users, organisations, schools, campuses)
      seed_entitlements!(organisations, schools)
      log "Demo scenario seed complete (identity/institutions/entitlements only — no operational people/academic fabrications)."
      Validator.new.validate!
    end

    private

    def ensure_countries!
      CountryConfiguration.find_or_create_by!(country_code: "GH") do |c|
        c.display_name = "Ghana"
        c.default_currency = "GHS"
        c.default_locale = "en-GH"
        c.default_timezone = "Africa/Accra"
        c.phone_country_code = "+233"
        c.education_system_metadata = {}
        c.commercially_supported = false
        c.status = "active"
      end
      CountryConfiguration.find_or_create_by!(country_code: "NG") do |c|
        c.display_name = "Nigeria"
        c.default_currency = "NGN"
        c.default_locale = "en-NG"
        c.default_timezone = "Africa/Lagos"
        c.phone_country_code = "+234"
        c.education_system_metadata = {}
        c.commercially_supported = false
        c.status = "active"
      end
    end

    def seed_organisations!
      ScenarioCatalogue::ORGANISATIONS.each_with_object({}) do |(key, attrs), memo|
        record = Organisation.find_or_initialize_by(demo_key: key)
        record.assign_attributes(attrs.merge(status: "active"))
        record.save!
        memo[key] = record
        log "organisation #{key}"
      end
    end

    def seed_schools!(organisations)
      ScenarioCatalogue::SCHOOLS.each_with_object({}) do |(key, attrs), memo|
        org = organisations.fetch(attrs[:organisation_demo_key])
        record = School.find_or_initialize_by(demo_key: key)
        record.assign_attributes(
          organisation: org,
          display_name: attrs[:display_name],
          school_classification: attrs[:school_classification],
          country_code: attrs[:country_code],
          timezone: attrs[:timezone],
          status: "active"
        )
        record.save!
        memo[key] = record
        log "school #{key}"
      end
    end

    def seed_campuses!(schools)
      ScenarioCatalogue::CAMPUSES.each_with_object({}) do |(key, attrs), memo|
        school = schools.fetch(attrs[:school_demo_key])
        record = Campus.find_or_initialize_by(demo_key: key)
        record.assign_attributes(
          school: school,
          display_name: attrs[:display_name],
          location_label: attrs[:location_label],
          status: "active"
        )
        record.save!
        memo[key] = record
        log "campus #{key}"
      end
    end

    def seed_users!
      ScenarioCatalogue::USERS.each_with_object({}) do |(key, attrs), memo|
        record = User.find_or_initialize_by(demo_key: key)
        record.assign_attributes(
          display_name: attrs[:display_name],
          primary_email: attrs[:primary_email],
          primary_phone_e164: attrs[:primary_phone_e164],
          platform_operator: attrs.fetch(:platform_operator, false),
          status: attrs[:status] || "active",
          phone_verified_at: nil,
          email_verified_at: nil
        )
        record.save!
        memo[key] = record
        log "user #{key}"
      end
    end

    def seed_memberships!(users, organisations, schools, campuses)
      ScenarioCatalogue::MEMBERSHIPS.each do |spec|
        user = users.fetch(spec[:user])
        org = organisations.fetch(spec[:organisation])
        school = spec[:school] ? schools.fetch(spec[:school]) : nil
        campus = spec[:campus] ? campuses.fetch(spec[:campus]) : nil

        membership = Membership.find_or_initialize_by(demo_key: spec[:demo_key])
        membership.assign_attributes(
          user: user,
          organisation: org,
          school: school,
          campus: campus,
          scope_type: spec[:scope_type],
          status: spec[:status] || "active",
          activated_at: (spec[:status].blank? || spec[:status] == "active") ? Time.current : membership.activated_at,
          suspended_at: spec[:status] == "suspended" ? Time.current : nil,
          revoked_at: spec[:status] == "revoked" ? Time.current : nil
        )
        membership.save!

        desired_roles = Array(spec[:roles])
        membership.role_assignments.where.not(role_key: desired_roles).find_each(&:destroy!)
        desired_roles.each do |role_key|
          RoleAssignment.find_or_create_by!(membership: membership, role_key: role_key)
        end
        log "membership #{spec[:demo_key]}"
      end
    end

    def seed_entitlements!(organisations, schools)
      ScenarioCatalogue::ENTITLEMENTS.each do |spec|
        record = SolutionEntitlement.find_or_initialize_by(demo_key: spec[:demo_key])
        record.assign_attributes(
          organisation: organisations.fetch(spec[:organisation]),
          school: schools.fetch(spec[:school]),
          solution_key: spec[:solution_key],
          status: spec.fetch(:status, "active")
        )
        record.save!
        log "entitlement #{spec[:demo_key]}"
      end
    end

    def log(message)
      puts "[demo] #{message}" if @verbose
    end
  end
end
