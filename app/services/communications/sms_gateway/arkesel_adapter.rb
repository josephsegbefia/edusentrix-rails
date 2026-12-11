# frozen_string_literal: true

require "net/http"
require "json"
require "uri"

module Communications
  class SmsGateway
    # Arkesel SMS V2 delivery adapter.
    #
    # Rails remains responsible for OTP generation, verification, expiry,
    # rate limiting and session creation. Arkesel only delivers the message body.
    #
    # Activation requires ALL of:
    #   COMMUNICATIONS_SMS_ADAPTER=arkesel
    #   EDUSENTRIX_EXTERNAL_DISPATCH=true
    #   ARKESEL_API_KEY + ARKESEL_SENDER_ID
    #
    # Default posture for ED2-DEP-01A: adapter prepared, external dispatch OFF.
    # OTP values and API keys are never written to metadata or logs.
    class ArkeselAdapter < BaseAdapter
      ENDPOINT = URI("https://sms.arkesel.com/api/v2/sms/send")
      OPEN_TIMEOUT = Integer(ENV.fetch("ARKESEL_OPEN_TIMEOUT_SECONDS", "5"))
      READ_TIMEOUT = Integer(ENV.fetch("ARKESEL_READ_TIMEOUT_SECONDS", "10"))
      MAX_ATTEMPTS = Integer(ENV.fetch("ARKESEL_MAX_ATTEMPTS", "2"))

      def deliver!(destination:, template_key:, body:, metadata: {})
        result = send_to_provider!(destination: destination, template_key: template_key, body: body, metadata: metadata)
        ledger_attrs, safe_metadata, _secret = LedgerAttributes.split(metadata)

        CommunicationDelivery.create!(
          channel: "sms",
          destination: destination,
          template_key: template_key,
          status: result[:status],
          metadata: safe_metadata.merge(result[:metadata]),
          secure_payload: nil,
          provider: "arkesel",
          provider_message_id: result[:provider_message_id],
          **ledger_attrs
        )
      end

      def transmit_for_delivery!(delivery, body:)
        send_to_provider!(
          destination: delivery.destination,
          template_key: delivery.template_key,
          body: body,
          metadata: { "idempotency_key" => delivery.idempotency_key },
          except_delivery_id: delivery.id
        )
      end

      private

      def send_to_provider!(destination:, template_key:, body:, metadata:, except_delivery_id: nil)
        Edusentrix::ExternalDispatch.ensure_enabled!("sms")
        validate_configuration!
        validate_destination!(destination)
        enforce_dispatch_limits!
        enforce_duplicate_guard!(destination, template_key, metadata, except_delivery_id: except_delivery_id)

        response_payload = post_with_retries!(
          destination: destination,
          body: body,
          sandbox: sandbox?
        )
        message_id = extract_message_id(response_payload)

        {
          status: sandbox? ? "sandbox_accepted" : "accepted",
          provider: "arkesel",
          provider_message_id: message_id,
          metadata: {
            "adapter" => "arkesel",
            "provider" => "arkesel",
            "sandbox" => sandbox?,
            "provider_message_id" => message_id,
            "http_status" => response_payload[:http_status]
          }
        }
      rescue Edusentrix::ExternalDispatch::DisabledError
        raise
      rescue AdapterError
        raise
      rescue StandardError => error
        raise AdapterError, "Arkesel SMS delivery failed: #{error.class}"
      end


      def validate_configuration!
        missing = []
        missing << "ARKESEL_API_KEY" if api_key.blank?
        missing << "ARKESEL_SENDER_ID" if sender_id.blank?
        return if missing.empty?

        raise AdapterError, "Missing Arkesel configuration: #{missing.join(', ')}"
      end

      def validate_destination!(destination)
        allowlist = ENV.fetch("ARKESEL_TEST_RECIPIENT_ALLOWLIST", "").split(",").map(&:strip).reject(&:blank?)
        return if allowlist.empty?
        return if allowlist.include?(destination.to_s.strip)

        raise AdapterError, "Destination is not on the Arkesel test-recipient allowlist"
      end

      def enforce_dispatch_limits!
        max_per_hour = Integer(ENV.fetch("ARKESEL_MAX_DISPATCHES_PER_HOUR", "20"))
        scope = CommunicationDelivery.where(channel: "sms")
                                     .where("created_at >= ?", 1.hour.ago)
                                     .where("metadata ->> 'provider' = ?", "arkesel")
        return if scope.count < max_per_hour

        raise AdapterError, "Arkesel hourly dispatch limit reached"
      end

      def enforce_duplicate_guard!(destination, template_key, metadata, except_delivery_id: nil)
        idempotency_key = metadata[:idempotency_key] || metadata["idempotency_key"]
        return if idempotency_key.blank?

        scope = CommunicationDelivery.where(channel: "sms", destination: destination, template_key: template_key)
                                     .where("created_at >= ?", 10.minutes.ago)
                                     .where(idempotency_key: idempotency_key.to_s)
                                     .where(status: %w[accepted sandbox_accepted delivered])
        scope = scope.where.not(id: except_delivery_id) if except_delivery_id.present?
        raise AdapterError, "Duplicate Arkesel dispatch blocked" if scope.exists?
      end

      def post_with_retries!(destination:, body:, sandbox:)
        attempts = 0
        last_error = nil

        while attempts < MAX_ATTEMPTS
          attempts += 1
          begin
            return post_once!(destination: destination, body: body, sandbox: sandbox)
          rescue AdapterError => error
            last_error = error
            raise if attempts >= MAX_ATTEMPTS || !retryable_error?(error)

            sleep(0.25 * attempts)
          end
        end

        raise last_error
      end

      def post_once!(destination:, body:, sandbox:)
        http = Net::HTTP.new(ENDPOINT.host, ENDPOINT.port)
        http.use_ssl = true
        http.open_timeout = OPEN_TIMEOUT
        http.read_timeout = READ_TIMEOUT

        request = Net::HTTP::Post.new(ENDPOINT)
        request["api-key"] = api_key
        request["Content-Type"] = "application/json"
        request["Accept"] = "application/json"
        request.body = {
          sender: sender_id,
          message: body.to_s,
          recipients: [ destination.to_s ],
          sandbox: sandbox
        }.to_json

        response = http.request(request)
        parsed = parse_json(response.body)
        http_status = response.code.to_i

        unless http_status == 200 && parsed["status"].to_s == "success"
          raise AdapterError, "Arkesel rejected SMS (http=#{http_status})"
        end

        { http_status: http_status, body: parsed }
      rescue Net::OpenTimeout, Net::ReadTimeout, Errno::ECONNREFUSED, Errno::EHOSTUNREACH => error
        raise AdapterError, "Arkesel transport error: #{error.class}"
      end

      def retryable_error?(error)
        error.message.include?("transport error") || error.message.include?("http=500")
      end

      def parse_json(raw)
        JSON.parse(raw.to_s)
      rescue JSON::ParserError
        {}
      end

      def extract_message_id(payload)
        data = payload.dig(:body, "data")
        case data
        when Array
          entry = data.find { |row| row.is_a?(Hash) && row["id"].present? }
          entry&.dig("id")
        when Hash
          data["id"]
        end
      end

      def api_key
        ENV["ARKESEL_API_KEY"].to_s.strip
      end

      def sender_id
        ENV["ARKESEL_SENDER_ID"].to_s.strip
      end

      def sandbox?
        ENV.fetch("ARKESEL_SANDBOX", "true") != "false"
      end
    end
  end
end
