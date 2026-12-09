# frozen_string_literal: true

class AcademicPeriod < ApplicationRecord
  KINDS = %w[term semester custom].freeze
  STATUSES = %w[planned current completed archived].freeze

  belongs_to :organisation
  belongs_to :school
  belongs_to :academic_year

  validates :name, presence: true, uniqueness: { scope: :academic_year_id }
  validates :period_kind, inclusion: { in: KINDS }
  validates :status, inclusion: { in: STATUSES }
  validates :position, numericality: { greater_than: 0 }
  validates :starts_on, :ends_on, presence: true
  validate :ends_on_after_starts_on
  validate :within_academic_year

  scope :current, -> { where(status: "current") }
  scope :upcoming, -> { where(status: "planned").order(:starts_on) }

  private

  def ends_on_after_starts_on
    return if starts_on.blank? || ends_on.blank?
    errors.add(:ends_on, "must be on or after the start date") if ends_on < starts_on
  end

  def within_academic_year
    return if academic_year.blank? || starts_on.blank? || ends_on.blank?
    if starts_on < academic_year.starts_on || ends_on > academic_year.ends_on
      errors.add(:base, "Period dates must fall within the academic year")
    end
  end
end
