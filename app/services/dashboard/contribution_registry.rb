# frozen_string_literal: true

module Dashboard
  # Extensible dashboard contributions from entitled, implemented solutions.
  # Keep intentionally thin — not a generic dashboard builder.
  class ContributionRegistry
    Contribution = Data.define(:key, :kind, :title, :body, :path, :permission, :solution_key)

    REGISTRY = [].freeze

    def self.register(contribution)
      raise ArgumentError, "frozen production registry" unless Rails.env.test? || Rails.env.development?

      @dynamic ||= []
      @dynamic << contribution
    end

    def self.reset_dynamic!
      @dynamic = []
    end

    def self.for_context(user:, membership:, organisation:, school:, gate:)
      entries = REGISTRY + Array(@dynamic)
      entries.select do |contribution|
        next false if contribution.permission.present? && !gate.allow?(contribution.permission)
        next false if contribution.solution_key.present? &&
                      !Entitlements::Gate.enabled?(contribution.solution_key, organisation: organisation, school: school)
        next false if contribution.solution_key.present? &&
                      !Solutions::Catalogue.implemented?(contribution.solution_key)

        true
      end
    end
  end
end
