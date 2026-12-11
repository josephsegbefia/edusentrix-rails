# frozen_string_literal: true

module Timetable
  class Conflict < ApplicationRecord
    self.table_name = "timetable_conflicts"

    belongs_to :version, class_name: "Timetable::Version", inverse_of: :conflicts

    validates :code, :severity, :status, :message, presence: true
    validates :severity, inclusion: { in: %w[hard soft] }
    validates :status, inclusion: { in: %w[open resolved ignored] }
  end
end
