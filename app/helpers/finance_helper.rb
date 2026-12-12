# frozen_string_literal: true

module FinanceHelper
  REQUEST_LABELS = {
    "manual" => "Manual journal", "opening" => "Opening balances", "reversal" => "Journal reversal",
    "close_period" => "Close financial period", "reopen_period" => "Reopen financial period",
    "grant_access" => "Grant finance access", "revoke_access" => "Revoke finance access"
  }.freeze

  def finance_request_label(kind)
    REQUEST_LABELS.fetch(kind)
  end

  def finance_status(request)
    return "Posted" if request.journal? && request.status == "executed"
    return "Applied" if request.status == "executed"

    request.status.humanize
  end
end
