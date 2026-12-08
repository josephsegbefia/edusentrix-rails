# frozen_string_literal: true

class School < ApplicationRecord
  include InstitutionalLifecycle

  CLASSIFICATIONS = %w[early_childhood primary secondary mixed other].freeze

  belongs_to :organisation, inverse_of: :schools
  belongs_to :country_configuration, foreign_key: :country_code, primary_key: :country_code, inverse_of: :schools
  has_many :campuses, dependent: :restrict_with_exception, inverse_of: :school
  has_many :memberships, dependent: :restrict_with_exception, inverse_of: :school

  validates :display_name, presence: true
  validates :school_classification, inclusion: { in: CLASSIFICATIONS }
  validates :country_code, presence: true, format: { with: /\A[A-Z]{2}\z/ }
  validates :timezone, presence: true

  before_validation :normalize_country_code

  scope :for_organisation, ->(organisation_id) { where(organisation_id: organisation_id) }

  private

  def normalize_country_code
    self.country_code = country_code.to_s.upcase.presence
  end
end
