# frozen_string_literal: true

# Adaptive School week setup draft persistence (ED2-07S-02). Free Core.
class SchedulingSetupSession < ApplicationRecord
  self.table_name = "scheduling_setup_sessions"

  STATUSES = %w[in_progress completed abandoned].freeze

  belongs_to :organisation
  belongs_to :school
  belongs_to :actor, class_name: "User"
  belongs_to :active_routine, class_name: "SchedulingRoutine", optional: true

  validates :status, inclusion: { in: STATUSES }
  validates :current_question, presence: true
  validate :tenant_consistency

  scope :open_for, ->(school, actor) {
    where(school_id: school.id, actor_id: actor.id, status: "in_progress")
  }

  def answer(key)
    answers[key.to_s]
  end

  def write_answer!(key, value, provenance: "confirmed")
    self.answers = answers.merge(
      key.to_s => { "value" => value, "provenance" => provenance, "at" => Time.current.iso8601 }
    )
    save!
  end

  private

  def tenant_consistency
    return unless active_routine

    if active_routine.school_id != school_id || active_routine.organisation_id != organisation_id
      errors.add(:active_routine_id, "must belong to the same school")
    end
  end
end
