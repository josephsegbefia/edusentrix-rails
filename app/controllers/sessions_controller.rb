# frozen_string_literal: true

class SessionsController < ApplicationController
  include PhoneParams

  layout "auth"

  before_action :require_no_authentication!, only: %i[new create]
  before_action :require_authentication!, only: %i[destroy]

  def new
  end

  def create
    phone = resolved_phone_param
    if phone.blank?
      flash.now[:alert] = "Enter a valid mobile number."
      render :new, status: :unprocessable_entity
      return
    end

    result = Auth::SignIn.new.start!(
      phone: phone,
      country_code: resolved_country_code_param,
      request: request
    )

    unless result.ok
      flash.now[:alert] = sign_in_error_message(result.error)
      render :new, status: :unprocessable_entity
      return
    end

    if result.challenge
      store_pending_auth!(
        "flow" => "sign_in",
        "challenge_id" => result.challenge.id,
        "purpose" => "sign_in",
        "masked_phone" => mask_phone(result.challenge.destination_e164)
      )
      redirect_to otp_verification_path, notice: Auth::SignIn::PUBLIC_START_MESSAGE
    else
      # Non-enumerating success without a challenge (unknown/unverified phone).
      flash.now[:notice] = Auth::SignIn::PUBLIC_START_MESSAGE
      render :new, status: :ok
    end
  end

  def destroy
    clear_session_cookie!
    redirect_to root_path, notice: "Signed out."
  end

  private

  def sign_in_error_message(code)
    case code
    when :invalid_phone then "Enter a valid mobile number."
    when :cooldown then "Please wait before requesting another code."
    when :rate_limited then "Too many attempts. Try again later."
    else "Unable to start sign-in. Try again."
    end
  end

  def mask_phone(e164)
    return e164 if e164.to_s.length < 8

    "#{e164[0, 4]}****#{e164[-3, 3]}"
  end
end
