# frozen_string_literal: true

module Communications
  # Shared channel taxonomy for Core and all commercial solutions.
  # Essential platform messages must never require a Connect subscription (MOD-05).
  module Categories
    PLATFORM_ESSENTIAL = "platform_essential"
    TRANSACTIONAL_INSTITUTIONAL = "transactional_institutional"
    COMMERCIAL_OPTIONAL = "commercial_optional"

    ALL = [
      PLATFORM_ESSENTIAL,
      TRANSACTIONAL_INSTITUTIONAL,
      COMMERCIAL_OPTIONAL
    ].freeze

    module_function

    def assert!(category)
      value = category.to_s
      raise ArgumentError, "unknown communications category=#{category.inspect}" unless ALL.include?(value)

      value
    end

    def platform_essential?(category)
      category.to_s == PLATFORM_ESSENTIAL
    end

    def requires_connect_entitlement?(category)
      category.to_s == COMMERCIAL_OPTIONAL
    end
  end
end
