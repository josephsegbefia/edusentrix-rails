# frozen_string_literal: true

class RoleAssignment < ApplicationRecord
  belongs_to :membership, inverse_of: :role_assignments

  validates :role_key, presence: true, inclusion: { in: ->(_) { Authorization::RoleCatalogue.keys } }
  validates :role_key, uniqueness: { scope: :membership_id }

  validate :role_allowed_for_scope

  private

  def role_allowed_for_scope
    return if membership.blank?
    return if Authorization::RoleCatalogue.allowed_for_scope?(role_key, membership.scope_type)

    errors.add(:role_key, "is not valid for #{membership.scope_type} memberships")
  end
end
