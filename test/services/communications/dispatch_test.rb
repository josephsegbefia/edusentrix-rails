# frozen_string_literal: true

require "test_helper"

module Communications
  class DispatchTest < ActiveSupport::TestCase
    setup do
      SmsGateway.reset_adapter!
      SmsGateway::TestAdapter.clear!
      ENV["COMMUNICATIONS_SMS_ADAPTER"] = "test"
      SmsGateway.reset_adapter!

      graph = build_org_graph!
      @organisation = graph[:org_a]
      @school = graph[:school_a1]
    end

    teardown do
      SmsGateway.reset_adapter!
      SmsGateway::TestAdapter.clear!
    end

    test "platform essential SMS stamps ledger without Connect entitlement" do
      result = Dispatch.sms!(
        destination: "+233241000200",
        template_key: "otp.sign_in",
        body: "code body",
        category: Categories::PLATFORM_ESSENTIAL,
        organisation: @organisation,
        school: @school,
        correlation_id: "corr-1",
        idempotency_key: "dispatch-test-otp-1",
        metadata: { inspection_code: "112233", challenge_id: SecureRandom.uuid }
      )

      delivery = result.delivery
      assert_equal Categories::PLATFORM_ESSENTIAL, delivery.category
      assert_equal @organisation.id, delivery.organisation_id
      assert_equal @school.id, delivery.school_id
      assert_equal "corr-1", delivery.correlation_id
      assert_equal "dispatch-test-otp-1", delivery.idempotency_key
      assert_nil delivery.metadata["inspection_code"]
      assert_equal "112233", delivery.decrypt_secure_payload
      assert_equal "112233", SmsGateway::TestAdapter.last_code_for("+233241000200")
    end

    test "idempotent SMS returns existing delivery" do
      assert_difference -> { CommunicationDelivery.count }, 1 do
        2.times do
          Dispatch.sms!(
            destination: "+233241000201",
            template_key: "invitation.issued",
            body: "invite",
            category: Categories::PLATFORM_ESSENTIAL,
            organisation: @organisation,
            idempotency_key: "dispatch-test-invite-1",
            metadata: { inspection_token: "tok" }
          )
        end
      end
    end

    test "commercial SMS requires Connect entitlement" do
      assert_raises(Dispatch::EntitlementRequired) do
        Dispatch.sms!(
          destination: "+233241000202",
          template_key: "connect.broadcast",
          body: "promo",
          category: Categories::COMMERCIAL_OPTIONAL,
          organisation: @organisation,
          school: @school
        )
      end
    end

    test "unknown category is rejected" do
      assert_raises(ArgumentError) do
        Dispatch.sms!(
          destination: "+233241000203",
          template_key: "x",
          body: "y",
          category: "not_a_category"
        )
      end
    end
  end
end
