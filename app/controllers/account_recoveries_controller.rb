# frozen_string_literal: true

class AccountRecoveriesController < ApplicationController
  layout "auth"

  def show
    # Recovery beyond verified-phone OTP sign-in is intentionally disabled (O-02).
  end
end
