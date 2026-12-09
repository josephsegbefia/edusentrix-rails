# frozen_string_literal: true

require "test_helper"

class DevLabOtpInspectionTest < ActionDispatch::IntegrationTest
  setup do
    @previous = ENV["DEV_LAB_ENABLED"]
    ENV["DEV_LAB_ENABLED"] = "true"
    Communications::SmsGateway.reset_adapter!
    ENV["COMMUNICATIONS_SMS_ADAPTER"] = "test"
    Communications::SmsGateway::TestAdapter.clear!
    Rails.cache.clear
    create_country!(code: "GH")
  end

  teardown do
    ENV["DEV_LAB_ENABLED"] = @previous
    Communications::SmsGateway::TestAdapter.clear!
  end

  test "deliveries page exposes reveal and copy controls for simulated otp codes" do
    user = User.create!(
      display_name: "OTP Inspect",
      status: "active",
      primary_phone_e164: "+233241777001",
      phone_verified_at: Time.current
    )

    challenge = Auth::OtpIssuer.new.issue!(
      destination: user.primary_phone_e164,
      purpose: "sign_in",
      country_code: "GH"
    )
    code = Communications::SmsGateway::TestAdapter.last_code_for(user.primary_phone_e164)
    assert_match(/\A\d{6}\z/, code)

    delivery = CommunicationDelivery.order(:created_at).last
    refute_includes delivery.metadata.keys, "inspection_code"
    assert_equal code, delivery.decrypt_secure_payload

    get "/dev-lab/deliveries"
    assert_response :success
    assert_match(/Simulated OTP/i, response.body)
    assert_match(/Reveal code/i, response.body)
    assert_match(/Copy code/i, response.body)
    assert_includes response.body, code
    assert_match(/Sign in|otp sign in/i, response.body)
    assert_includes response.body, user.primary_phone_e164
    assert_match(/Active|Pending/i, response.body)

    # Codes must not appear in plaintext metadata or application log noise expectations.
    refute delivery.metadata.value?(code)
  end

  test "deliveries page supports registration and invitation otp inspection" do
    Auth::OtpIssuer.new.issue!(destination: "+233241777002", purpose: "registration", country_code: "GH")
    reg_code = Communications::SmsGateway::TestAdapter.last_code_for("+233241777002")

    owner = User.create!(
      display_name: "Invite Owner",
      status: "active",
      primary_phone_e164: "+233241777003",
      phone_verified_at: Time.current
    )
    graph = build_org_graph!
    membership = create_membership!(
      user: owner,
      organisation: graph[:org_a],
      scope_type: "school",
      school: graph[:school_a1],
      roles: [ "school_owner" ]
    )
    Current.establish!(actor: owner, membership: membership, organisation: graph[:org_a], school: graph[:school_a1])
    issue = Invitations::Issuer.new(actor: owner, membership: membership).issue!(
      destination: "+233241777004",
      role_key: "teacher",
      scope_type: "school",
      organisation: graph[:org_a],
      school: graph[:school_a1]
    )
    Current.reset
    start = Invitations::Acceptor.new.start!(raw_token: issue.raw_token)
    assert start.ok
    invite_code = Communications::SmsGateway::TestAdapter.last_code_for("+233241777004")

    get "/dev-lab/deliveries"
    assert_response :success
    assert_includes response.body, reg_code
    assert_includes response.body, invite_code
    assert_match(/Registration|otp registration/i, response.body)
    assert_match(/Invitation accept|otp invitation/i, response.body)
  end

  test "otp inspection remains unavailable when dev lab disabled" do
    Auth::OtpIssuer.new.issue!(destination: "+233241777005", purpose: "sign_in", country_code: "GH")
    ENV["DEV_LAB_ENABLED"] = "false"
    get "/dev-lab/deliveries"
    assert_response :not_found
  end
end
