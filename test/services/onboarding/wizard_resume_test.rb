# frozen_string_literal: true

require "test_helper"

class Onboarding::WizardResumeTest < ActiveSupport::TestCase
  setup do
    create_country!(code: "GH")
    @user = User.create!(
      display_name: "Resume Owner",
      status: "active",
      primary_phone_e164: "+233241555001",
      phone_verified_at: Time.current
    )
  end

  test "save and exit retains school details without advancing past school_details" do
    wizard = Onboarding::Wizard.new(user: @user)
    wizard.save_step!("school_details", { "school_name" => "Greenfield Academy" })

    draft = wizard.draft.reload
    assert_equal "school_details", draft.current_step
    assert_equal "Greenfield Academy", draft.payload.dig("school_details", "school_name")
    assert_equal [], wizard.completed_steps
    assert_equal "school_details", wizard.resume_step
  end

  test "interruption after school continue resumes at country configuration" do
    wizard = Onboarding::Wizard.new(user: @user)
    wizard.continue_step!("school_details", { "school_name" => "Greenfield Academy" })

    draft = wizard.draft.reload
    assert_equal "country_configuration", draft.current_step
    assert_includes wizard.completed_steps, "school_details"
    assert_equal "country_configuration", wizard.resume_step
    refute_includes wizard.completed_steps, "country_configuration"
  end

  test "default-only legacy country payload does not skip country on hydrate" do
    draft = OnboardingDraft.create!(
      user: @user,
      current_step: "institutional_structure",
      payload: {
        "school_details" => { "school_name" => "Greenfield Academy" },
        "country_configuration" => {
          "country_code" => "GH",
          "timezone" => "Africa/Accra",
          "education_note" => ""
        }
      }
    )

    wizard = Onboarding::Wizard.new(user: @user)
    assert_equal draft.id, wizard.draft.id
    assert_equal "country_configuration", wizard.resume_step
    assert_includes wizard.completed_steps, "school_details"
    refute_includes wizard.completed_steps, "country_configuration"
    assert_equal "Greenfield Academy", wizard.draft.payload.dig("school_details", "school_name")
  end

  test "viewing a step does not mark it complete" do
    wizard = Onboarding::Wizard.new(user: @user)
    wizard.continue_step!("school_details", { "school_name" => "View School" })
    before = wizard.completed_steps.dup

    assert wizard.step_accessible?("country_configuration")
    assert_equal before, wizard.completed_steps
    assert_equal "country_configuration", wizard.draft.reload.current_step
  end

  test "cannot jump ahead to review via accessibility rules" do
    wizard = Onboarding::Wizard.new(user: @user)
    wizard.continue_step!("school_details", { "school_name" => "Jump School" })

    refute wizard.step_accessible?("review")
    refute wizard.step_accessible?("institutional_structure")
  end

  test "confirmation is required before provisioning" do
    wizard = Onboarding::Wizard.new(user: @user)
    fill_mandatory_steps!(wizard, confirm: false)

    assert_raises(Onboarding::Wizard::StepError) { wizard.complete! }
  end

  test "provisioning is idempotent after completion" do
    wizard = Onboarding::Wizard.new(user: @user)
    fill_mandatory_steps!(wizard, confirm: true)
    first = wizard.complete!
    second = Onboarding::Provisioner.new(user: @user, draft: wizard.draft.reload).call!

    assert_equal first.id, second.id
    assert_equal 1, School.where(display_name: "Idempotent Academy").count
  end

  private

  def fill_mandatory_steps!(wizard, confirm:)
    wizard.continue_step!("school_details", { "school_name" => "Idempotent Academy" })
    wizard.continue_step!("country_configuration", { "country_code" => "GH", "timezone" => "Africa/Accra" })
    wizard.continue_step!("institutional_structure", { "structure" => "independent" })
    wizard.continue_step!("main_campus", { "campus_name" => "Main campus" })
    wizard.continue_step!("solution_interests", { "interests" => %w[finance] })
    wizard.continue_step!("review", { "confirmed" => confirm }) if confirm
    unless confirm
      wizard.save_step!("review", { "confirmed" => false })
      payload = wizard.draft.payload.deep_dup
      progress = payload["_progress"] || {}
      progress["completed"] = (Array(progress["completed"]) | %w[school_details country_configuration institutional_structure main_campus])
      payload["_progress"] = progress
      payload["review"] = { "confirmed" => false }
      wizard.draft.update!(payload: payload, current_step: "review")
    end
  end
end
