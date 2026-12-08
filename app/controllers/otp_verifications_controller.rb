# frozen_string_literal: true

class OtpVerificationsController < ApplicationController
  layout "auth"

  before_action :require_pending_auth!
  before_action :require_no_authentication!

  def show
    @pending = pending_auth
  end

  def create
    @pending = pending_auth
    purpose = @pending["purpose"]
    challenge_id = @pending["challenge_id"]
    code = params.require(:code)

    case purpose
    when "registration"
      complete_registration!(challenge_id, code)
    when "sign_in"
      complete_sign_in!(challenge_id, code)
    when "invitation_accept"
      complete_invitation!(challenge_id, code)
    else
      clear_pending_auth!
      redirect_to sign_in_path, alert: "Verification session expired. Start again."
    end
  end

  def resend
    @pending = pending_auth
    challenge = OtpChallenge.find_by(id: @pending["challenge_id"])
    unless challenge
      clear_pending_auth!
      redirect_to sign_in_path, alert: "Verification session expired. Start again."
      return
    end

    begin
      new_challenge = Auth::OtpIssuer.new.issue!(
        destination: challenge.destination_e164,
        purpose: challenge.purpose,
        country_code: challenge.country_code,
        user: challenge.user,
        request: request,
        correlation_id: challenge.correlation_id
      )
      store_pending_auth!(@pending.merge("challenge_id" => new_challenge.id))
      redirect_to otp_verification_path, notice: "A new code was sent."
    rescue Auth::OtpIssuer::IssueError => e
      redirect_to otp_verification_path, alert: resend_error_message(e.code)
    end
  end

  private

  def require_pending_auth!
    return if pending_auth.present?

    redirect_to sign_in_path, alert: "Start sign-in or registration to verify a code."
  end

  def complete_registration!(challenge_id, code)
    result = Auth::Registration.new.complete!(
      challenge_id: challenge_id,
      code: code,
      display_name: @pending["display_name"],
      email: @pending["email"],
      request: request
    )
    unless result.ok
      flash.now[:alert] = otp_error_message(result.error)
      render :show, status: :unprocessable_entity
      return
    end

    clear_pending_auth!
    issue_session_cookie!(result.session_issue)
    redirect_to onboarding_path, notice: "Welcome — let's set up your school."
  end

  def complete_sign_in!(challenge_id, code)
    result = Auth::SignIn.new.complete!(challenge_id: challenge_id, code: code, request: request)
    unless result.ok
      flash.now[:alert] = otp_error_message(result.error)
      render :show, status: :unprocessable_entity
      return
    end

    clear_pending_auth!
    issue_session_cookie!(result.session_issue)
    redirect_to after_authentication_path, notice: "Signed in."
  end

  def complete_invitation!(challenge_id, code)
    raw_token = @pending["invitation_token"]
    result = Invitations::Acceptor.new.complete!(
      raw_token: raw_token,
      challenge_id: challenge_id,
      code: code,
      display_name: @pending["display_name"],
      request: request
    )
    unless result.ok
      flash.now[:alert] = otp_error_message(result.error)
      render :show, status: :unprocessable_entity
      return
    end

    clear_pending_auth!
    issue_session_cookie!(result.session_issue)
    redirect_to workspace_path, notice: "Invitation accepted. Welcome aboard."
  end

  def otp_error_message(code)
    case code
    when :expired then "That code has expired. Request a new one."
    when :invalid_code then "That code is incorrect. Try again."
    when :locked then "Too many incorrect attempts. Request a new code."
    when :replay, :consumed then "That code was already used. Request a new one."
    when :inactive then "This account is not active."
    when :recipient_mismatch, :challenge_mismatch then "Verification does not match this invitation."
    else "Unable to verify that code."
    end
  end

  def resend_error_message(code)
    case code
    when :cooldown then "Please wait before requesting another code."
    when :rate_limited then "Too many attempts. Try again later."
    else "Unable to resend the code right now."
    end
  end
end
