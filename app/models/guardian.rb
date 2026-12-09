# frozen_string_literal: true

class Guardian < ApplicationRecord
  STATUSES = %w[active archived].freeze

  belongs_to :organisation
  belongs_to :school
  belongs_to :user, optional: true
  has_many :guardian_relationships, dependent: :restrict_with_exception
  has_many :students, through: :guardian_relationships

  validates :display_name, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :contact_email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true

  scope :active, -> { where(status: "active") }
  scope :for_school, ->(school_id) { where(school_id: school_id) }
  scope :search, lambda { |q|
    return all if q.blank?

    term = "%#{q.to_s.strip.downcase}%"
    where(
      "LOWER(display_name) LIKE :q OR LOWER(COALESCE(contact_phone_e164, '')) LIKE :q OR LOWER(COALESCE(contact_email, '')) LIKE :q",
      q: term
    )
  }
end
