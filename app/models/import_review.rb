# frozen_string_literal: true

class ImportReview < ApplicationRecord
  IMPORT_TYPES = %w[students staff].freeze
  STATUSES = %w[staged confirmed processing completed failed expired cancelled].freeze
  DEFAULT_TTL = 24.hours

  belongs_to :actor, class_name: "User"
  belongs_to :membership
  belongs_to :organisation
  belongs_to :school
  belongs_to :background_task, optional: true

  has_one_attached :source_file

  validates :import_type, inclusion: { in: IMPORT_TYPES }
  validates :status, inclusion: { in: STATUSES }
  validates :file_digest, presence: true
  validates :revision, numericality: { greater_than_or_equal_to: 0 }
  validates :expires_at, presence: true

  scope :staged_for, lambda { |actor:, school:, import_type:|
    where(actor_id: actor.id, school_id: school.id, import_type: import_type, status: "staged")
      .where("expires_at > ?", Time.current)
  }

  def expired?
    expires_at <= Time.current
  end

  def confirmable?
    status == "staged" && !expired? && row_summary.fetch("invalid", 0).zero?
  end

  def all_or_nothing_ready?
    confirmable? && row_summary.fetch("valid", 0).positive?
  end

  def to_student_preview
    People::StudentCsvImporter::Preview.new(
      row_summary.fetch("valid", 0),
      row_summary.fetch("invalid", 0),
      row_summary.fetch("duplicates", 0),
      error_messages,
      sample_rows.map(&:symbolize_keys)
    )
  end

  def to_staff_preview
    People::StaffCsvImporter::Preview.new(
      row_summary.fetch("valid", 0),
      row_summary.fetch("invalid", 0),
      row_summary.fetch("duplicates", 0),
      unsupported_columns,
      error_messages,
      sample_rows.map(&:symbolize_keys)
    )
  end
end