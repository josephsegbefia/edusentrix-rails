# frozen_string_literal: true

module Workspace
  module Dashboard
    # Extensible contribution points for entitled, implemented solutions.
    # Keep deliberately small — not a generic dashboard builder.
    class ContributionRegistry
      Contribution = Data.define(:key, :title, :body, :path, :permission, :solution_key)

      REGISTERED = [].freeze

      def self.register(contribution)
        raise ArgumentError, "frozen registry in this checkpoint" unless Rails.env.test?

        # Test seam only; production registration arrives with solution modules.
        REGISTERED
      end

      def self.for_context(user:, membership:, organisation:, school:, gate:)
        REGISTERED.filter_map do |entry|
          next unless gate.allow?(entry.permission)
          next if entry.solution_key.present? && !Entitlements::Gate.enabled?(entry.solution_key, organisation: organisation, school: school)
          next if entry.solution_key.present? && !Solutions::Catalogue.implemented?(entry.solution_key)

          entry
        end
      end
    end
  end
end
