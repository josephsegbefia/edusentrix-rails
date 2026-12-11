# frozen_string_literal: true

module Commercial
  # School-size pricing bands. Declared, measured and billable sizes are distinct.
  module SizeBand
    BANDS = [
      { key: "up_to_200", min: 0, max: 200, multiplier: BigDecimal("1.0") },
      { key: "from_201_to_500", min: 201, max: 500, multiplier: BigDecimal("1.6") },
      { key: "from_501_to_1000", min: 501, max: 1000, multiplier: BigDecimal("2.5") },
      { key: "custom_quote", min: 1001, max: nil, multiplier: nil }
    ].freeze

    module_function

    def for_count(count)
      n = Integer(count)
      raise ArgumentError, "size must be non-negative" if n.negative?

      BANDS.find { |band| band[:max].nil? ? n >= band[:min] : n.between?(band[:min], band[:max]) }.fetch(:key)
    end

    def multiplier_for(band_key)
      band = BANDS.find { |entry| entry[:key] == band_key.to_s }
      raise ArgumentError, "unknown size band" unless band
      raise ArgumentError, "custom quotation required" if band[:multiplier].nil?

      band[:multiplier]
    end

    def measured_active_students(school)
      return 0 if school.blank?

      Student.where(school_id: school.id, status: "active").count
    end
  end
end
