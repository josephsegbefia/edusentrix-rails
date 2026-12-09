# frozen_string_literal: true

require "test_helper"

class OnboardingH1RoutingTest < ActionDispatch::IntegrationTest
  setup do
    create_country!(code: "GH")
    Communications::SmsGateway.reset_adapter!
    ENV["COMMUNICATIONS_SMS_ADAPTER"] = "test"
    Communications::SmsGateway::TestAdapter.clear!
    Rails.cache.clear
  end

  test "invited staff can sign out and sign back in without owner onboarding" do
    owner = create_verified_user!("Owner One", "+233241700001")
    membership = provision_school!(owner, "Invite Routing Academy")
    Current.establish!(actor: owner, membership: membership, organisation: membership.organisation, school: membership.school)

    issue = Invitations::Issuer.new(actor: owner, membership: membership).issue!(
      destination: "+233241700099",
      role_key: "school_administrator",
      scope_type: "school",
      organisation: membership.organisation,
      school: membership.school
    )
    Current.reset

    start = Invitations::Acceptor.new.start!(raw_token: issue.raw_token)
    assert start.ok
    code = Communications::SmsGateway::TestAdapter.last_code_for("+233241700099")
    accept = Invitations::Acceptor.new.complete!(
      raw_token: issue.raw_token,
      challenge_id: start.challenge.id,
      code: code,
      display_name: "Admin Invitee"
    )
    assert accept.ok

    cookies[Auth::SessionManager::COOKIE_NAME] = accept.session_issue.raw_token

    get workspace_path
    assert_response :success
    assert_includes response.body, "Invite Routing Academy"
    refute_includes response.body, "School setup:"
    refute_includes response.body, "Onboarding: In progress"

    delete sign_out_path
    assert_redirected_to root_path

    post sign_in_path, params: { phone: "+233241700099", country_code: "GH" }
    assert_redirected_to otp_verification_path
    challenge = OtpChallenge.where(purpose: "sign_in", destination_e164: "+233241700099").order(:created_at).last
    otp = Communications::SmsGateway::TestAdapter.last_code_for("+233241700099")
    post otp_verification_path, params: { code: otp }
    assert_redirected_to workspace_path
    follow_redirect!
    assert_response :success
    refute_includes response.body, "School setup:"
    refute_match(%r{Finish school setup}, response.body)
  end

  test "unauthorized membership id cannot switch context" do
    owner_a = create_verified_user!("Owner A", "+233241700011")
    owner_b = create_verified_user!("Owner B", "+233241700012")
    membership_a = provision_school!(owner_a, "School A")
    membership_b = provision_school!(owner_b, "School B")

    issue = Auth::SessionManager.create_session!(user: owner_a, membership: membership_a)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token

    patch institutional_context_path, params: { membership_id: membership_b.id }
    assert_redirected_to institutional_context_path
    follow_redirect!
    assert_match(/not available/i, flash[:alert].to_s)
  end

  test "single eligible context hides switcher on workspace" do
    owner = create_verified_user!("Solo Owner", "+233241700021")
    membership = provision_school!(owner, "Solo School")
    issue = Auth::SessionManager.create_session!(user: owner, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token

    get workspace_path
    assert_response :success
    refute_includes response.body, "Switch school context"
  end

  test "save and exit persists draft and signs out" do
    owner = create_verified_user!("Draft Owner", "+233241700031")
    issue = Auth::SessionManager.create_session!(user: owner, membership: nil)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token

    patch onboarding_path, params: {
      step: "school_details",
      intent: "save_exit",
      onboarding: { school_name: "Paused Academy" }
    }
    assert_redirected_to sign_in_path
    follow_redirect!
    assert_match(/Progress saved/i, flash[:notice].to_s)

    draft = OnboardingDraft.find_by!(user: owner)
    assert_equal "Paused Academy", draft.payload.dig("school_details", "school_name")
    assert_equal "school_details", draft.current_step
  end

  private

  def create_verified_user!(name, phone)
    User.create!(
      display_name: name,
      status: "active",
      primary_phone_e164: phone,
      phone_verified_at: Time.current
    )
  end

  def provision_school!(user, school_name)
    wizard = Onboarding::Wizard.new(user: user)
    wizard.continue_step!("school_details", { "school_name" => school_name })
    wizard.continue_step!("country_configuration", { "country_code" => "GH", "timezone" => "Africa/Accra" })
    wizard.continue_step!("institutional_structure", { "structure" => "independent" })
    wizard.continue_step!("main_campus", { "campus_name" => "Main campus" })
    wizard.continue_step!("solution_interests", { "interests" => [] })
    wizard.continue_step!("review", { "confirmed" => true })
    wizard.complete!
  end
end
