# frozen_string_literal: true

class ApplicationJob < ActiveJob::Base
  # Queue separation: default | events | tasks | mailers (mailers reserved)
  queue_as :default

  retry_on ActiveRecord::Deadlocked, wait: :polynomially_longer, attempts: 5
  discard_on ActiveJob::DeserializationError

  around_perform do |_job, block|
    correlation = respond_to?(:correlation_id) ? correlation_id : nil
    Rails.logger.info("[job] class=#{self.class.name} job_id=#{job_id} correlation=#{correlation} start")
    block.call
  ensure
    Current.reset
    Rails.logger.info("[job] class=#{self.class.name} job_id=#{job_id} finish")
  end
end
