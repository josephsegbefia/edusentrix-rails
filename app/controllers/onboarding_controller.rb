# frozen_string_literal: true

class OnboardingController < ApplicationController
  layout "auth"

  before_action :require_authentication!
  before_action :ensure_onboarding_allowed!

  def show
    @wizard = Onboarding::Wizard.new(user: current_user)
    @draft = @wizard.draft
    @step = params[:step].presence_in(Onboarding::Wizard::STEPS) || @draft.current_step
    if @draft.completed? && @step != "welcome"
      redirect_to workspace_path and return
    end
    @step = "welcome" if @draft.completed?
  end

  def update
    @wizard = Onboarding::Wizard.new(user: current_user)
    @draft = @wizard.draft
    redirect_to workspace_path and return if @draft.completed?

    step = params.require(:step)
    begin
      @wizard.update_step!(step, step_params(step))
      if step == "review" && ActiveModel::Type::Boolean.new.cast(params.dig(:onboarding, :confirmed))
        membership = @wizard.complete!
        issue = Auth::SessionManager.create_session!(
          user: current_user,
          membership: membership,
          request: request,
          rotate: true
        )
        issue_session_cookie!(issue)
        redirect_to onboarding_path(step: "welcome"), notice: "Your school is ready."
      else
        redirect_to onboarding_path(step: @wizard.draft.current_step)
      end
    rescue ArgumentError, Onboarding::Provisioner::ProvisionError => e
      flash.now[:alert] = e.message
      @step = step
      render :show, status: :unprocessable_entity
    end
  end

  private

  def ensure_onboarding_allowed!
    return if action_name == "show" && params[:step].to_s == "welcome"
    return unless current_user.memberships.active.exists? && current_user.onboarding_draft&.completed?

    redirect_to workspace_path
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
