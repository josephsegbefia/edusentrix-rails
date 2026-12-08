# frozen_string_literal: true

module Demo
  class Validator
    Result = Data.define(:ok, :errors) do
      def ok?
        ok
      end
    end

    def self.validate!
      new.validate!
    end

    def validate!
      result = validate
      raise "Demo validation failed:\n#{result.errors.join("\n")}" unless result.ok?

      result
    end

    def validate
      errors = []

      ScenarioCatalogue::ORGANISATIONS.each_key do |key|
        errors << "missing organisation #{key}" unless Organisation.exists?(demo_key: key)
      end
      ScenarioCatalogue::SCHOOLS.each_key do |key|
        errors << "missing school #{key}" unless School.exists?(demo_key: key)
      end
      ScenarioCatalogue::CAMPUSES.each_key do |key|
        errors << "missing campus #{key}" unless Campus.exists?(demo_key: key)
      end
      ScenarioCatalogue::USERS.each_key do |key|
        errors << "missing user #{key}" unless User.exists?(demo_key: key)
      end
      ScenarioCatalogue::MEMBERSHIPS.each do |spec|
        errors << "missing membership #{spec[:demo_key]}" unless Membership.exists?(demo_key: spec[:demo_key])
      end

      if (empty = School.find_by(demo_key: "empty_school"))
        errors << "empty_school unexpectedly has campuses" if empty.campuses.exists?
      end

      suspended = Membership.find_by(demo_key: "m_suspended_membership")
      errors << "expected suspended membership" unless suspended&.suspended?

      revoked = Membership.find_by(demo_key: "m_revoked_membership")
      errors << "expected revoked membership" unless revoked&.revoked?

      platform = User.find_by(demo_key: "demo_platform_admin")
      errors << "platform admin missing platform_operator" unless platform&.platform_operator?

      Result.new(errors.empty?, errors)
    end
  end
end
