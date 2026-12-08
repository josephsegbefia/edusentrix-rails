# frozen_string_literal: true

class RegistrationsController < ApplicationController
  include PhoneParams

  layout "auth"

  before_action :require_no_authentication!

  def new
  end

  def create
    phone = resolved_phone_param
    if phone.blank?
      flash.now[:alert] = "Enter a valid mobile number."
      render :new, status: :unprocessable_entity
      return
    end

    result = Auth::Registration.new.start!(
      display_name: params.require(:display_name),
      phone: phone,
      country_code: resolved_country_code_param,
      email: params[:email],
      request: request
    )

    unless result.ok
      flash.now[:alert] = registration_error_message(result.error)
      render :new, status: :unprocessable_entity
      return
    end

    store_pending_auth!(
      "flow" => result.existing && result.challenge.purpose == "sign_in" ? "sign_in" : "registration",
      "challenge_id" => result.challenge.id,
      "purpose" => result.challenge.purpose,
      "display_name" => params[:display_name].to_s.strip,
      "email" => params[:email].to_s.strip.downcase.presence,
      "masked_phone" => mask_phone(result.challenge.destination_e164),
      "existing" => result.existing
    )

    notice = if result.existing && result.challenge.purpose == "sign_in"
      "An account with that verified number already exists. Enter the code to sign in."
    else
      "We sent a verification code to your phone."
    end

    redirect_to otp_verification_path, notice: notice
  end

  private

  def registration_error_message(code)
    case code
    when :invalid_phone then "Enter a valid mobile number."
    when :cooldown then "Please wait before requesting another code."
    when :rate_limited then "Too many attempts. Try again later."
    else "Unable to start registration. Try again."
    end
  end

  def mask_phone(e164)
    return e164 if e164.to_s.length < 8

    "#{e164[0, 4]}****#{e164[-3, 3]}"
  end
end
