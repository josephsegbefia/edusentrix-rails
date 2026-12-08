# frozen_string_literal: true

module Events
  # Concurrency-safe claim of pending/failed outbox rows (at-least-once delivery).
  class OutboxClaimer
    DEFAULT_BATCH = 50
    MAX_ATTEMPTS = 8

    def initialize(worker_id: "worker-#{Process.pid}-#{SecureRandom.hex(4)}")
      @worker_id = worker_id
    end

    def claim!(limit: DEFAULT_BATCH)
      claimed = []

      OutboxEvent.transaction do
        rows = OutboxEvent.connection.exec_query(
          OutboxEvent.sanitize_sql_array(
            [
              <<~SQL.squish,
                SELECT id FROM outbox_events
                WHERE delivery_status IN ('pending', 'failed')
                  AND available_at <= ?
                ORDER BY available_at ASC, created_at ASC
                LIMIT ?
                FOR UPDATE SKIP LOCKED
              SQL
              Time.current,
              limit
            ]
          )
        )

        ids = rows.map { |row| row["id"] }
        next claimed if ids.empty?

        OutboxEvent.where(id: ids).find_each do |event|
          event.update!(
            delivery_status: "claimed",
            claimed_at: Time.current,
            claimed_by: @worker_id,
            attempt_count: event.attempt_count + 1
          )
          claimed << event
        end
      end

      claimed
    end

    def mark_delivered!(event)
      event.update!(
        delivery_status: "delivered",
        delivered_at: Time.current,
        last_error: nil
      )
    end

    def mark_failed!(event, error)
      attempts = event.attempt_count
      if attempts >= MAX_ATTEMPTS
        event.update!(
          delivery_status: "dead",
          failed_at: Time.current,
          last_error: error.to_s.truncate(2000)
        )
      else
        backoff = [ 2**attempts, 300 ].min.seconds
        event.update!(
          delivery_status: "failed",
          failed_at: Time.current,
          available_at: Time.current + backoff,
          claimed_at: nil,
          claimed_by: nil,
          last_error: error.to_s.truncate(2000)
        )
      end
    end
  end
end
