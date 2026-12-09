# frozen_string_literal: true

require "test_helper"

class InvitationAcceptanceTest < ActionDispatch::IntegrationTest
  setup do
    Communications::SmsGateway.reset_adapter!
    ENV["COMMUNICATIONS_SMS_ADAPTER"] = "test"
    Communications::SmsGateway::TestAdapter.clear!
    Rails.cache.clear

    @graph = build_org_graph!
    @owner = create_user!(name: "Owner", phone: "+233243000001", phone_verified_at: Time.current)
    @membership = create_membership!(
      user: @owner,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: [ "school_owner" ]
    )
    Current.establish!(actor: @owner, membership: @membership, organisation: @graph[:org_a], school: @graph[:school_a1])
    @issue = Invitations::Issuer.new(actor: @owner, membership: @membership).issue!(
      destination: "+233243000010",
      role_key: "school_administrator",
      scope_type: "school",
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    Current.reset
  end

  teardown do
    Communications::SmsGateway::TestAdapter.clear!
    Current.reset
  end

  test "invitee can accept invitation via otp" do
    get invitation_path(token: @issue.raw_token)
    assert_response :success

    post start_invitation_path(token: @issue.raw_token), params: { display_name: "Admin Person" }
    assert_redirected_to otp_verification_path

    challenge = OtpChallenge.order(:created_at).last
    code = Communications::SmsGateway::TestAdapter.last_code_for(challenge.destination_e164)
    post otp_verification_path, params: { code: code }
    assert_redirected_to workspace_path
    follow_redirect!
    assert_response :success
    assert_match(/School administrator/i, response.body)
  end

  test "reused invitation token fails" do
    start = Invitations::Acceptor.new.start!(raw_token: @issue.raw_token)
    code = Communications::SmsGateway::TestAdapter.last_code_for("+233243000010")
    Invitations::Acceptor.new.complete!(raw_token: @issue.raw_token, challenge_id: start.challenge.id, code: code, display_name: "Admin")

    get invitation_path(token: @issue.raw_token)
    assert_response :success
    assert_match(/isn.?t available|already been used|already accepted|no longer available/i, response.body)
  end
end
