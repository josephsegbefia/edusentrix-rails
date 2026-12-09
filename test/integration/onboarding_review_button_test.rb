# frozen_string_literal: true

require "test_helper"

class OnboardingReviewButtonTest < ActionDispatch::IntegrationTest
  setup do
    create_country!(code: "GH")
    @user = User.create!(
      display_name: "Review Button Owner",
      primary_phone_e164: "+233241777001",
      phone_verified_at: Time.current,
      status: "active"
    )
    issue = Auth::SessionManager.create_session!(user: @user, rotate: false)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token

    @wizard = Onboarding::Wizard.new(user: @user)
    @wizard.continue_step!("school_details", { "school_name" => "Review Button Academy" })
    @wizard.continue_step!("country_configuration", { "country_code" => "GH", "timezone" => "Africa/Accra" })
    @wizard.continue_step!("institutional_structure", { "structure" => "independent" })
    @wizard.continue_step!("main_campus", { "campus_name" => "Main campus" })
    @wizard.continue_step!("solution_interests", { "interests" => [] })
  end

  test "unconfirmed review renders continue button disabled without sticky is-disabled class" do
    get onboarding_path(step: "review")
    assert_response :success

    assert_select "button[name=intent][value=continue][disabled]"
    assert_select "button[name=intent][value=continue].is-disabled", count: 0
    assert_select "form[data-controller='onboarding-review']"
    assert_select "button[data-onboarding-review-target='submit']"
  end

  test "confirmed review renders continue button enabled for solid primary styling" do
    @wizard.save_step!("review", { "confirmed" => true })

    get onboarding_path(step: "review")
    assert_response :success

    assert_select "button.es-btn--primary[name=intent][value=continue]:not([disabled])", text: /Create school workspace/
    assert_select "button[name=intent][value=continue].is-disabled", count: 0
  end

  test "server still rejects continue without confirmation" do
    assert_raises(Onboarding::Wizard::StepError) do
      @wizard.continue_step!("review", { "confirmed" => false })
    end
  end
end
