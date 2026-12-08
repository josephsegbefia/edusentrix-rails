# frozen_string_literal: true

module InstitutionalLifecycle
  extend ActiveSupport::Concern

  STATUSES = %w[active suspended archived].freeze

  included do
    validates :status, inclusion: { in: STATUSES }

    scope :active, -> { where(status: "active") }
    scope :suspended, -> { where(status: "suspended") }
    scope :archived, -> { where(status: "archived") }
  end

  def active?
    status == "active"
  end

  def suspended?
    status == "suspended"
  end

  def archived?
    status == "archived"
  end

  def suspend!
    update!(status: "suspended")
  end

  def archive!
    update!(status: "archived")
  end

  def activate!
    update!(status: "active")
  end
end
