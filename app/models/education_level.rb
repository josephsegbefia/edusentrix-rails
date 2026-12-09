# frozen_string_literal: true

class EducationLevel < ApplicationRecord
  BANDS = %w[early_childhood primary junior_secondary senior_secondary other].freeze
  STATUSES = %w[active archived].freeze

  belongs_to :organisation
  belongs_to :school
  has_many :class_sections, dependent: :restrict_with_exception
  has_many :subject_offerings, dependent: :nullify

  validates :key, :name, presence: true
  validates :key, uniqueness: { scope: :school_id }
  validates :band, inclusion: { in: BANDS }
  validates :status, inclusion: { in: STATUSES }
  validates :country_code, presence: true, format: { with: /\A[A-Z]{2}\z/ }

  scope :active, -> { where(status: "active") }
  scope :ordered, -> { order(:position, :name) }
end
