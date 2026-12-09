# frozen_string_literal: true

class GuardianRelationship < ApplicationRecord
  TYPES = %w[parent guardian emergency_contact other].freeze
  STATUSES = %w[active archived].freeze

  belongs_to :organisation
  belongs_to :school
  belongs_to :guardian
  belongs_to :student

  validates :relationship_type, inclusion: { in: TYPES }
  validates :status, inclusion: { in: STATUSES }
  validates :guardian_id, uniqueness: { scope: :student_id }

  scope :active, -> { where(status: "active") }
end
