# frozen_string_literal: true

class InvitationsController < ApplicationController
  layout "auth"

  def show
    @raw_token = params[:token].to_s
    @invitation = Invitations::Issuer.find_by_raw_token(@raw_token)
    unless @invitation&.pending?
      @error = invitation_status_error(@invitation)
      render :invalid and return
    end
  end

  def start
    @raw_token = params.require(:token)
    result = Invitations::Acceptor.new.start!(raw_token: @raw_token, request: request)
    unless result.ok
      redirect_to invitation_path(token: @raw_token), alert: invitation_error_message(result.error)
      return
    end

    store_pending_auth!(
      "flow" => "invitation_accept",
      "purpose" => "invitation_accept",
      "challenge_id" => result.challenge.id,
      "invitation_token" => @raw_token,
      "display_name" => params[:display_name].to_s.strip.presence,
      "masked_phone" => mask_phone(result.invitation.destination_e164)
    )
    redirect_to otp_verification_path, notice: "Enter the code sent to the invited phone number."
  end

  private

  def invitation_status_error(invitation)
    return :not_found if invitation.blank?
    return :expired if invitation.expires_at <= Time.current || invitation.status == "expired"
    return :revoked if invitation.status == "revoked"
    return :accepted if invitation.status == "accepted"

    :invalid
  end

  def invitation_error_message(code)
    case code
    when :expired then "This invitation has expired."
    when :revoked then "This invitation was revoked."
    when :accepted then "This invitation was already accepted."
    when :cooldown then "Please wait before requesting another code."
    when :rate_limited then "Too many attempts. Try again later."
    else "Unable to continue with this invitation."
    end
  end

  def mask_phone(e164)
    return e164 if e164.to_s.length < 8

    "#{e164[0, 4]}****#{e164[-3, 3]}"
  end
end
