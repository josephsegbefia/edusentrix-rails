# frozen_string_literal: true

module Family
  # Fail-closed guardian portal access policy.
  #
  # SECURITY DISPOSITION (ED2-07P):
  # - Guardian record existence is NOT sufficient for portal access.
  # - Contact email/phone is NOT proof of authority.
  # - emergency_contact / financial_responsibility alone do NOT grant portal access.
  # - Product-wide guardian invitation/onboarding remains security-blocked.
  # - Isolated verified access requires:
  #     guardian.user_id == actor.id
  #     active relationship
  #     relationship_type in parent|guardian
  #     portal_access_authorized == true
  class AccessPolicy
    AUTHORIZED_TYPES = %w[parent guardian].freeze

    # Product activation remains off until invitation + identity policy is approved.
    PRODUCT_PORTAL_ENABLED = false

    def initialize(user:)
      @user = user
    end

    def portal_enabled?
      PRODUCT_PORTAL_ENABLED
    end

    def linked_guardians
      Guardian.where(user_id: @user.id, status: "active")
    end

    def authorized_relationships
      GuardianRelationship.active
        .where(guardian_id: linked_guardians.select(:id))
        .where(relationship_type: AUTHORIZED_TYPES)
        .where(portal_access_authorized: true)
    end

    def can_access_portal?
      return false if linked_guardians.none?
      return false unless portal_enabled? || authorized_relationships.exists?

      authorized_relationships.exists?
    end

    def can_view_student?(student)
      return false unless student
      return false unless can_access_portal?

      authorized_relationships.exists?(student_id: student.id)
    end

    def students
      return Student.none unless can_access_portal?

      Student.where(id: authorized_relationships.select(:student_id)).order(:family_name, :given_name)
    end

    def disposition
      if portal_enabled? && authorized_relationships.exists?
        :active
      elsif authorized_relationships.exists?
        :isolated_verified_only
      else
        :security_blocked
      end
    end
  end
end
