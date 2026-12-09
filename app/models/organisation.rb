# frozen_string_literal: true

class Organisation < ApplicationRecord
  include InstitutionalLifecycle

  GOVERNANCE_MODES = %w[independent_school educational_organisation].freeze

  belongs_to :country_configuration, foreign_key: :country_code, primary_key: :country_code, inverse_of: :organisations
  has_many :schools, dependent: :restrict_with_exception, inverse_of: :organisation
  has_many :campuses, dependent: :restrict_with_exception, inverse_of: :organisation
  has_many :memberships, dependent: :restrict_with_exception, inverse_of: :organisation

  validates :display_name, presence: true
  validates :country_code, presence: true, format: { with: /\A[A-Z]{2}\z/ }
  validates :default_timezone, presence: true
  validates :governance_mode, presence: true, inclusion: { in: GOVERNANCE_MODES }

  before_validation :normalize_country_code
  before_validation :normalize_governance_mode

  def independent_school?
    governance_mode == "independent_school"
  end

  def educational_organisation?
    governance_mode == "educational_organisation"
  end

  private

  def normalize_country_code
    self.country_code = country_code.to_s.upcase.presence
  end

  def normalize_governance_mode
    self.governance_mode = governance_mode.to_s.presence || "independent_school"
  end
end

