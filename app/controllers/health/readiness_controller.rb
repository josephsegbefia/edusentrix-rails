# frozen_string_literal: true

module Health
  # Coolify / reverse-proxy readiness probe.
  # Returns 200 only when the process can serve traffic against required datastores.
  # Never includes secrets, hosts, or tenant data.
  class ReadinessController < ActionController::API
    def show
      checks = {
        primary: check_primary
      }

      unless Edusentrix::Runtime.solid_on_primary?
        checks[:queue] = check_queue if defined?(SolidQueue)
      end

      if checks.values.all? { |status| status == "ok" }
        render json: { status: "ready", checks: checks }, status: :ok
      else
        render json: { status: "not_ready", checks: checks }, status: :service_unavailable
      end
    end

    private

    def check_primary
      ActiveRecord::Base.connection.select_value("SELECT 1")
      "ok"
    rescue StandardError
      "error"
    end

    def check_queue
      # Queue DB is configured via solid_queue.connects_to in multi-DB mode.
      SolidQueue::Job.connection.select_value("SELECT 1")
      "ok"
    rescue StandardError
      "error"
    end
  end
end
