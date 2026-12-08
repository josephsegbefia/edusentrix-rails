# frozen_string_literal: true

class CountryConfiguration < ApplicationRecord
  include InstitutionalLifecycle

  self.inheritance_column = nil

  has_many :organisations, foreign_key: :country_code, primary_key: :country_code, inverse_of: :country_configuration, dependent: :restrict_with_exception
  has_many :schools, foreign_key: :country_code, primary_key: :country_code, inverse_of: :country_configuration, dependent: :restrict_with_exception

  validates :country_code, presence: true, format: { with: /\A[A-Z]{2}\z/ }
  validates :display_name, presence: true
  validates :default_currency, presence: true, format: { with: /\A[A-Z]{3}\z/ }
  validates :default_locale, presence: true
  validates :default_timezone, presence: true
  validates :phone_country_code, presence: true

  before_validation :normalize_codes

  # A configuration row is not a commercial availability claim.
  def commercially_available?
    commercially_supported?
  end

  private

  def normalize_codes
    self.country_code = country_code.to_s.upcase.presence
    self.default_currency = default_currency.to_s.upcase.presence
  end
end
