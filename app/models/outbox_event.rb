# frozen_string_literal: true

class OutboxEvent < ApplicationRecord
  STATUSES = %w[pending claimed delivered failed dead].freeze

  belongs_to :organisation, optional: true
  belongs_to :school, optional: true
  belongs_to :campus, optional: true
  belongs_to :actor, class_name: "User", optional: true

  validates :event_id, :event_type, :occurred_at, :delivery_status, presence: true
  validates :delivery_status, inclusion: { in: STATUSES }
  validates :event_id, uniqueness: true

  scope :claimable, -> {
    where(delivery_status: %w[pending failed])
      .where("available_at <= ?", Time.current)
      .order(:available_at, :created_at)
  }

  def pending?
    delivery_status == "pending"
  end

  def delivered?
    delivery_status == "delivered"
  end
end
