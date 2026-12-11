# frozen_string_literal: true

module Communications
  # Provider delivery receipts. Unauthenticated / unverified events are rejected.
  class ReceiptProcessor
    class VerificationError < StandardError; end

    def process!(
      provider:,
      event_type:,
      provider_event_id:,
      provider_message_id: nil,
      delivery_id: nil,
      occurred_at: Time.current,
      payload: {},
      verification_status:
    )
      raise VerificationError, "receipt verification required" unless verification_status.to_s == "verified"
      raise VerificationError, "provider required" if provider.blank?

      if provider_event_id.present?
        existing = CommunicationDeliveryReceipt.find_by(provider: provider, provider_event_id: provider_event_id)
        return existing if existing
      end

      delivery = resolve_delivery!(delivery_id: delivery_id, provider: provider, provider_message_id: provider_message_id)
      raise VerificationError, "delivery not found for receipt" unless delivery
      raise VerificationError, "provider ownership mismatch" if delivery.provider.present? && delivery.provider != provider.to_s

      receipt = CommunicationDeliveryReceipt.create!(
        communication_delivery: delivery,
        event_type: event_type,
        provider: provider,
        provider_event_id: provider_event_id,
        provider_message_id: provider_message_id,
        occurred_at: occurred_at,
        payload: sanitize(payload),
        verification_status: "verified"
      )

      apply_state!(delivery, event_type)
      receipt
    end

    private

    def resolve_delivery!(delivery_id:, provider:, provider_message_id:)
      return CommunicationDelivery.find_by(id: delivery_id) if delivery_id.present?
      return if provider_message_id.blank?

      CommunicationDelivery.find_by(provider: provider, provider_message_id: provider_message_id)
    end

    def apply_state!(delivery, event_type)
      target = case event_type.to_s
      when "delivered" then "delivered"
      when "failed", "bounce" then "failed"
      when "undeliverable" then "undeliverable"
      else
        return
      end

      return unless DeliveryLifecycle.allow?(delivery.status, target)

      DeliveryLifecycle.transition!(delivery, to: target)
      if target == "delivered"
        UsageRecorder.record_provider_confirmed!(
          delivery,
          units: 1,
          idempotency_key: "usage:confirmed:#{delivery.id}:#{event_type}"
        )
      end
    end

    def sanitize(payload)
      payload.to_h.deep_stringify_keys.except(*LedgerAttributes::SECRET_KEYS)
    end
  end
end
