# frozen_string_literal: true

module Communications
  # Server-controlled communication operations. Callers may not invent category,
  # solution, or channel — those are derived from the operation contract.
  module Operations
    Operation = Data.define(
      :key,
      :source_solution,
      :category,
      :channel,
      :template_key,
      :sync,
      :requires_connect,
      :editable_template,
      :description
    )

    CATALOGUE = [
      Operation.new("auth.otp.issue", "platform", Categories::PLATFORM_ESSENTIAL, "sms", nil, true, false, false, "Authentication OTP"),
      Operation.new("auth.invitation.issue", "core", Categories::PLATFORM_ESSENTIAL, "sms", "invitation.issued", true, false, false, "Invitation SMS"),
      Operation.new("auth.invitation.resend", "core", Categories::PLATFORM_ESSENTIAL, "sms", "invitation.resent", true, false, false, "Invitation reminder"),
      Operation.new("core.institutional.notice", "core", Categories::TRANSACTIONAL_INSTITUTIONAL, "sms", "institutional.notice", false, false, false, "Institutional transactional SMS"),
      Operation.new("core.institutional.email", "core", Categories::TRANSACTIONAL_INSTITUTIONAL, "email", "institutional.email", false, false, false, "Institutional transactional email"),
      Operation.new("core.in_app.notify", "core", Categories::TRANSACTIONAL_INSTITUTIONAL, "in_app", "institutional.in_app", true, false, false, "In-app notification bridge"),
      Operation.new("finance.transactional.notice", "finance", Categories::TRANSACTIONAL_INSTITUTIONAL, "sms", "finance.notice", false, false, false, "Finance transactional SMS"),
      Operation.new("connect.commercial.send", "connect", Categories::COMMERCIAL_OPTIONAL, "sms", "connect.broadcast", false, true, false, "Commercial Connect SMS")
    ].freeze

    INDEX = CATALOGUE.index_by(&:key).freeze

    module_function

    def fetch!(key)
      INDEX.fetch(key.to_s) { raise ArgumentError, "unknown communications operation=#{key.inspect}" }
    end

    def known?(key)
      INDEX.key?(key.to_s)
    end

    def all
      CATALOGUE
    end
  end
end
