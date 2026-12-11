# frozen_string_literal: true

module Timetable
  class GenerationRequest < ApplicationRecord
    self.table_name = "timetable_generation_requests"

    STATUSES = %w[queued preparing processing finalizing completed failed cancelled].freeze

    belongs_to :calendar, class_name: "Timetable::Calendar"
    belongs_to :organisation
    belongs_to :school
    belongs_to :actor, class_name: "User", optional: true

    validates :status, inclusion: { in: STATUSES }
  end
end
