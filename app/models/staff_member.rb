# frozen_string_literal: true

class StaffMember < ApplicationRecord
  CATEGORIES = %w[teacher administrator support other].freeze
  STATUSES = %w[active inactive archived].freeze

  belongs_to :organisation
  belongs_to :school
  belongs_to :campus, optional: true
  belongs_to :user, optional: true
  has_many :teaching_assignments, dependent: :restrict_with_exception
  has_many :class_sections_as_teacher, class_name: "ClassSection", foreign_key: :class_teacher_staff_member_id, dependent: :nullify, inverse_of: :class_teacher

  validates :display_name, presence: true
  validates :staff_category, inclusion: { in: CATEGORIES }
  validates :employment_status, inclusion: { in: STATUSES }
  validates :employee_code, uniqueness: { scope: :school_id }, allow_nil: true
  validates :contact_email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true

  scope :active, -> { where(employment_status: "active") }
  scope :teachers, -> { where(staff_category: "teacher") }
  scope :for_school, ->(school_id) { where(school_id: school_id) }

  def teacher?
    staff_category == "teacher"
  end
end
