# frozen_string_literal: true

class Notification < ApplicationRecord
  belongs_to :recipient, class_name: "User"
  belongs_to :organisation, optional: true
  belongs_to :school, optional: true

  validates :category, :title, :body, presence: true

  scope :for_recipient, ->(user) { where(recipient_id: user.id) }
  scope :unread, -> { where(read_at: nil) }

  def read?
    read_at.present?
  end

  def mark_read!
    update!(read_at: Time.current) unless read?
  end
end
