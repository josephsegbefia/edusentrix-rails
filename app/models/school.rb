# frozen_string_literal: true

class School < ApplicationRecord
  include InstitutionalLifecycle

  CLASSIFICATIONS = %w[early_childhood primary secondary mixed other].freeze

  belongs_to :organisation, inverse_of: :schools
  belongs_to :country_configuration, foreign_key: :country_code, primary_key: :country_code, inverse_of: :schools
  belongs_to :logo_file, class_name: "InstitutionalFile", foreign_key: :logo_institutional_file_id, optional: true
  has_many :campuses, dependent: :restrict_with_exception, inverse_of: :school
  has_many :memberships, dependent: :restrict_with_exception, inverse_of: :school
  has_many :solution_entitlements, dependent: :restrict_with_exception, inverse_of: :school
  has_many :academic_years, dependent: :restrict_with_exception
  has_many :education_levels, dependent: :restrict_with_exception
  has_many :class_sections, dependent: :restrict_with_exception
  has_many :subjects, dependent: :restrict_with_exception
  has_many :staff_members, dependent: :restrict_with_exception
  has_many :students, dependent: :restrict_with_exception
  has_many :guardians, dependent: :restrict_with_exception
  has_many :enrolments, dependent: :restrict_with_exception
  has_many :scheduling_routines, dependent: :restrict_with_exception
  has_many :scheduling_routine_assignments, dependent: :restrict_with_exception
  has_many :scheduling_setup_sessions, dependent: :restrict_with_exception

  validates :display_name, presence: true
  validates :school_classification, inclusion: { in: CLASSIFICATIONS }
  validates :country_code, presence: true, format: { with: /\A[A-Z]{2}\z/ }
  validates :timezone, presence: true
  validates :contact_email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true

  before_validation :normalize_country_code
  before_validation :normalize_solution_interests

  scope :for_organisation, ->(organisation_id) { where(organisation_id: organisation_id) }

  private

  def normalize_country_code
    self.country_code = country_code.to_s.upcase.presence
  end

  def normalize_solution_interests
    self.solution_interests = Array(solution_interests).map(&:to_s).uniq.select { |key| Solutions::Catalogue.known?(key) }
  end
end
