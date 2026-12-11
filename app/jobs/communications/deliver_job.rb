# frozen_string_literal: true

module Communications
  class DeliverJob < ApplicationJob
    queue_as :communications

    discard_on ActiveRecord::RecordNotFound

    def perform(delivery_id)
      delivery = CommunicationDelivery.find(delivery_id)
      return if Communications::DeliveryLifecycle.terminal?(delivery.status)

      Communications::Executor.new.perform!(delivery)
    end
  end
end
