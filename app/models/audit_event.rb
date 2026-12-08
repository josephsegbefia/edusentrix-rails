# frozen_string_literal: true

class AuditEvent < ApplicationRecord
  OUTCOMES = %w[success failure rejected].freeze

  belongs_to :actor, class_name: "User", optional: true
  belongs_to :organisation, optional: true
  belongs_to :school, optional: true
  belongs_to :campus, optional: true

  validates :action, :resource_type, :occurred_at, :outcome, presence: true
  validates :outcome, inclusion: { in: OUTCOMES }

  # Ordinary application users must not mutate audit history.
  def readonly?
    persisted?
  end
end
