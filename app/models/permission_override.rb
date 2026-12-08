# frozen_string_literal: true

class PermissionOverride < ApplicationRecord
  EFFECTS = %w[grant revoke].freeze

  belongs_to :membership, inverse_of: :permission_overrides

  validates :permission_key, presence: true
  validates :effect, inclusion: { in: EFFECTS }
  validates :permission_key, uniqueness: { scope: :membership_id }
  validate :permission_must_be_known

  private

  def permission_must_be_known
    return if Authorization::PermissionCatalogue.known?(permission_key)

    errors.add(:permission_key, "is unknown")
  end
end
