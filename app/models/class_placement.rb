# frozen_string_literal: true

class ClassPlacement < ApplicationRecord
  STATUSES = %w[current historical archived].freeze

  belongs_to :organisation
  belongs_to :school
  belongs_to :enrolment
  belongs_to :class_section

  validates :status, inclusion: { in: STATUSES }
  validates :placed_on, presence: true

  scope :current, -> { where(status: "current") }
  scope :historical, -> { where(status: "historical") }
end
