# frozen_string_literal: true

module Timetable
  # Draft versions never become published automatically. Hard conflicts block publish.
  class Publisher
    Error = Class.new(StandardError)
    Unavailable = Class.new(Error)

    def initialize(actor:)
      @actor = actor
    end

    def publish!(version:)
      raise Unavailable, "only draft/validated versions publish" unless version.status.in?(%w[draft validated])

      detection = ConflictDetector.new(version: version).persist!
      raise Unavailable, "hard conflicts block publish (#{detection.hard_count})" if detection.hard_count.positive?

      ApplicationRecord.transaction do
        version.calendar.versions.where(status: "published").find_each do |prior|
          prior.update!(status: "superseded")
        end
        version.update!(
          status: "published",
          published_at: Time.current,
          published_by_id: @actor&.id
        )
      end
      version
    end
  end
end
