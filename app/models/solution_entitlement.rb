# frozen_string_literal: true

class SolutionEntitlement < ApplicationRecord
  SOLUTION_KEYS = %w[
    timetable finance academics connect admissions attendance
    teaching workforce library commerce learn intelligence commercial
  ].freeze

  STATUSES = %w[active suspended expired].freeze

  belongs_to :organisation
  belongs_to :school, optional: true

  validates :solution_key, inclusion: { in: SOLUTION_KEYS }
  validates :status, inclusion: { in: STATUSES }
  validate :school_belongs_to_organisation

  scope :active, -> { where(status: "active") }

  def active?
    status == "active"
  end

  private

  def school_belongs_to_organisation
    return if school.blank?
    return if school.organisation_id == organisation_id

    errors.add(:school_id, "must belong to the entitlement organisation")
  end
end
