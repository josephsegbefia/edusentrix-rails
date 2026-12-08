# frozen_string_literal: true

module PhoneParams
  extend ActiveSupport::Concern

  private

  def resolved_phone_param
    params[:phone].presence || params[:phone_national]
  end

  def resolved_country_code_param
    params[:country_code].presence || Auth::PhoneNormalizer.default_country_code
  end
end
