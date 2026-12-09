# frozen_string_literal: true

require "test_helper"

class AuthRegistrationFlowTest < ActionDispatch::IntegrationTest
  setup do
    create_country!(code: "GH")
    Communications::SmsGateway.reset_adapter!
    ENV["COMMUNICATIONS_SMS_ADAPTER"] = "test"
    Communications::SmsGateway::TestAdapter.clear!
    Rails.cache.clear
  end

  teardown do
    Communications::SmsGateway::TestAdapter.clear!
  end

  test "school owner can register verify onboard and open workspace" do
    get register_path
    assert_response :success

    post register_path, params: {
      display_name: "Ama Owner",
      email: "ama@example.com",
      phone: "+233241234567",
      country_code: "GH"
    }
    assert_redirected_to otp_verification_path

    challenge = OtpChallenge.order(:created_at).last
    code = Communications::SmsGateway::TestAdapter.last_code_for(challenge.destination_e164)

    post otp_verification_path, params: { code: code }
    assert_redirected_to onboarding_path
    follow_redirect!
    assert_response :success

    patch onboarding_path, params: { step: "school_details", intent: "continue", onboarding: { school_name: "Sunrise Test School" } }
    patch onboarding_path, params: { step: "country_configuration", intent: "continue", onboarding: { country_code: "GH", timezone: "Africa/Accra" } }
    patch onboarding_path, params: { step: "institutional_structure", intent: "continue", onboarding: { structure: "independent" } }
    patch onboarding_path, params: { step: "main_campus", intent: "continue", onboarding: { campus_name: "Main campus" } }
    patch onboarding_path, params: { step: "solution_interests", intent: "continue", onboarding: { interests: [ "finance" ] } }
    patch onboarding_path, params: { step: "review", intent: "continue", onboarding: { confirmed: "1" } }

    assert_redirected_to onboarding_path(step: "welcome")
    follow_redirect!
    assert_match(/Welcome to EduSentrix/, response.body)

    get workspace_path
    assert_response :success
    assert_match(/Sunrise Test School/, response.body)
    assert_match(/School owner/i, response.body)
    assert_equal 0, SolutionEntitlement.count

    delete sign_out_path
    assert_redirected_to root_path

    get workspace_path
    assert_redirected_to sign_in_path
  end

  test "sign in rejects inactive identity" do
    user = create_user!(name: "Inactive", phone: "+233249999001", phone_verified_at: Time.current, status: "suspended")
    post sign_in_path, params: { phone: user.primary_phone_e164, country_code: "GH" }
    assert_response :success
    assert_match(/If that number can receive codes/, response.body)
    assert_nil OtpChallenge.find_by(destination_e164: user.primary_phone_e164, purpose: "sign_in")
  end

  test "invalid otp does not create session" do
    post register_path, params: {
      display_name: "Temp",
      phone: "+233241234500",
      country_code: "GH"
    }
    post otp_verification_path, params: { code: "000000" }
    assert_response :unprocessable_entity
    get workspace_path
    assert_redirected_to sign_in_path
  end
end
