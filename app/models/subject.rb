# frozen_string_literal: true

class Subject < ApplicationRecord
  STATUSES = %w[active archived].freeze

  belongs_to :organisation
  belongs_to :school
  has_many :subject_offerings, dependent: :restrict_with_exception
  has_many :teaching_assignments, dependent: :restrict_with_exception

  validates :name, presence: true, uniqueness: { scope: :school_id }
  validates :status, inclusion: { in: STATUSES }

  scope :active, -> { where(status: "active") }
end
