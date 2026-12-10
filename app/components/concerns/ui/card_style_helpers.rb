# frozen_string_literal: true

module Ui
  # Finite presentation presets, independent of records, permissions or status.
  module CardStyleHelpers
    TONES = %i[violet blue cyan amber slate].freeze
    PATTERNS = %i[dots rings grid lines].freeze
    DEFAULT_PATTERNS = { violet: :dots, blue: :rings, cyan: :grid, amber: :lines, slate: :grid }.freeze

    private

    def card_style_classes(tone, pattern = nil)
      tone = tone.to_sym
      raise ArgumentError, "Invalid card tone" unless TONES.include?(tone)
      return "es-card-tone--#{tone}" unless pattern

      pattern = pattern.to_sym
      raise ArgumentError, "Invalid card pattern" unless PATTERNS.include?(pattern)

      "es-card-tone--#{tone} es-card-pattern--#{pattern}"
    end
  end
end
