# frozen_string_literal: true

module Events
  # At-least-once delivery companion: consumers record receipts by event_id.
  class IdempotentConsumer
    def initialize(consumer_key:)
      @consumer_key = consumer_key
    end

    def process(event_id:)
      raise ArgumentError, "event_id required" if event_id.blank?

      receipt = EventProcessingReceipt.create!(
        event_id: event_id,
        consumer_key: @consumer_key,
        processed_at: Time.current
      )
      yield
      receipt
    rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
      # Duplicate delivery — already processed.
      :duplicate
    end
  end
end
