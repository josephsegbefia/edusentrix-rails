# frozen_string_literal: true

require "test_helper"

class FinanceWorkflowTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    graph = build_org_graph!
    @school = graph[:school_a1]
    @organisation = @school.organisation
    @maker = create_user!(name: "Finance maker", email: "finance-maker@example.test")
    @checker = create_user!(name: "Finance checker", email: "finance-checker@example.test")
    @maker_membership = create_membership!(user: @maker, organisation: @organisation, school: @school, scope_type: "school", roles: ["school_owner"])
    @checker_membership = create_membership!(user: @checker, organisation: @organisation, school: @school, scope_type: "school", roles: ["school_administrator"])
    @entitlement = SolutionEntitlement.create!(organisation: @organisation, school: @school, solution_key: "finance", status: "active", source: "test")
    @owner = access(@maker_membership)
    @reviewer = access(@checker_membership)
    @book = Finance::Setup.new(@owner).create!(legal_name: "Foundation test", country: "GH", financial_year_start: Date.current.beginning_of_year.iso8601, use_template: true)
    @grant = @book.grants.create!(membership: @checker_membership, role: "custom", permissions: %w[read review periods.review periods.reopen], approval_limit_minor: 200_00)
    @workflow = Finance::Workflow.new(@owner, @book)
    @review = Finance::Workflow.new(@reviewer, @book)
    @cash = @book.accounts.find_by!(code: "1000")
    @equity = @book.accounts.find_by!(code: "3000")
  end

  test "only independent approved balanced journals post once and reversal preserves originals" do
    request = submitted
    assert_raises(Finance::Workflow::Invalid) { @workflow.review!(request, version: 1, decision: "approved") }
    assert_raises(Finance::Workflow::Invalid) { @workflow.execute!(request, version: 1) }
    @review.review!(request, version: 1, decision: "approved")
    assert_equal 0, @book.journals.count
    2.times { @workflow.execute!(request, version: 1) }
    journal = @book.journals.posted.sole
    assert_equal 100_00, journal.lines.find_by!(side: "debit").amount_minor
    assert_equal "executed", request.reload.status
    assert_raises(ActiveRecord::StatementInvalid) do
      Finance::Journal.transaction(requires_new: true) { journal.update_columns(source_reference: "changed") }
    end
    assert_raises(ActiveRecord::StatementInvalid) do
      Finance::Line.transaction(requires_new: true) { journal.lines.delete_all }
    end
    assert_raises(ActiveRecord::StatementInvalid) do
      AuditEvent.transaction(requires_new: true) { AuditEvent.where(resource_id: request.id).delete_all }
    end

    reversal = @workflow.prepare!(kind: "reversal", reason: "Reverse duplicate record", input: {
      "posting_on" => Date.current.iso8601, "reversal_of_id" => journal.id
    })
    @workflow.submit!(reversal, version: 1)
    @review.review!(reversal, version: 1, decision: "approved")
    @workflow.execute!(reversal, version: 1)
    assert_equal 2, @book.journals.posted.count
    assert_equal 0, Finance::Line.where(book: @book, account: @cash).sum(Arel.sql("CASE WHEN side = 'debit' THEN amount_minor ELSE -amount_minor END"))
    assert_equal "fixture", journal.reload.source_reference
  end

  test "wrong currency closed dates invalid and cross-book accounts never enter ledger" do
    assert_raises(Finance::Workflow::Invalid) { prepare(input.merge("currency" => "USD")) }
    assert_raises(Finance::Workflow::Invalid) { prepare(input.merge("lines" => [input["lines"].first])) }
    assert_raises(ArgumentError) { Finance::Money.parse("1.005", precision: 2) }
    assert_raises(ArgumentError) { Finance::Money.parse("1e3", precision: 2) }
    assert_raises(Finance::Workflow::Invalid) do
      prepare(input.merge("lines" => [input["lines"].first.merge("account_id" => SecureRandom.uuid), input["lines"].last]))
    end
    other = @school.organisation.schools.where.not(id: @school.id).first
    entity = Finance::Entity.create!(legal_name: "Other school", school: other)
    book = Finance::Book.create!(entity: entity, country: "GH", currency: "GHS", currency_precision: 2, financial_year_start: @book.financial_year_start, configuration_version: "GH-1")
    account = book.accounts.create!(code: "1000", name: "Other cash", classification: "asset")
    assert_raises(Finance::Workflow::Invalid) do
      prepare(input.merge("lines" => [input["lines"].first.merge("account_id" => account.id), input["lines"].last]))
    end
    assert_not @owner.allows?("read", book: book)
    pending = submitted
    @review.review!(pending, version: 1, decision: "approved")
    period = @book.periods.sole
    closure = @workflow.prepare!(kind: "close_period", reason: "End of period", input: { "period_id" => period.id })
    @workflow.submit!(closure, version: 1)
    @review.review!(closure, version: 1, decision: "approved")
    @workflow.execute!(closure, version: 1)
    assert period.reload.closed
    assert_raises(Finance::Workflow::Invalid) { @workflow.execute!(pending, version: 1) }
    assert_raises(Finance::Workflow::Invalid) { prepare(input) }
    assert_empty @book.journals
  end

  test "duplicate sources and deferred finalization leave no partial journals" do
    first = submitted
    second = submitted
    [first, second].each { |request| @review.review!(request, version: 1, decision: "approved") }
    @workflow.execute!(first, version: 1)
    assert_raises(Finance::Workflow::Invalid) { @workflow.execute!(second, version: 1) }
    assert_equal "approved", second.reload.status
    assert_equal 2, Finance::Line.where(book: @book).count

    third = submitted(input.merge("source_reference" => "unbalanced-sql"))
    @review.review!(third, version: 1, decision: "approved")
    assert_raises(ActiveRecord::StatementInvalid) do
      Finance::Journal.transaction(requires_new: true) do
        journal = @book.journals.create!(period: @book.periods.sole, request: third, kind: "manual",
          source_reference: "unbalanced-sql", posting_on: Date.current, currency: "GHS")
        journal.lines.create!(book: @book, account: @cash, side: "debit", amount_minor: 100)
        journal.update!(posted_at: Time.current)
      end
    end
    assert_equal 1, @book.journals.count
    assert_equal 2, Finance::Line.where(book: @book).count
  end

  test "revisions and revoked permissions invalidate authority and limits are checked per request" do
    request = submitted
    @grant.update!(approval_limit_minor: 99_99)
    assert_raises(Finance::Access::Denied) { @review.review!(request, version: 1, decision: "approved") }
    @grant.update!(approval_limit_minor: 150_00)
    @review.review!(request, version: 1, decision: "approved")
    @workflow.prepare!(kind: "manual", reason: "Edited reference", input: input, request: request, version: 1)
    assert_equal 2, request.reload.version
    assert_nil request.reviewed_digest
    assert_raises(Finance::Workflow::Invalid) { @workflow.execute!(request, version: 1) }
    @workflow.submit!(request, version: 2)
    @review.review!(request, version: 2, decision: "approved")
    @grant.update!(revoked_at: Time.current)
    assert_raises(Finance::Workflow::Invalid) { @workflow.execute!(request, version: 2) }
    @entitlement.update!(status: "expired")
    assert_raises(Finance::Access::Denied) { @workflow.execute!(request, version: 2) }
    assert_equal 1, @book.requests.count
  end

  test "campus and account scope does not authorize book aggregates or self-escalation" do
    campus = @school.campuses.first
    first = @book.treasury_accounts.create!(name: "Campus cash", account: @cash, campus: campus, kind: "cash_office")
    asset = @book.accounts.create!(code: "1050", name: "Unscoped cash", classification: "asset")
    second = @book.treasury_accounts.create!(name: "School cash", account: asset, kind: "cash_office")
    @grant.update!(revoked_at: Time.current)
    @book.grants.create!(membership: @checker_membership, campus: campus, treasury_account: first, role: "custom", permissions: %w[treasury.read])
    assert @reviewer.allows?("treasury.read", book: @book, treasury: first)
    assert_not @reviewer.allows?("treasury.read", book: @book, treasury: second)
    assert_not @reviewer.allows?("read", book: @book)
    assert_raises(Finance::Access::Denied) do
      @review.prepare!(kind: "grant_access", reason: "Escalation", input: { "membership_id" => @checker_membership.id })
    end
    assert_raises(Finance::Workflow::Invalid) do
      @workflow.prepare!(kind: "grant_access", reason: "Self grant", input: { "membership_id" => @maker_membership.id })
    end
  end

  private

  def access(membership)
    Finance::Access.new(actor: membership.user, membership: membership, school: @school)
  end

  def input
    { "posting_on" => Date.current.iso8601, "source_reference" => "fixture", "lines" => [
      { "account_id" => @cash.id, "side" => "debit", "amount" => "100.00" },
      { "account_id" => @equity.id, "side" => "credit", "amount" => "100.00" }
    ] }
  end

  def prepare(data)
    @workflow.prepare!(kind: "manual", reason: "Finance test", input: data)
  end

  def submitted(data = input)
    request = prepare(data)
    @workflow.submit!(request, version: 1)
    request
  end
end
