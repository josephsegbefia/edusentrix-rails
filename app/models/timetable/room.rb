# frozen_string_literal: true

module Timetable
  class Room < ApplicationRecord
    self.table_name = "timetable_rooms"

    belongs_to :organisation
    belongs_to :school
    belongs_to :campus, optional: true

    validates :code, :name, :status, presence: true
    validates :code, uniqueness: { scope: :school_id }
  end
end
