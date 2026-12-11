# frozen_string_literal: true

class SolutionEntitlement < ApplicationRecord
  SOLUTION_KEYS = %w[
    timetable finance academics connect admissions attendance
    teaching workforce library commerce learn intelligence commercial
  ].freeze

  STATUSES = %w[active suspended expired].freeze

  ACCESS_MODES = %w[full historical_readonly export_only none].freeze
  SOURCES = %w[manual subscription platform_grant test].freeze

  belongs_to :organisation
  belongs_to :school, optional: true

  validates :solution_key, inclusion: { in: SOLUTION_KEYS }
  validates :status, inclusion: { in: STATUSES }
  validates :access_mode, inclusion: { in: ACCESS_MODES }, allow_nil: true
  validates :source, inclusion: { in: SOURCES }, allow_nil: true
  validate :school_belongs_to_organisation

  scope :active, -> {
    where(status: "active").where("starts_at IS NULL OR starts_at <= ?", Time.current)
      .where("ends_at IS NULL OR ends_at > ?", Time.current)
  }

  def active?
    return false unless status == "active"
    return false if starts_at.present? && starts_at > Time.current
    return false if ends_at.present? && ends_at <= Time.current

    true
  end

  def operational?
    active? && (access_mode.blank? || access_mode == "full")
  end

  private

  def school_belongs_to_organisation
    return if school.blank?
    return if school.organisation_id == organisation_id

    errors.add(:school_id, "must belong to the entitlement organisation")
  end
end
