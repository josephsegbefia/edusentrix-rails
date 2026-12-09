# frozen_string_literal: true

class Student < ApplicationRecord
  STATUSES = %w[active inactive alumni archived].freeze

  belongs_to :organisation
  belongs_to :school
  belongs_to :primary_campus, class_name: "Campus", optional: true
  belongs_to :user, optional: true
  has_many :enrolments, dependent: :restrict_with_exception
  has_many :guardian_relationships, dependent: :restrict_with_exception
  has_many :guardians, through: :guardian_relationships

  validates :given_name, :family_name, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :student_identifier, uniqueness: { scope: :school_id }, allow_nil: true

  scope :active, -> { where(status: "active") }
  scope :for_school, ->(school_id) { where(school_id: school_id) }
  scope :search, lambda { |q|
    return all if q.blank?

    term = "%#{q.to_s.strip.downcase}%"
    where(
      "LOWER(given_name) LIKE :q OR LOWER(family_name) LIKE :q OR LOWER(COALESCE(student_identifier, '')) LIKE :q OR LOWER(COALESCE(other_names, '')) LIKE :q",
      q: term
    )
  }

  def display_name
    [ given_name, other_names, family_name ].compact_blank.join(" ")
  end

  # Active enrolment only — never falls back to historical rows.
  def current_enrolment
    enrolments.select { |enrolment| enrolment.status == "active" }.max_by(&:enrolled_on)
  end

  def current_class_placement
    enrolment = current_enrolment
    return nil unless enrolment

    enrolment.class_placements.find { |placement| placement.status == "current" }
  end

  def latest_enrolment
    enrolments.max_by(&:enrolled_on)
  end

  def historical_enrolments
    enrolments.reject { |enrolment| enrolment.status == "active" }
  end

  def placed?
    current_enrolment.present?
  end
end

