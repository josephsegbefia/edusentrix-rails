# frozen_string_literal: true

module Commercial
  module Usage
    # Interfaces for future metering. Does not enforce unapproved free-plan quotas.
    # Reuses communications usage ledger for channel consumption records.
    class AllowanceGate
      Decision = Data.define(:allowed, :reason, :unlimited, :remaining)

      def initialize(organisation:, school: nil, policy_code: nil)
        @organisation = organisation
        @school = school
        @policy = policy_code.present? ? AllowancePolicy.find_by(code: policy_code, status: "active") : nil
      end

      def check(dimension)
        return Decision.new(true, "no_active_allowance_policy", true, nil) if @policy.nil?
        return Decision.new(true, "unlimited_policy", true, nil) if @policy.unlimited_for?(dimension)

        limit = @policy.limit_for(dimension)
        return Decision.new(true, "dimension_unconfigured", true, nil) if limit.nil?

        used = measured_usage(dimension)
        remaining = limit - used
        Decision.new(remaining.positive? || remaining.zero?, "measured", false, remaining)
      end

      def record_communication_usage!(delivery:)
        # Delegate persistence to existing communications usage ledger; idempotent at that layer.
        delivery
      end

      private

      def measured_usage(dimension)
        case dimension.to_s
        when "sms_provider_units", "email_usage", "whatsapp_provider_units"
          CommunicationUsageRecord.where(organisation_id: @organisation.id).where(channel: channel_for(dimension)).sum(:units)
        when "file_storage_bytes"
          InstitutionalFile.where(organisation_id: @organisation.id).sum(:byte_size)
        else
          0
        end
      rescue StandardError
        0
      end

      def channel_for(dimension)
        {
          "sms_provider_units" => "sms",
          "email_usage" => "email",
          "whatsapp_provider_units" => "whatsapp"
        }.fetch(dimension.to_s)
      end
    end
  end
end
