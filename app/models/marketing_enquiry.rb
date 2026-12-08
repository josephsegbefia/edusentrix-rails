# frozen_string_literal: true

# Local marketing lead capture.
# Does not create school accounts, memberships, or send email/SMS.
# Does not collect children's personal information — adult/institutional contacts only.
class MarketingEnquiry < ApplicationRecord
  KINDS = %w[early_access demo].freeze
  SOLUTIONS = [
    "Finance",
    "Timetable",
    "Academics",
    "Connect",
    "Admissions",
    "Attendance",
    "Not sure yet"
  ].freeze
  PRODUCTS = [
    "EduSentrix",
    "Konect",
    "EduSentrix Learn",
    "General school enquiry"
  ].freeze

  validates :kind, inclusion: { in: KINDS }
  validates :full_name, :organisation_name, :country, :contact, presence: true
  validates :full_name, length: { maximum: 120 }
  validates :organisation_name, length: { maximum: 160 }
  validates :country, length: { maximum: 80 }
  validates :contact, length: { maximum: 160 }
  validates :solution_interest, inclusion: { in: SOLUTIONS }, allow_blank: true
  validates :product_interest, inclusion: { in: PRODUCTS }, allow_blank: true
  validate :contact_looks_reachable

  before_validation :normalize_fields

  private

  def normalize_fields
    self.full_name = full_name.to_s.strip
    self.organisation_name = organisation_name.to_s.strip
    self.country = country.to_s.strip
    self.contact = contact.to_s.strip
    self.solution_interest = solution_interest.to_s.strip.presence
    self.product_interest = product_interest.to_s.strip.presence
    self.kind = kind.to_s.strip.presence || "early_access"
  end

  def contact_looks_reachable
    return if contact.blank?

    email_like = contact.match?(/\A[^@\s]+@[^@\s]+\.[^@\s]+\z/)
    phone_like = contact.gsub(/[^\d+]/, "").match?(/\A\+?\d{8,15}\z/)
    errors.add(:contact, "must be a valid email or phone number") unless email_like || phone_like
  end
end
