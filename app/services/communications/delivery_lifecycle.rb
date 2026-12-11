# frozen_string_literal: true

module Communications
  # Valid transactional transitions for CommunicationDelivery.
  # Provider acceptance is never treated as confirmed delivery.
  module DeliveryLifecycle
    TERMINAL = %w[simulated suppressed cancelled delivered failed undeliverable].freeze

    TRANSITIONS = {
      "pending" => %w[queued scheduled suppressed cancelled processing simulated],
      "scheduled" => %w[queued cancelled suppressed],
      "queued" => %w[processing cancelled suppressed],
      "processing" => %w[simulated sandbox_accepted accepted failed undeliverable unknown suppressed cancelled],
      "sandbox_accepted" => %w[delivered failed undeliverable unknown],
      "accepted" => %w[delivered failed undeliverable unknown],
      "unknown" => %w[delivered failed undeliverable accepted sandbox_accepted],
      "simulated" => [],
      "suppressed" => [],
      "cancelled" => [],
      "delivered" => [],
      "failed" => %w[queued processing], # bounded retry
      "undeliverable" => []
    }.freeze

    module_function

    def allow?(from, to)
      TRANSITIONS.fetch(from.to_s, []).include?(to.to_s)
    end

    def transition!(delivery, to:, attrs: {})
      to = to.to_s
      from = delivery.status.to_s
      raise ArgumentError, "invalid delivery transition #{from} -> #{to}" unless allow?(from, to)

      updates = attrs.merge(status: to)
      updates[:terminal_at] = Time.current if TERMINAL.include?(to)
      delivery.update!(updates)
      delivery
    end

    def terminal?(status)
      TERMINAL.include?(status.to_s)
    end

    def external_success?(status)
      %w[accepted sandbox_accepted delivered].include?(status.to_s)
    end

    def recorded_only?(status)
      status.to_s == "simulated"
    end
  end
end
