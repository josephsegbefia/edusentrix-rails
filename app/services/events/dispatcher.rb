# frozen_string_literal: true

module Events
  # Delivers claimed outbox events to authorized realtime surfaces.
  # Does not claim exactly-once delivery — consumers must be idempotent.
  class Dispatcher
    def initialize(claimer: OutboxClaimer.new)
      @claimer = claimer
    end

    def dispatch_batch!(limit: 50)
      @claimer.claim!(limit: limit).map do |event|
        dispatch_one!(event)
      end
    end

    def dispatch_one!(event)
      Events::RealtimeBroadcaster.new.broadcast(event)
      @claimer.mark_delivered!(event)
      event
    rescue StandardError => e
      @claimer.mark_failed!(event, e)
      Rails.logger.error(
        "[outbox] delivery failed event_id=#{event.event_id} type=#{event.event_type} error=#{e.class}: #{e.message}"
      )
      event
    end
  end
end
