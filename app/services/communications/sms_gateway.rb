# frozen_string_literal: true

module Communications
  class SmsGateway
    class AdapterError < StandardError; end

    def self.deliver!(destination:, template_key:, body:, metadata: {})
      adapter.deliver!(destination: destination, template_key: template_key, body: body, metadata: metadata)
    end

    def self.transmit_for_delivery!(delivery, body:)
      adapter.transmit_for_delivery!(delivery, body: body)
    end

    def self.adapter_name
      ENV.fetch("COMMUNICATIONS_SMS_ADAPTER", default_adapter_name)
    end

    def self.adapter
      @adapter = nil if defined?(@adapter_name_cache) && @adapter_name_cache != adapter_name
      @adapter_name_cache = adapter_name
      @adapter ||= build_adapter(adapter_name)
    end

    def self.reset_adapter!
      @adapter = nil
      @adapter_name_cache = nil
    end

    def self.default_adapter_name
      return "test" if Rails.env.test?
      return "recorded" if Edusentrix::Runtime.production_like? && !Edusentrix::Runtime.external_dispatch_enabled?

      "development"
    end

    def self.build_adapter(name)
      case name.to_s
      when "test" then TestAdapter.new
      when "development" then DevelopmentAdapter.new
      when "recorded", "simulated" then RecordedAdapter.new
      when "arkesel" then ArkeselAdapter.new
      when "provider" then ProviderAdapter.new
      else
        raise AdapterError, "Unknown COMMUNICATIONS_SMS_ADAPTER=#{name.inspect}"
      end
    end

    class BaseAdapter
      def deliver!(destination:, template_key:, body:, metadata: {})
        raise NotImplementedError
      end

      def transmit_for_delivery!(delivery, body:)
        raise NotImplementedError
      end

      private

      def persist_delivery!(destination:, template_key:, status:, metadata:, adapter_meta: {}, secure_secret: nil)
        ledger_attrs, safe_meta, extracted_secret = LedgerAttributes.split(metadata)
        secret = secure_secret.nil? ? extracted_secret : secure_secret

        CommunicationDelivery.create!(
          channel: "sms",
          destination: destination,
          template_key: template_key,
          status: status,
          metadata: safe_meta.merge(adapter_meta.stringify_keys),
          secure_payload: SecurePayload.encrypt(secret),
          provider: adapter_meta["adapter"] || adapter_meta[:adapter],
          **ledger_attrs
        )
      end
    end

    class TestAdapter < BaseAdapter
      class << self
        def last_code_for(destination)
          memory[normalize_destination(destination)]
        end

        def remember_code!(destination, code)
          memory[normalize_destination(destination)] = code.to_s
        end

        def clear!
          @memory = {}
        end

        def memory
          @memory ||= {}
        end

        def normalize_destination(destination)
          destination.to_s.strip
        end
      end

      def deliver!(destination:, template_key:, body:, metadata: {})
        meta = metadata.deep_dup
        inspection_secret = meta.delete(:inspection_code) || meta.delete("inspection_code") ||
          meta.delete(:inspection_token) || meta.delete("inspection_token")
        self.class.remember_code!(destination, inspection_secret) if inspection_secret.present?

        persist_delivery!(
          destination: destination,
          template_key: template_key,
          status: "simulated",
          metadata: meta,
          adapter_meta: { "adapter" => "test", "note" => "recorded_not_external_success" },
          secure_secret: inspection_secret
        )
      end

      def transmit_for_delivery!(delivery, body:)
        secret = delivery.decrypt_secure_payload
        self.class.remember_code!(delivery.destination, secret) if secret.present?
        {
          status: "simulated",
          provider: "test",
          provider_message_id: nil,
          metadata: { "adapter" => "test", "note" => "recorded_not_external_success" }
        }
      end
    end

    class RecordedAdapter < BaseAdapter
      def deliver!(destination:, template_key:, body:, metadata: {})
        raise AdapterError, "Recorded SMS adapter refuses live external dispatch" if Edusentrix::Runtime.external_dispatch_enabled?

        persist_delivery!(
          destination: destination,
          template_key: template_key,
          status: "simulated",
          metadata: metadata,
          adapter_meta: {
            "adapter" => "recorded",
            "external_dispatch" => false,
            "note" => "recorded_not_external_success"
          }
        )
      end

      def transmit_for_delivery!(delivery, body:)
        raise AdapterError, "Recorded SMS adapter refuses live external dispatch" if Edusentrix::Runtime.external_dispatch_enabled?

        {
          status: "simulated",
          provider: "recorded",
          provider_message_id: nil,
          metadata: {
            "adapter" => "recorded",
            "external_dispatch" => false,
            "note" => "recorded_not_external_success"
          }
        }
      end
    end

    class ProviderAdapter < BaseAdapter
      def deliver!(destination:, template_key:, body:, metadata: {})
        Edusentrix::ExternalDispatch.ensure_enabled!("sms")
        raise AdapterError, "No SMS provider adapter configured — set COMMUNICATIONS_SMS_ADAPTER=arkesel after owner approval"
      end

      def transmit_for_delivery!(delivery, body:)
        deliver!(destination: delivery.destination, template_key: delivery.template_key, body: body, metadata: {})
      end
    end

    class DevelopmentAdapter < TestAdapter
      def deliver!(destination:, template_key:, body:, metadata: {})
        raise SecurityError, "Development SMS adapter requires Dev Lab" unless DevLab.enabled?
        raise SecurityError, "Development SMS adapter is restricted to local use" unless local_context?

        super
      end

      def transmit_for_delivery!(delivery, body:)
        raise SecurityError, "Development SMS adapter requires Dev Lab" unless DevLab.enabled?
        raise SecurityError, "Development SMS adapter is restricted to local use" unless local_context?

        super
      end

      private

      def local_context?
        Rails.env.test? || Rails.env.development?
      end
    end
  end
end
