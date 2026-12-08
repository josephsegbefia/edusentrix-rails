# frozen_string_literal: true

class EventProcessingReceipt < ApplicationRecord
  validates :event_id, :consumer_key, :processed_at, presence: true
  validates :event_id, uniqueness: { scope: :consumer_key }
end
