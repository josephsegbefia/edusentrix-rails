# frozen_string_literal: true

class StudentRegistrationDraft < ApplicationRecord
  STEPS = %w[personal placement guardians additional review].freeze
  STATUSES = %w[draft completed abandoned].freeze

  belongs_to :organisation
  belongs_to :school
  belongs_to :actor, class_name: "User", foreign_key: :actor_user_id
  belongs_to :completed_student, class_name: "Student", optional: true

  validates :current_step, inclusion: { in: STEPS }
  validates :status, inclusion: { in: STATUSES }
  validates :idempotency_key, presence: true, uniqueness: true

  scope :open, -> { where(status: "draft") }

  def step_completed?(step)
    Array(completed_steps).map(&:to_s).include?(step.to_s)
  end

  def expired?
    expires_at.present? && expires_at <= Time.current
  end
end

