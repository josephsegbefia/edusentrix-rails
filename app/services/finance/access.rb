# frozen_string_literal: true

module Finance
  class Access
    class Denied < StandardError; end

    TEMPLATES = {
      "finance_director" => %w[read treasury.read configure prepare review post periods.prepare periods.review],
      "finance_manager" => %w[read treasury.read configure prepare review post periods.prepare periods.review],
      "accountant" => %w[read treasury.read configure prepare post periods.prepare],
      "bursar" => %w[read treasury.read prepare],
      "cashier" => %w[treasury.read],
      "collections_officer" => %w[treasury.read],
      "treasury_officer" => %w[read treasury.read configure],
      "accounts_payable_officer" => %w[read],
      "procurement_officer" => %w[read],
      "budget_officer" => %w[read],
      "internal_auditor" => %w[read treasury.read],
      "external_auditor" => %w[read treasury.read]
    }.transform_values(&:freeze).freeze
    CUSTOM_PERMISSIONS = TEMPLATES.values.flatten.uniq.freeze
    STAFF_ROLES = %w[organisation_owner school_owner school_administrator bursar teacher admissions_officer librarian general_staff].freeze
    OWNER_PERMISSIONS = %w[read treasury.read setup configure prepare post periods.prepare governance].freeze

    attr_reader :actor, :membership, :school

    def initialize(actor:, membership:, school:)
      @actor = actor
      @membership = membership
      @school = school
    end

    def enabled?
      actor&.active? && membership&.active? && membership.user_id == actor.id &&
        school&.active? && membership.organisation_id == school.organisation_id &&
        membership.organisation.active? && membership.covers_school?(school.id) &&
        Entitlements::Gate.enabled?("finance", organisation: school.organisation, school: school)
    end

    def visible?
      enabled? && (owner? || (Grant.table_exists? && Grant.current.joins(book: :entity)
        .where(membership: membership, finance_entities: { school_id: school.id }).exists?))
    end

    def owner?
      membership && membership.scope_type != "campus" &&
        membership.role_assignments.where(role_key: %w[school_owner organisation_owner]).exists?
    end

    def allows?(permission, book: nil, treasury: nil, amount_minor: nil)
      return false unless enabled?
      return false if book && book.school.id != school.id
      return false if treasury && treasury.book_id != book&.id
      return false if membership.permission_overrides.exists?(permission_key: "finance.foundation.#{permission}", effect: "revoke")
      return true if owner? && OWNER_PERMISSIONS.include?(permission)
      return false unless book

      grants(book).any? do |grant|
        next false unless grant.permissions.include?(permission) && applies?(grant, treasury)
        next true unless permission == "review"

        grant.approval_limit_minor.present? && amount_minor.present? && amount_minor <= grant.approval_limit_minor
      end
    end

    def authorize!(permission, **scope)
      raise Denied, "You do not have financial authority for this action and scope." unless allows?(permission, **scope)
    end

    def grants(book)
      book.grants.current.where(membership_id: membership.id)
    end

    def self.eligible_staff(book)
      book.school.organisation.memberships.active.joins(:user, :role_assignments)
        .where(school_id: [nil, book.school.id], users: { status: "active" }, role_assignments: { role_key: STAFF_ROLES })
        .distinct
    end

    # Approver revalidation must see current memberships, role grants and entitlement.
    def self.for_user(book, user_id)
      book.school.organisation.memberships.active.includes(:user).where(user_id: user_id, school_id: [nil, book.school.id]).map do |membership|
        new(actor: membership.user, membership: membership, school: book.school)
      end
    end

    private

    def applies?(grant, treasury)
      campus_id = membership.campus_id || grant.campus_id
      return true if campus_id.nil? && grant.treasury_account_id.nil?
      return false unless treasury
      return false if campus_id && treasury.campus_id != campus_id

      grant.treasury_account_id.nil? || grant.treasury_account_id == treasury.id
    end
  end
end
