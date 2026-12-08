# frozen_string_literal: true

class Campus < ApplicationRecord
  include InstitutionalLifecycle

  belongs_to :organisation, inverse_of: :campuses
  belongs_to :school, inverse_of: :campuses
  has_many :memberships, dependent: :restrict_with_exception, inverse_of: :campus

  validates :display_name, presence: true
  validate :organisation_matches_school

  before_validation :sync_organisation_from_school

  scope :for_school, ->(school_id) { where(school_id: school_id) }
  scope :for_organisation, ->(organisation_id) { where(organisation_id: organisation_id) }

  private

  def sync_organisation_from_school
    return if school.blank?

    self.organisation_id = school.organisation_id
  end

  def organisation_matches_school
    return if school.blank? || organisation_id.blank?
    return if school.organisation_id == organisation_id

    errors.add(:organisation_id, "must match the campus school organisation")
  end
end
