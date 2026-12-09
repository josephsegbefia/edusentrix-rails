# frozen_string_literal: true

class OnboardingController < ApplicationController
  layout "auth"

  before_action :require_authentication!
  before_action :ensure_onboarding_allowed!

  def show
    @wizard = Onboarding::Wizard.new(user: current_user)
    @draft = @wizard.draft

    if @draft.completed?
      @step = "welcome"
      return
    end

    requested = params[:step].presence_in(Onboarding::Wizard::STEPS)
    if requested.present?
      unless @wizard.step_accessible?(requested)
        redirect_to onboarding_path(step: @wizard.resume_step),
                    alert: "Complete the earlier steps before continuing." and return
      end
      @step = requested
    else
      @step = @wizard.resume_step
    end
  end

  def update
    @wizard = Onboarding::Wizard.new(user: current_user)
    @draft = @wizard.draft
    redirect_to workspace_path and return if @draft.completed?

    step = params.require(:step)
    intent = params[:intent].to_s.presence || "continue"

    begin
      case intent
      when "save_exit"
        @wizard.save_step!(step, step_params(step))
        clear_session_cookie!
        redirect_to sign_in_path, notice: "Progress saved. Sign in anytime to continue school setup." and return
      when "back"
        @wizard.save_step!(step, step_params(step))
        previous = @wizard.previous_step(step)
        redirect_to onboarding_path(step: previous || step) and return
      else
        @wizard.continue_step!(step, step_params(step))

        if step == "review" && ActiveModel::Type::Boolean.new.cast(params.dig(:onboarding, :confirmed))
          membership = @wizard.complete!
          issue = Auth::SessionManager.create_session!(
            user: current_user,
            membership: membership,
            request: request,
            rotate: true
          )
          issue_session_cookie!(issue)
          redirect_to onboarding_path(step: "welcome"), notice: "Your school is ready." and return
        end

        redirect_to onboarding_path(step: @wizard.draft.current_step)
      end
    rescue Onboarding::Wizard::StepError, ArgumentError, Onboarding::Provisioner::ProvisionError => e
      flash.now[:alert] = e.message
      @step = step
      render :show, status: :unprocessable_entity
    end
  end

  private

  def ensure_onboarding_allowed!
    return if action_name == "show" && params[:step].to_s == "welcome"

    # Invited members with active memberships are not school-owner onboarding candidates.
    if current_user.memberships.active.exists?
      draft = current_user.onboarding_draft
      if draft&.completed? || draft.nil?
        redirect_to workspace_path and return
      end
      # Owner who somehow has membership mid-draft: allow welcome only after completion.
      redirect_to workspace_path if draft.completed?
    end
  end

  def step_params(step)
    permitted = case step
    when "school_details"
      %i[school_name organisation_name legal_name]
    when "country_configuration"
      %i[country_code timezone education_note]
    when "institutional_structure"
      %i[structure]
    when "main_campus"
      %i[campus_name location_label]
    when "solution_interests"
      { interests: [] }
    when "review"
      %i[confirmed]
    else
      []
    end
    params.fetch(:onboarding, {}).permit(permitted)
  end
end
