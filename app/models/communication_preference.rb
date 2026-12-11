# frozen_string_literal: true

class CommunicationPreference < ApplicationRecord
  belongs_to :user, optional: true
  belongs_to :organisation
  belongs_to :school, optional: true

  validates :channel, :category, :change_source, presence: true
  validates :category, inclusion: { in: Communications::Categories::ALL }
  validates :channel, inclusion: { in: %w[sms email in_app] }

  before_validation :stamp_changed_at

  def self.blocks?(organisation:, school:, user: nil, destination: nil, channel:, category:)
    return false if Communications::Categories.platform_essential?(category)

    scope = where(organisation_id: organisation.id, channel: channel, category: category, opted_in: false)
    scope = if school
      scope.where("school_id IS NULL OR school_id = ?", school.id)
    else
      scope.where(school_id: nil)
    end
    if user
      scope = scope.where("user_id IS NULL OR user_id = ?", user.id)
    end
    if destination.present?
      scope = scope.where("destination IS NULL OR destination = ?", destination)
    end
    scope.exists?
  end

  private

  def stamp_changed_at
    self.changed_at ||= Time.current
  end
end
