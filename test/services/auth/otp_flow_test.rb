# frozen_string_literal: true

require "test_helper"

module Auth
  class OtpFlowTest < ActiveSupport::TestCase
    setup do
      Communications::SmsGateway.reset_adapter!
      ENV["COMMUNICATIONS_SMS_ADAPTER"] = "test"
      Communications::SmsGateway::TestAdapter.clear!
      Rails.cache.clear
    end

    teardown do
      Communications::SmsGateway.reset_adapter!
      Communications::SmsGateway::TestAdapter.clear!
    end

    test "issues purpose-bound challenge and verifies once" do
      challenge = OtpIssuer.new.issue!(destination: "0241234567", purpose: "registration", country_code: "GH")
      code = Communications::SmsGateway::TestAdapter.last_code_for(challenge.destination_e164)
      assert_match(/\A\d{6}\z/, code)

      first = OtpVerifier.new.verify!(challenge_id: challenge.id, code: code, purpose: "registration")
      assert first.success?

      second = OtpVerifier.new.verify!(challenge_id: challenge.id, code: code, purpose: "registration")
      refute second.success?
      assert_equal :consumed, second.error
    end

    test "rejects purpose mismatch so registration cannot satisfy sign_in" do
      challenge = OtpIssuer.new.issue!(destination: "0241234568", purpose: "registration", country_code: "GH")
      code = Communications::SmsGateway::TestAdapter.last_code_for(challenge.destination_e164)

      result = OtpVerifier.new.verify!(challenge_id: challenge.id, code: code, purpose: "sign_in")
      refute result.success?
      assert_equal :purpose_mismatch, result.error
    end

    test "locks after max invalid attempts" do
      challenge = OtpIssuer.new.issue!(destination: "0241234569", purpose: "sign_in", country_code: "GH")
      5.times do
        result = OtpVerifier.new.verify!(challenge_id: challenge.id, code: "000000", purpose: "sign_in")
        refute result.success?
      end
      challenge.reload
      assert_equal "locked", challenge.status
    end

    test "enforces resend cooldown" do
      OtpIssuer.new.issue!(destination: "0241234570", purpose: "sign_in", country_code: "GH")
      error = assert_raises(OtpIssuer::IssueError) do
        OtpIssuer.new.issue!(destination: "0241234570", purpose: "sign_in", country_code: "GH")
      end
      assert_equal :cooldown, error.code
    end

    test "expires challenges" do
      challenge = OtpIssuer.new.issue!(destination: "0241234571", purpose: "sign_in", country_code: "GH")
      code = Communications::SmsGateway::TestAdapter.last_code_for(challenge.destination_e164)
      challenge.update_columns(expires_at: 1.minute.ago)
      result = OtpVerifier.new.verify!(challenge_id: challenge.id, code: code, purpose: "sign_in")
      refute result.success?
      assert_equal :expired, result.error
    end

    test "sms adapter never leaves plaintext otp in delivery metadata" do
      challenge = OtpIssuer.new.issue!(destination: "0241234572", purpose: "registration", country_code: "GH")
      delivery = CommunicationDelivery.order(:created_at).last
      assert_equal challenge.destination_e164, delivery.destination
      refute delivery.metadata.value?(/\A\d{6}\z/)
      refute_includes delivery.metadata.keys, "inspection_code"
      code = Communications::SecurePayload.decrypt(delivery.secure_payload)
      assert_equal Communications::SmsGateway::TestAdapter.last_code_for(challenge.destination_e164), code
    end
  end
end
