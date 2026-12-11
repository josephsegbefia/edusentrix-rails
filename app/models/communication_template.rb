# frozen_string_literal: true

class CommunicationTemplate < ApplicationRecord
  PROTECTIONS = %w[platform authentication institutional school_custom commercial].freeze

  scope :active, -> { where(active: true) }

  validates :key, :channel, :category, :protection, :body_template, presence: true
  validates :protection, inclusion: { in: PROTECTIONS }
  validates :category, inclusion: { in: Communications::Categories::ALL }
  validates :channel, inclusion: { in: %w[sms email in_app] }

  def applies_to?(organisation:, school:)
    return true if organisation_id.blank? && school_id.blank?
    return false if organisation_id.present? && organisation&.id != organisation_id
    return false if school_id.present? && school&.id != school_id

    true
  end

  def school_editable?
    protection.in?(%w[school_custom])
  end
end
