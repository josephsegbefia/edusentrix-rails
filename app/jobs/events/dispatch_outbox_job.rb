# frozen_string_literal: true

module Events
  class DispatchOutboxJob < ApplicationJob
    queue_as :events

    def perform(limit = 50)
      Events::Dispatcher.new.dispatch_batch!(limit: limit)
    end
  end
end
