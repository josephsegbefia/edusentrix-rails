# frozen_string_literal: true

class Organisation < ApplicationRecord
  include InstitutionalLifecycle

  belongs_to :country_configuration, foreign_key: :country_code, primary_key: :country_code, inverse_of: :organisations
  has_many :schools, dependent: :restrict_with_exception, inverse_of: :organisation
  has_many :campuses, dependent: :restrict_with_exception, inverse_of: :organisation
  has_many :memberships, dependent: :restrict_with_exception, inverse_of: :organisation

  validates :display_name, presence: true
  validates :country_code, presence: true, format: { with: /\A[A-Z]{2}\z/ }
  validates :default_timezone, presence: true

  before_validation :normalize_country_code

  private

  def normalize_country_code
    self.country_code = country_code.to_s.upcase.presence
  end
end
