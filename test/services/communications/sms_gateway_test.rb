# frozen_string_literal: true

require "test_helper"

module Communications
  class SmsGatewayTest < ActiveSupport::TestCase
    setup do
      SmsGateway.reset_adapter!
      @previous = ENV["COMMUNICATIONS_SMS_ADAPTER"]
    end

    teardown do
      ENV["COMMUNICATIONS_SMS_ADAPTER"] = @previous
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
  end
end
