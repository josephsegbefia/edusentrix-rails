# frozen_string_literal: true

# Core named school-week routine (ED2-07S-02). Free Core — no Timetable entitlement.
class SchedulingRoutine < ApplicationRecord
  self.table_name = "scheduling_routines"

  APPROACHES = %w[structured flexible mixed_segment].freeze
  STATUSES = %w[draft ready active superseded archived].freeze

  belongs_to :organisation
  belongs_to :school
  belongs_to :confirmed_by, class_name: "User", optional: true
  belongs_to :superseded_by, class_name: "SchedulingRoutine", optional: true

  has_many :intervals,
           class_name: "SchedulingRoutineInterval",
           foreign_key: :routine_id,
           inverse_of: :routine,
           dependent: :destroy
  has_many :assignments,
           class_name: "SchedulingRoutineAssignment",
           foreign_key: :routine_id,
           inverse_of: :routine,
           dependent: :restrict_with_exception

  validates :name, :timezone, :status, :approach, presence: true
  validates :approach, inclusion: { in: APPROACHES }
  validates :status, inclusion: { in: STATUSES }
  validates :transition_minutes, numericality: { greater_than_or_equal_to: 0, only_integer: true }
  validate :boundary_times_valid

  scope :for_school, ->(school) { where(school_id: school.id) }
  scope :active, -> { where(status: "active") }
  scope :editable, -> { where(status: %w[draft ready]) }

  def confirmable?
    status.in?(%w[draft ready]) && intervals.any?
  end

  def locked_history?
    status.in?(%w[active superseded archived]) && confirmed_at.present?
  end

  private

  def boundary_times_valid
    %i[
      opens_at_local closes_at_local teaching_starts_at_local teaching_ends_at_local
      arrival_starts_at_local arrival_ends_at_local dismissal_starts_at_local dismissal_ends_at_local
    ].each do |attr|
      value = public_send(attr)
      next if value.blank?
      errors.add(attr, "must be HH:MM") unless Scheduling::TimeMath.valid_hhmm?(value)
    end
  end
end
