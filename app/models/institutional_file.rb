# frozen_string_literal: true

class InstitutionalFile < ApplicationRecord
  MAX_BYTES = 10.megabytes
  ALLOWED_CONTENT_TYPES = %w[
    image/png
    image/jpeg
    image/webp
    application/pdf
    text/plain
  ].freeze

  belongs_to :organisation
  belongs_to :school, optional: true
  belongs_to :uploaded_by, class_name: "User", optional: true
  has_one_attached :document


  validates :purpose, :original_filename, :content_type, :status, presence: true
  validates :content_type, inclusion: { in: ALLOWED_CONTENT_TYPES }
  validates :byte_size, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: MAX_BYTES }
  validate :school_belongs_to_organisation

  scope :available, -> { where(status: "available") }

  private

  def school_belongs_to_organisation
    return if school.blank?
    return if school.organisation_id == organisation_id

    errors.add(:school_id, "must belong to organisation")
  end
end
