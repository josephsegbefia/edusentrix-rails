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
        demo_org_ids = DEMO_SCOPED.call(Organisation).pluck(:id)
        demo_school_ids = DEMO_SCOPED.call(School).pluck(:id)
        demo_campus_ids = DEMO_SCOPED.call(Campus).pluck(:id)
        demo_membership_ids = DEMO_SCOPED.call(Membership).pluck(:id)
        demo_user_ids = DEMO_SCOPED.call(User).pluck(:id)

        AuthSession.where(membership_id: demo_membership_ids).update_all(membership_id: nil) if demo_membership_ids.any?
        AuthSession.where(user_id: demo_user_ids).delete_all if demo_user_ids.any?

        # Clear institutional dependents that are not demo_key-tagged.
        if demo_org_ids.any?
          AuditEvent.where(organisation_id: demo_org_ids).delete_all
          Notification.where(organisation_id: demo_org_ids).delete_all
          BackgroundTask.where(organisation_id: demo_org_ids).delete_all
          OutboxEvent.where(organisation_id: demo_org_ids).delete_all if defined?(OutboxEvent)
          Invitation.where(organisation_id: demo_org_ids).delete_all
          InstitutionalFile.where(organisation_id: demo_org_ids).find_each do |file|
            file.document.purge if file.document.attached?
            file.delete
          end
        end
        AuditEvent.where(school_id: demo_school_ids).delete_all if demo_school_ids.any?
        AuditEvent.where(campus_id: demo_campus_ids).delete_all if demo_campus_ids.any?

        clear_shared_institutional_records!(demo_school_ids) if demo_school_ids.any?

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

    private

    def clear_shared_institutional_records!(demo_school_ids)
      StudentRegistrationDraft.where(school_id: demo_school_ids).delete_all
      GuardianRelationship.where(school_id: demo_school_ids).delete_all
      ClassPlacement.where(school_id: demo_school_ids).delete_all
      Enrolment.where(school_id: demo_school_ids).delete_all
      SubjectOffering.where(school_id: demo_school_ids).delete_all
      TeachingAssignment.where(school_id: demo_school_ids).delete_all
      ClassSection.where(school_id: demo_school_ids).update_all(class_teacher_staff_member_id: nil)
      ClassSection.where(school_id: demo_school_ids).delete_all
      Subject.where(school_id: demo_school_ids).delete_all
      AcademicPeriod.where(school_id: demo_school_ids).delete_all
      AcademicYear.where(school_id: demo_school_ids).delete_all
      EducationLevel.where(school_id: demo_school_ids).delete_all
      StaffMember.where(school_id: demo_school_ids).delete_all
      Guardian.where(school_id: demo_school_ids).delete_all
      Student.where(school_id: demo_school_ids).delete_all
    end
  end
end
