# frozen_string_literal: true

module Communications
  # Auditable usage ledger for future ED2-06 pricing. No prices or quotas here.
  class UsageRecorder
    def self.record_estimated!(delivery)
      new.record_estimated!(delivery)
    end

    def self.record_provider_confirmed!(delivery, units:, cost: nil, currency: nil, idempotency_key:)
      new.record_provider_confirmed!(delivery, units: units, cost: cost, currency: currency, idempotency_key: idempotency_key)
    end

    def record_estimated!(delivery)
      return if delivery.organisation_id.blank?
      return if delivery.recorded_simulation? && !Rails.env.test?

      key = "usage:estimated:#{delivery.id}"
      return if CommunicationUsageRecord.exists?(idempotency_key: key)

      CommunicationUsageRecord.create!(
        organisation_id: delivery.organisation_id,
        school_id: delivery.school_id,
        communication_delivery_id: delivery.id,
        source_solution: delivery.source_solution.presence || "core",
        channel: delivery.channel,
        provider: delivery.provider,
        category: delivery.category,
        measurement_class: delivery.recorded_simulation? ? "estimated" : "measured",
        units: estimate_units(delivery),
        billing_eligible: delivery.category == Categories::COMMERCIAL_OPTIONAL && !delivery.recorded_simulation?,
        correlation_id: delivery.correlation_id,
        idempotency_key: key,
        recorded_at: Time.current
      )
    rescue ActiveRecord::RecordNotUnique
      nil
    end

    def record_provider_confirmed!(delivery, units:, cost: nil, currency: nil, idempotency_key:)
      return if delivery.organisation_id.blank?

      CommunicationUsageRecord.create!(
        organisation_id: delivery.organisation_id,
        school_id: delivery.school_id,
        communication_delivery_id: delivery.id,
        source_solution: delivery.source_solution.presence || "core",
        channel: delivery.channel,
        provider: delivery.provider,
        category: delivery.category,
        measurement_class: cost.present? ? "provider_confirmed_cost" : "provider_confirmed_usage",
        units: units,
        provider_cost: cost,
        currency: currency,
        billing_eligible: delivery.category == Categories::COMMERCIAL_OPTIONAL,
        correlation_id: delivery.correlation_id,
        idempotency_key: idempotency_key,
        recorded_at: Time.current
      )
    rescue ActiveRecord::RecordNotUnique
      nil
    end

    private

    def estimate_units(delivery)
      return 1 unless delivery.channel == "sms"

      body = delivery.decrypt_body.to_s
      # GSM-7 ~160 chars / UCS-2 ~70. Conservative estimate without claiming billable certainty.
      multipart = body.bytesize > 140 || body.chars.any? { |c| c.ord > 127 }
      segment = multipart ? 70.0 : 160.0
      [ (body.length / segment).ceil, 1 ].max
    end
  end
end
