# frozen_string_literal: true

# Clock-time interval within a Core scheduling routine (ED2-07S-02).
class SchedulingRoutineInterval < ApplicationRecord
  self.table_name = "scheduling_routine_intervals"

  CLASSIFICATIONS = %w[
    ordinary_teaching flexible_teaching protected_non_teaching break meal
    assembly registration transition arrival dismissal independent_study
    custom unallocated unknown
  ].freeze

  PLACEMENT_RULES = %w[fixed relative_after_period flexible_window unknown].freeze
  PROVENANCES = %w[confirmed derived suggested reused unknown].freeze

  PROTECTED = %w[
    protected_non_teaching break meal assembly registration arrival dismissal custom
  ].freeze

  belongs_to :routine, class_name: "SchedulingRoutine", inverse_of: :intervals

  validates :classification, :label, :placement_rule, :provenance, presence: true
  validates :classification, inclusion: { in: CLASSIFICATIONS }
  validates :placement_rule, inclusion: { in: PLACEMENT_RULES }
  validates :provenance, inclusion: { in: PROVENANCES }
  validate :times_or_placement_present
  validate :duration_matches_times

  scope :ordered, -> { order(:position, :starts_at_local, :id) }
  scope :teaching, -> { where(classification: %w[ordinary_teaching flexible_teaching]) }
  scope :protected_non_teaching, -> { where(classification: PROTECTED) }

  def protected?
    classification.in?(PROTECTED)
  end

  def teaching?
    classification.in?(%w[ordinary_teaching flexible_teaching])
  end

  def half_open_range
    return nil if starts_at_local.blank? || ends_at_local.blank?

    Scheduling::TimeMath.half_open(starts_at_local, ends_at_local)
  end

  private

  def times_or_placement_present
    return if placement_rule == "relative_after_period" && placement_payload.present?
    return if starts_at_local.present? && ends_at_local.present?

    errors.add(:base, "interval requires clock times or a relative placement rule")
  end

  def duration_matches_times
    return if starts_at_local.blank? || ends_at_local.blank? || duration_minutes.blank?
    return unless Scheduling::TimeMath.valid_hhmm?(starts_at_local)
    return unless Scheduling::TimeMath.valid_hhmm?(ends_at_local)

    expected = Scheduling::TimeMath.duration_minutes(starts_at_local, ends_at_local)
    errors.add(:duration_minutes, "must equal clock span (#{expected})") if duration_minutes != expected
  end
end
