# frozen_string_literal: true

require "test_helper"

module Communications
  class EngineTest < ActiveSupport::TestCase
    include ActiveJob::TestHelper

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
      clear_enqueued_jobs
    end

    test "operation contract prevents commercial category spoofing via legacy sms helper" do
      assert_raises(ArgumentError) do
        Dispatch.sms!(
          destination: "+233241000301",
          template_key: "otp.sign_in",
          body: "x",
          category: Categories::COMMERCIAL_OPTIONAL,
          organisation: @organisation
        )
      end
    end

    test "commercial operation requires connect entitlement" do
      assert_raises(Dispatch::EntitlementRequired) do
        Dispatch.submit!(
          operation: "connect.commercial.send",
          destination: "+233241000302",
          variables: { "school_name" => @school.display_name, "message" => "Hello", "recipient_name" => "A" },
          organisation: @organisation,
          school: @school
        )
      end
    end

    test "otp sync path records simulated delivery and remembers inspection code" do
      result = Dispatch.sms!(
        destination: "+233241000303",
        template_key: "otp.sign_in",
        body: "Your EduSentrix verification code is 445566. It expires in 10 minutes.",
        category: Categories::PLATFORM_ESSENTIAL,
        idempotency_key: "engine-otp-1",
        metadata: { inspection_code: "445566" }
      )

      assert_equal false, result.async
      assert_equal "simulated", result.delivery.status
      assert_equal "auth.otp.issue", result.delivery.operation_key
      assert_equal "445566", SmsGateway::TestAdapter.last_code_for("+233241000303")
      assert_nil result.delivery.metadata["inspection_code"]
    end

    test "institutional notice is queued asynchronously" do
      assert_enqueued_with(job: DeliverJob) do
        result = Dispatch.submit!(
          operation: "core.institutional.notice",
          destination: "+233241000304",
          variables: {
            "school_name" => @school.display_name,
            "message" => "Assembly at 9am",
            "recipient_name" => "Parent",
            "event_date" => "2026-12-11"
          },
          organisation: @organisation,
          school: @school,
          idempotency_key: "engine-notice-1"
        )
        assert_equal true, result.async
        assert_equal "queued", result.delivery.status
      end
    end

    test "preference opt-out suppresses non-essential messages" do
      CommunicationPreference.create!(
        organisation: @organisation,
        school: @school,
        channel: "sms",
        category: Categories::TRANSACTIONAL_INSTITUTIONAL,
        opted_in: false,
        change_source: "test",
        changed_at: Time.current
      )

      result = Dispatch.submit!(
        operation: "core.institutional.notice",
        destination: "+233241000305",
        variables: {
          "school_name" => @school.display_name,
          "message" => "Hello",
          "recipient_name" => "Parent",
          "event_date" => ""
        },
        organisation: @organisation,
        school: @school,
        idempotency_key: "engine-suppress-1"
      )

      assert_equal "suppressed", result.delivery.status
      assert_equal FailureClassifier::POLICY_REJECTION, result.delivery.failure_class
    end

    test "template renderer rejects unapproved action urls" do
      assert_raises(ArgumentError) do
        TemplateRegistry.new.render(
          template_key: "finance.notice",
          channel: "sms",
          variables: {
            "school_name" => "Test",
            "action_url" => "https://evil.example.net/phish",
            "recipient_name" => "A"
          }
        )
      end
    end

    test "expired otp is not transmitted on delayed job retry" do
      challenge = OtpChallenge.create!(
        purpose: "sign_in",
        destination_e164: "+233241000306",
        country_code: "GH",
        code_digest: Auth::OtpDigest.digest(code: "111222", challenge_id: SecureRandom.uuid),
        expires_at: 1.minute.ago,
        last_sent_at: 2.minutes.ago,
        status: "pending"
      )
      # Fix digest with actual id
      challenge.update!(code_digest: Auth::OtpDigest.digest(code: "111222", challenge_id: challenge.id))

      delivery = CommunicationDelivery.create!(
        channel: "sms",
        destination: "+233241000306",
        template_key: "otp.sign_in",
        status: "queued",
        category: Categories::PLATFORM_ESSENTIAL,
        operation_key: "auth.otp.issue",
        source_solution: "platform",
        source_type: "OtpChallenge",
        source_id: challenge.id,
        available_at: Time.current
      )
      delivery.encrypt_body!("code")
      delivery.save!

      Executor.new.perform!(delivery)
      assert_equal "suppressed", delivery.reload.status
      assert_equal FailureClassifier::EXPIRED, delivery.failure_class
    end

    test "verified receipt can mark delivered without accepting unverified events" do
      delivery = CommunicationDelivery.create!(
        channel: "sms",
        destination: "+233241000307",
        template_key: "institutional.notice",
        status: "accepted",
        category: Categories::TRANSACTIONAL_INSTITUTIONAL,
        operation_key: "core.institutional.notice",
        source_solution: "core",
        organisation: @organisation,
        school: @school,
        provider: "arkesel",
        provider_message_id: "msg-1"
      )

      assert_raises(ReceiptProcessor::VerificationError) do
        ReceiptProcessor.new.process!(
          provider: "arkesel",
          event_type: "delivered",
          provider_event_id: "evt-1",
          provider_message_id: "msg-1",
          verification_status: "unverified"
        )
      end

      ReceiptProcessor.new.process!(
        provider: "arkesel",
        event_type: "delivered",
        provider_event_id: "evt-1",
        provider_message_id: "msg-1",
        verification_status: "verified"
      )
      assert_equal "delivered", delivery.reload.status
    end

    test "executor processes queued institutional delivery" do
      result = nil
      perform_enqueued_jobs only: DeliverJob do
        result = Dispatch.submit!(
          operation: "core.institutional.notice",
          destination: "+233241000308",
          variables: {
            "school_name" => @school.display_name,
            "message" => "Hello",
            "recipient_name" => "Parent",
            "event_date" => ""
          },
          organisation: @organisation,
          school: @school,
          idempotency_key: "engine-async-1"
        )
      end
      assert_equal "simulated", result.delivery.reload.status
      assert_equal "recorded_not_external_success", result.delivery.metadata["note"]
    end
  end
end
