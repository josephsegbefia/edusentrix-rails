# frozen_string_literal: true

require "test_helper"

module Communications
  class SmsGatewayTest < ActiveSupport::TestCase
    setup do
      SmsGateway.reset_adapter!
      @previous = {
        "COMMUNICATIONS_SMS_ADAPTER" => ENV["COMMUNICATIONS_SMS_ADAPTER"],
        "EDUSENTRIX_EXTERNAL_DISPATCH" => ENV["EDUSENTRIX_EXTERNAL_DISPATCH"],
        "ARKESEL_API_KEY" => ENV["ARKESEL_API_KEY"],
        "ARKESEL_SENDER_ID" => ENV["ARKESEL_SENDER_ID"]
      }
    end

    teardown do
      @previous.each do |key, value|
        if value.nil?
          ENV.delete(key)
        else
          ENV[key] = value
        end
      end
      SmsGateway.reset_adapter!
      SmsGateway::TestAdapter.clear!
    end

    test "provider adapter refuses external dispatch when disabled" do
      ENV["COMMUNICATIONS_SMS_ADAPTER"] = "provider"
      SmsGateway.reset_adapter!
      assert_raises(Edusentrix::ExternalDispatch::DisabledError) do
        SmsGateway.deliver!(destination: "+233241000000", template_key: "otp.sign_in", body: "x", metadata: {})
      end
    end

    test "arkesel adapter refuses when external dispatch disabled" do
      ENV["COMMUNICATIONS_SMS_ADAPTER"] = "arkesel"
      ENV.delete("EDUSENTRIX_EXTERNAL_DISPATCH")
      ENV["ARKESEL_API_KEY"] = "test-key"
      ENV["ARKESEL_SENDER_ID"] = "EduSentrix"
      SmsGateway.reset_adapter!

      assert_raises(Edusentrix::ExternalDispatch::DisabledError) do
        SmsGateway.deliver!(destination: "+233241000000", template_key: "otp.sign_in", body: "code", metadata: { inspection_code: "123456" })
      end
    end

    test "recorded adapter stores simulated delivery without external dispatch" do
      ENV["COMMUNICATIONS_SMS_ADAPTER"] = "recorded"
      ENV.delete("EDUSENTRIX_EXTERNAL_DISPATCH")
      SmsGateway.reset_adapter!

      assert_difference -> { CommunicationDelivery.count }, 1 do
        SmsGateway.deliver!(
          destination: "+233241000111",
          template_key: "otp.sign_in",
          body: "hidden",
          metadata: { inspection_code: "654321", purpose: "sign_in" }
        )
      end

      delivery = CommunicationDelivery.order(:created_at).last
      assert_equal "simulated", delivery.status
      assert_equal "recorded", delivery.metadata["adapter"]
      assert_equal false, delivery.metadata["external_dispatch"]
      assert_nil delivery.metadata["inspection_code"]
      assert_equal "654321", delivery.decrypt_secure_payload
      assert_equal Communications::Categories::PLATFORM_ESSENTIAL, delivery.category
    end

    test "recorded adapter persists ledger attributes from metadata" do
      ENV["COMMUNICATIONS_SMS_ADAPTER"] = "recorded"
      ENV.delete("EDUSENTRIX_EXTERNAL_DISPATCH")
      SmsGateway.reset_adapter!
      org_id = SecureRandom.uuid
      school_id = SecureRandom.uuid

      delivery = SmsGateway.deliver!(
        destination: "+233241000112",
        template_key: "invitation.issued",
        body: "hidden",
        metadata: {
          inspection_token: "secret-token",
          category: Communications::Categories::PLATFORM_ESSENTIAL,
          organisation_id: org_id,
          school_id: school_id,
          correlation_id: "c-9",
          idempotency_key: "sms-ledger-1"
        }
      )

      assert_equal org_id, delivery.organisation_id
      assert_equal school_id, delivery.school_id
      assert_equal "c-9", delivery.correlation_id
      assert_equal "sms-ledger-1", delivery.idempotency_key
      assert_nil delivery.metadata["inspection_token"]
      assert_nil delivery.metadata["organisation_id"]
    end
  end
end
