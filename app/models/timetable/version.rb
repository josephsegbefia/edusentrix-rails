# frozen_string_literal: true

module Timetable
  class Version < ApplicationRecord
    self.table_name = "timetable_versions"

    STATUSES = %w[draft validated published archived superseded].freeze

    belongs_to :calendar, class_name: "Timetable::Calendar", inverse_of: :versions
    belongs_to :organisation
    belongs_to :school
    has_many :allocations, class_name: "Timetable::Allocation", dependent: :destroy, inverse_of: :version
    has_many :conflicts, class_name: "Timetable::Conflict", dependent: :destroy, inverse_of: :version

    validates :version_number, numericality: { only_integer: true, greater_than: 0 }
    validates :status, inclusion: { in: STATUSES }
    validates :source, inclusion: { in: %w[manual generated imported configuration_snapshot] }

    def published?
      status == "published"
    end

    def draft?
      status == "draft"
    end
  end
end
