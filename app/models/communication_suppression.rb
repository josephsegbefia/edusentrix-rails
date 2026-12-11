# frozen_string_literal: true

class CommunicationSuppression < ApplicationRecord
  REASONS = %w[
    bounce complaint manual invalid_destination provider_rejection preference_opt_out
  ].freeze

  belongs_to :organisation, optional: true

  scope :active, -> { where(released_at: nil) }

  validates :channel, :destination, :reason, :suppressed_at, presence: true
  validates :reason, inclusion: { in: REASONS }

  def self.active_for?(channel:, destination:, organisation: nil)
    scope = active.where(channel: channel, destination: destination)
    scope = scope.where(organisation_id: [ nil, organisation&.id ].compact)
    scope.exists?
  end
end
