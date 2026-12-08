# frozen_string_literal: true

module Demo
  # Restores only demo_key-tagged records. Never truncates the database.
  # Never deletes marketing enquiries or non-demo records.
  class Restorer
    DEMO_SCOPED = ->(relation) { relation.where.not(demo_key: nil) }

    def self.restore!(confirm:)
      new.restore!(confirm: confirm)
    end

    def restore!(confirm:)
      unless confirm.to_s == "yes"
        raise "Refusing demo restore without CONFIRM=yes (operates only on demo_key records)"
      end

      enquiry_ids_before = MarketingEnquiry.pluck(:id)
      non_demo_org_ids = Organisation.where(demo_key: nil).pluck(:id)
      non_demo_user_ids = User.where(demo_key: nil).pluck(:id)

      ActiveRecord::Base.transaction do
        DEMO_SCOPED.call(Membership).find_each do |membership|
          membership.permission_overrides.delete_all
          membership.role_assignments.delete_all
          membership.delete
        end

        DEMO_SCOPED.call(SolutionEntitlement).delete_all
        DEMO_SCOPED.call(Campus).delete_all
        DEMO_SCOPED.call(School).delete_all
        DEMO_SCOPED.call(Organisation).delete_all
        DEMO_SCOPED.call(User).delete_all
      end

      if MarketingEnquiry.pluck(:id).sort != enquiry_ids_before.sort
        raise "Demo restore aborted safety check: marketing enquiries changed"
      end
      if Organisation.where(demo_key: nil).pluck(:id).sort != non_demo_org_ids.sort
        raise "Demo restore aborted safety check: non-demo organisations changed"
      end
      if User.where(demo_key: nil).pluck(:id).sort != non_demo_user_ids.sort
        raise "Demo restore aborted safety check: non-demo users changed"
      end

      Seeder.seed!(verbose: true)
    end
  end
end
