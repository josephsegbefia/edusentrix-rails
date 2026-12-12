# frozen_string_literal: true

module Scheduling
  # Machine-readable validation / recommendation finding for UI contracts.
  Finding = Data.define(:code, :severity, :message, :details) do
    def initialize(code:, severity:, message:, details: {})
      super(code: code.to_s, severity: severity.to_s, message: message.to_s, details: details)
    end

    def error?
      severity == "error"
    end

    def warning?
      severity == "warning"
    end

    def suggestion?
      severity == "suggestion"
    end

    def as_json(*)
      { code: code, severity: severity, message: message, details: details }
    end
  end
end
