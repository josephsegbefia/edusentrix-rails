# frozen_string_literal: true

module Timetable
  class Room < ApplicationRecord
    self.table_name = "timetable_rooms"

    belongs_to :organisation
    belongs_to :school
    belongs_to :campus, optional: true

    FACILITY_TYPES = %w[
      classroom laboratory computer_lab library sports multipurpose other
    ].freeze

    validates :code, :name, :status, presence: true
    validates :code, uniqueness: { scope: :school_id }
    validates :capacity, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true

    def facility_type
      metadata["facility_type"].presence || "classroom"
    end

    def facility_type=(value)
      self.metadata = metadata.merge("facility_type" => value.to_s.presence || "classroom")
    end
  end
end

