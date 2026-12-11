# frozen_string_literal: true

module Communications
  class Cancellation
    class Error < StandardError; end

    def cancel!(delivery:, actor: nil)
      delivery.with_lock do
        unless delivery.status.in?(%w[pending scheduled queued])
          raise Error, "delivery can only be cancelled before dispatch"
        end

        DeliveryLifecycle.transition!(
          delivery,
          to: "cancelled",
          attrs: { cancelled_at: Time.current, actor_id: actor&.id || delivery.actor_id }
        )
      end
      delivery
    end
  end
end
