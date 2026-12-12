# frozen_string_literal: true

# Run in a dedicated, disposable Unix socket database loaded from db/schema.rb.
require File.expand_path("test/test_helper", Dir.pwd)

database = ActiveRecord::Base.connection_db_config.configuration_hash
unless Rails.env.test? && database[:database] == "ed2_finance_concurrency_test" &&
    database[:host].to_s.start_with?("/tmp/ed2-finance.")
  abort "Use the dedicated Finance concurrency test database on its private Unix socket."
end

class FinanceConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  test "competing independent approvals and duplicate postings commit only once" do
    graph = build_org_graph!
    school = graph[:school_a1]
    organisation = school.organisation
    maker = create_user!(name: "Concurrency maker", email: "maker@example.test")
    reviewer = create_user!(name: "Concurrency reviewer", email: "reviewer@example.test")
    maker_member = create_membership!(user: maker, organisation: organisation, school: school, scope_type: "school", roles: %w[school_owner])
    review_member = create_membership!(user: reviewer, organisation: organisation, school: school, scope_type: "school", roles: %w[school_administrator])
    SolutionEntitlement.create!(school: school, organisation: organisation, solution_key: "finance", status: "active", source: "test")
    owner = Finance::Access.new(actor: maker, membership: maker_member, school: school)
    book = Finance::Setup.new(owner).create!(legal_name: "Concurrency school", country: "GH", financial_year_start: Date.current.iso8601, use_template: true)
    book.grants.create!(membership: review_member, role: "custom", permissions: %w[read review], approval_limit_minor: 50_000)
    workflow = Finance::Workflow.new(owner, book)
    input = { "source_reference" => "concurrent-fixture", "posting_on" => Date.current.iso8601, "lines" => [
      { "account_id" => book.accounts.find_by!(code: "1000").id, "side" => "debit", "amount" => "10.00" },
      { "account_id" => book.accounts.find_by!(code: "3000").id, "side" => "credit", "amount" => "10.00" }
    ] }
    requests = 2.times.map do
      request = workflow.prepare!(kind: "manual", reason: "Concurrent test", input: input)
      workflow.submit!(request, version: 1)
    end
    results = compete([requests.first.id, requests.first.id]) do |request_id|
      member = Membership.find(review_member.id)
      access = Finance::Access.new(actor: member.user, membership: member, school: School.find(school.id))
      Finance::Workflow.new(access, Finance::Book.find(book.id)).review!(Finance::Request.find(request_id), version: 1, decision: "approved")
    end
    assert_equal({ success: 1, rejected: 1 }, results.tally)
    reviewer_access = Finance::Access.new(actor: reviewer, membership: review_member, school: school)
    Finance::Workflow.new(reviewer_access, book).review!(requests.last, version: 1, decision: "approved")
    results = compete(requests.map(&:id)) do |request_id|
      member = Membership.find(maker_member.id)
      access = Finance::Access.new(actor: member.user, membership: member, school: School.find(school.id))
      Finance::Workflow.new(access, Finance::Book.find(book.id)).execute!(Finance::Request.find(request_id), version: 1)
    end
    assert_equal({ success: 1, rejected: 1 }, results.tally)
    assert_equal 1, book.journals.posted.count
    assert_equal 2, book.journals.posted.sole.lines.count
    assert_equal ["approved", "executed"], book.requests.pluck(:status).sort
  end

  private

  def compete(ids)
    ready = Queue.new
    start = Queue.new
    connections = Queue.new
    workers = ids.map do |id|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do |connection|
          connections << connection.select_value("SELECT pg_backend_pid()")
          ready << true
          start.pop
          yield id
          :success
        rescue Finance::Workflow::Invalid
          :rejected
        end
      end
    end
    ids.size.times { ready.pop }
    assert_equal ids.size, ids.map { connections.pop }.uniq.size
    ids.size.times { start << true }
    workers.map(&:value)
  end
end
