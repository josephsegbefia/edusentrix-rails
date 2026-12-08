# frozen_string_literal: true

class OnboardingDraft < ApplicationRecord
  belongs_to :user

  validates :current_step, presence: true

  def completed?
    completed_at.present?
  end
end