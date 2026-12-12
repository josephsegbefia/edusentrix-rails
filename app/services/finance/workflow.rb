# frozen_string_literal: true

module Finance
  class Workflow
    class Invalid < StandardError; end

    def initialize(access, book)
      @access = access
      @book = book
    end

    def prepare!(kind:, reason:, input:, evidence: nil, request: nil, version: nil)
      permission = prepare_permission(kind)
      @access.authorize!(permission, book: @book)
      @book.with_lock do
        @access.authorize!(permission, book: @book)
        validate_evidence!(evidence, kind)
        payload = normalized_payload(kind, input)
        request ||= @book.requests.new(kind: kind, maker: @access.actor)
        if request.persisted?
          lock_request!(request, version)
          require_maker!(request)
          check!(request.kind == kind && request.status.in?(%w[draft submitted under_review changes_requested approved]), "This request cannot be edited.")
          request.version += 1
        end
        request.update!(reason: reason, payload: payload, evidence: evidence, status: "draft",
          reviewer: nil, reviewed_digest: nil, reviewed_at: nil, review_note: nil)
        audit!(request, "prepared")
        request
      end
    end

    def submit!(request, version:)
      transition(request, version, "submitted") do
        require_maker!(request)
        @access.authorize!(prepare_permission(request.kind), book: @book)
        check!(request.status == "draft", "Only a draft can be submitted.")
        validate_evidence!(request.evidence, request.kind)
        request.update!(status: "submitted")
      end
    end

    def review!(request, version:, decision:, note: nil, step_up: nil)
      transition(request, version, decision) do
        check!(request.status.in?(%w[submitted under_review]), "This request is no longer awaiting review.")
        authorize_review!(@access, request)
        case decision
        when "under_review"
          request.update!(status: decision)
        when "changes_requested", "rejected"
          check!(note.present?, "Add a reason for the maker.")
          request.update!(status: decision, reviewer: @access.actor, review_note: note, reviewed_at: Time.current)
        when "approved"
          require_step_up!(step_up, request) if request.governance?
          request.update!(status: decision, reviewer: @access.actor, reviewed_digest: request.review_digest,
            reviewed_at: Time.current, review_note: note)
        else
          raise Invalid, "Unknown review action."
        end
      end
    end

    def withdraw!(request, version:)
      transition(request, version, "withdrawn") do
        require_maker!(request)
        @access.authorize!(prepare_permission(request.kind), book: @book)
        check!(request.status.in?(%w[draft submitted under_review changes_requested approved]), "This request cannot be withdrawn.")
        request.update!(status: "withdrawn")
      end
    end

    def assign!(request, version:, membership_id:, due_on:, priority:)
      transition(request, version, "assigned") do
        @access.authorize!("governance", book: @book)
        assignee = eligible_membership(membership_id) if membership_id.present?
        if assignee
          recipient = Access.new(actor: assignee.user, membership: assignee, school: @book.school)
          check!(recipient.allows?(view_permission(request), book: @book), "The assignee needs access to this request already.")
        end
        request.update!(assignee: assignee, due_on: due_on.presence && Date.iso8601(due_on), priority: priority)
      end
    end

    def execute!(request, version:)
      @book.with_lock do
        lock_request!(request, version)
        permission = request.journal? ? "post" : prepare_permission(request.kind)
        @access.authorize!(permission, book: @book)
        return request if request.status == "executed"

        check!(request.status == "approved" && request.reviewed_digest == request.review_digest, "Get independent approval for this version first.")
        check!(Access.for_user(@book, request.reviewer_id).any? { |reviewer| review_allowed?(reviewer, request) },
          "The reviewer no longer has financial authority. Revise and resubmit the request.")
        validate_evidence!(request.evidence, request.kind)
        case request.kind
        when *Request::JOURNAL_KINDS then post_journal!(request)
        when *Request::PERIOD_KINDS then change_period!(request)
        when *Request::GOVERNANCE_KINDS then change_access!(request)
        end
        request.update!(status: "executed", executed_at: Time.current)
        audit!(request, "executed")
        request
      end
    rescue ActiveRecord::RecordNotUnique
      raise Invalid, "This source, opening balance, or reversal has already been posted."
    end

    def view_permission(request)
      request.governance? ? "governance" : "read"
    end

    def review_allowed?(access, request)
      return false if access.actor.id == request.maker_id
      return false if request.governance? && access.actor.id == request.payload["target_user_id"]

      permission = case request.kind
      when *Request::GOVERNANCE_KINDS then "governance"
      when "reopen_period" then "periods.reopen"
      when "close_period" then "periods.review"
      else "review"
      end
      access.allows?(permission, book: @book, amount_minor: request.amount_minor)
    end

    private

    def transition(request, version, event)
      @book.with_lock do
        lock_request!(request, version)
        yield
        audit!(request, event)
        request
      end
    end

    def lock_request!(request, version)
      check!(request.book_id == @book.id, "Request is outside this book.")
      request.lock!
      check!(version.to_s == request.version.to_s, "This request changed. Open the current version and try again.")
    end

    def require_maker!(request)
      check!(request.maker_id == @access.actor.id, "Only the maker can change or submit this request.")
    end

    def authorize_review!(access, request)
      check!(request.maker_id != access.actor.id, "The maker needs an independent reviewer.")
      raise Access::Denied, "You do not have independent review authority for this operation and amount." unless review_allowed?(access, request)
    end

    def require_step_up!(proof, request)
      raise Auth::StepUp::Required, "Verify your identity before approving an access change." unless StepUp.valid?(proof, @access.actor, request)
    end

    def prepare_permission(kind)
      return "prepare" if kind.in?(Request::JOURNAL_KINDS)
      return "periods.prepare" if kind.in?(Request::PERIOD_KINDS)
      return "governance" if kind.in?(Request::GOVERNANCE_KINDS)

      raise Invalid, "Unknown financial request."
    end

    def normalized_payload(kind, input)
      case kind
      when *Request::JOURNAL_KINDS then journal_payload(kind, input)
      when *Request::PERIOD_KINDS
        period = @book.periods.find(input.fetch("period_id"))
        { "period_id" => period.id, "closed_before" => period.closed, "prior_decision_id" => period.latest_decision_id }
      when "grant_access" then grant_payload(input)
      when "revoke_access"
        grant = @book.grants.current.find(input.fetch("grant_id"))
        check!(grant.membership.user_id != @access.actor.id, "Use another owner to request a change to your access.")
        { "grant_id" => grant.id, "target_user_id" => grant.membership.user_id }
      end
    end

    def journal_payload(kind, input)
      posting_on = Date.iso8601(input.fetch("posting_on"))
      check!(posting_on <= Date.current, "Posting date is in the future.")
      check!(input["currency"].blank? || input["currency"] == @book.currency, "Currency must match the book.")
      if kind == "opening"
        check!(posting_on == @book.financial_year_start, "Use the book’s opening date for opening balances.")
      end
      period = period_for!(posting_on)
      reversal = @book.journals.posted.find(input.fetch("reversal_of_id")) if kind == "reversal"
      if reversal
        check!(reversal.kind != "reversal" && posting_on >= reversal.posting_on, "Choose an original journal and a reversal date on or after it.")
      end
      source = reversal&.id || input["source_reference"].to_s.strip
      check!(source.match?(/\A[[:alnum:]][[:alnum:]_.:\/-]{0,95}\z/), "Enter a source reference of up to 96 letters, numbers or reference punctuation.")
      lines = if reversal
        reversal.lines.map { |line| { "account_id" => line.account_id, "side" => line.side == "debit" ? "credit" : "debit", "amount_minor" => line.amount_minor } }
      else
        normalize_lines(input["lines"])
      end
      validate_lines!(lines, kind)
      { "posting_on" => posting_on.iso8601, "period_id" => period.id, "currency" => @book.currency,
        "source_reference" => source, "reversal_of_id" => reversal&.id, "lines" => lines }
    end

    def normalize_lines(input)
      rows = input.is_a?(Hash) ? input.values : Array(input)
      check!(rows.size <= 100, "Use at most 100 lines in one journal.")
      rows.reject { |line| line["account_id"].blank? && line["amount"].blank? }.map do |line|
        { "account_id" => line["account_id"], "side" => line["side"],
          "amount_minor" => Money.parse(line["amount"], precision: @book.currency_precision) }
      end
    end

    def validate_lines!(lines, kind)
      accounts = @book.accounts.where(active: true, posting: true).where(id: lines.pluck("account_id")).index_by(&:id)
      check!(lines.size >= 2 && lines.all? { |line| accounts.key?(line["account_id"]) && line["side"].in?(%w[debit credit]) }, "Use active posting accounts from this book.")
      if kind == "manual"
        check!(accounts.values.none? { |account| account.usage != "general" }, "Control and clearing accounts require a source-specific workflow.")
      end
      if kind == "opening"
        check!(accounts.values.none? { |account| account.usage != "general" || !account.classification.in?(%w[asset liability equity]) },
          "This foundation accepts opening assets, liabilities and equity. Control balances require reconciled subledger imports.")
      end
      debits = lines.select { |line| line["side"] == "debit" }.sum { |line| line["amount_minor"] }
      credits = lines.select { |line| line["side"] == "credit" }.sum { |line| line["amount_minor"] }
      check!(debits.positive? && debits == credits && debits <= Money::MAX_MINOR, "Debits and credits must balance within the supported amount.")
    end

    def period_for!(date)
      period = @book.periods.find_by("starts_on <= ? AND ends_on >= ?", date, date)
      check!(period && !period.closed, "The posting date must fall in an open financial period.")
      period
    end

    def post_journal!(request)
      payload = request.payload
      period = period_for!(Date.iso8601(payload.fetch("posting_on")))
      check!(period.id == payload.fetch("period_id"), "The approved posting period changed.")
      validate_lines!(payload.fetch("lines"), request.kind)
      journal = @book.journals.create!(period: period, request: request, currency: @book.currency,
        kind: request.kind, source_reference: payload.fetch("source_reference"),
        reversal_of_id: payload["reversal_of_id"], posting_on: payload.fetch("posting_on"))
      payload.fetch("lines").each { |line| journal.lines.create!(line.merge("book_id" => @book.id)) }
      journal.update!(posted_at: Time.current)
      Audit.record!(@access, @book, "journal.posted", journal, metadata: { request_id: request.id, version: request.version })
    end

    def change_period!(request)
      period = @book.periods.lock.find(request.payload.fetch("period_id"))
      closing = request.kind == "close_period"
      check!(period.closed != closing && period.latest_decision_id == request.payload["prior_decision_id"], "The period has changed since this request was prepared.")
      period.update!(closed: closing, latest_decision: request)
    end

    def eligible_membership(id)
      Access.eligible_staff(@book).find(id)
    end

    def grant_payload(input)
      membership = eligible_membership(input.fetch("membership_id"))
      check!(membership.user_id != @access.actor.id, "You cannot request a change to your own financial authority.")
      role = input["role"].to_s
      permissions = if role == "custom"
        Array(input["permissions"]).map(&:to_s).uniq
      else
        Access::TEMPLATES.fetch(role) { raise Invalid, "Select a finance role template." }
      end
      check!((permissions - Access::CUSTOM_PERMISSIONS).empty?, "Choose supported financial responsibilities.")
      if input["period_reopen"] == "1"
        check!(role == "custom", "Use a custom responsibility for independent reopening review.")
        permissions = permissions | ["periods.reopen"]
      end
      check!(permissions.present?, "Choose at least one financial responsibility.")
      treasury = @book.treasury_accounts.find(input["treasury_account_id"]) if input["treasury_account_id"].present?
      campus = @book.school.campuses.find(input["campus_id"]) if input["campus_id"].present?
      campus ||= membership.campus
      if membership.campus_id
        check!(campus.id == membership.campus_id, "The scope must stay inside the staff membership campus.")
      end
      check!(!treasury || !campus || treasury.campus_id == campus.id, "The account must be within the selected campus.")
      if campus || treasury
        check!((permissions - %w[treasury.read]).empty?, "Campus and account responsibilities currently support treasury viewing only.")
      end
      limit = Money.parse(input["approval_limit"], precision: @book.currency_precision) if permissions.include?("review")
      { "membership_id" => membership.id, "target_user_id" => membership.user_id, "role" => role,
        "permissions" => permissions, "campus_id" => campus&.id, "treasury_account_id" => treasury&.id,
        "approval_limit_minor" => limit }
    end

    def change_access!(request)
      payload = request.payload
      check!(payload["target_user_id"] != @access.actor.id, "You cannot apply a change to your own authority.")
      if request.kind == "revoke_access"
        @book.grants.current.find(payload.fetch("grant_id")).update!(revoked_at: Time.current)
      else
        membership = eligible_membership(payload.fetch("membership_id"))
        check!(membership.user_id == payload.fetch("target_user_id"), "The membership identity has changed.")
        check!(membership.campus_id.nil? || membership.campus_id == payload["campus_id"], "The membership scope has changed.")
        @book.grants.create!(payload.except("target_user_id"))
      end
    end

    def validate_evidence!(evidence, kind)
      if evidence
        check!(evidence.school_id == @book.school.id && evidence.organisation_id == @book.school.organisation_id &&
          evidence.purpose == "finance_evidence" && evidence.status == "available" && evidence.document.attached?,
          "Evidence must be an available document in this school’s Finance workspace.")
      end
      check!(evidence.present?, "Attach evidence for opening balances or period reopening.") if kind.in?(%w[opening reopen_period])
    end

    def audit!(request, event)
      Audit.record!(@access, @book, "request.#{event}", request,
        metadata: { operation: request.kind, version: request.version, evidence_id: request.evidence_id, reviewer_id: request.reviewer_id })
    end

    def check!(condition, message)
      raise Invalid, message unless condition
    end
  end
end
