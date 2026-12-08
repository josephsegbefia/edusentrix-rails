# frozen_string_literal: true

class BackgroundTask < ApplicationRecord
  STATUSES = %w[queued running completed failed cancelled].freeze

  belongs_to :organisation, optional: true
  belongs_to :school, optional: true
  belongs_to :actor, class_name: "User", optional: true

  validates :task_type, :status, :queue_name, :queued_at, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :progress_percent, numericality: { in: 0..100, allow_nil: true }
  validate :progress_requires_measurable

  scope :visible_to_actor, ->(user) { where(actor_id: user.id) }

  def mark_running!
    update!(status: "running", started_at: Time.current)
  end

  def mark_completed!(result: {})
    attrs = { status: "completed", completed_at: Time.current, result_payload: result }
    attrs[:progress_percent] = 100 if progress_measurable?
    update!(attrs)
  end

  def mark_failed!(message)
    update!(status: "failed", completed_at: Time.current, error_message: message.to_s.truncate(2000))
  end

  def mark_cancelled!
    update!(status: "cancelled", cancelled_at: Time.current, completed_at: Time.current)
  end

  def report_progress!(stage:, percent: nil)
    attrs = { progress_stage: stage }
    if progress_measurable?
      raise ArgumentError, "measurable tasks require percent" if percent.nil?
      attrs[:progress_percent] = percent
    end
    update!(attrs)
  end

  private

  def progress_requires_measurable
    return if progress_percent.nil? || progress_measurable?

    errors.add(:progress_percent, "cannot be set unless progress is measurable")
  end
end
