# frozen_string_literal: true

require "test_helper"

class Commercial::LifecycleAndReconciliationTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Life Owner", email: "life@example.com")
    create_membership!(user: @owner, organisation: @graph[:org_a], scope_type: "school", school: @graph[:school_a1], roles: %w[school_owner])
    Commercial::ImplementationAvailability.clear_test_overrides!
    Commercial::ImplementationAvailability.register_test_override!("timetable")
    Commercial::ProductCatalogue.ensure_rows!
    Commercial::Product.find_by!(solution_key: "timetable").update!(publication_status: "published", purchase_status: "purchasable")
    @book = Commercial::PriceBook.create!(
      code: "LIFE-GH", name: "Life", market_code: "GH", currency: "GHS", version: 1,
      status: "published", effective_from: Date.current - 1
    )
    @book.prices.create!(solution_key: "timetable", size_band: "up_to_200", billing_interval: "term", interval_count: 1, unit_amount_minor: 200_00)
    @core_perm = Authorization::Gate.new(
      actor: @owner,
      membership: @owner.memberships.first,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
  end

  teardown do
    Commercial::ImplementationAvailability.clear_test_overrides!
    ENV.delete("COMMERCIAL_GRACE_ENABLED")
    ENV.delete("COMMERCIAL_LIVE_PAYMENTS")
  end

  def checkout_and_activate!
    quote = Commercial::Quotation.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(
      solution_keys: %w[timetable], billing_interval: "term", size_basis: "declared", size_value: 100
    ).quote
    result = Commercial::Checkout.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(quote: quote)
    Commercial::Payments::Verifier.new.call(
      payment: result.payment,
      provider_reference: "life-#{SecureRandom.hex(4)}",
      amount_minor: result.payment.amount_minor,
      currency: "GHS",
      event_id: "life-evt-#{SecureRandom.hex(4)}"
    )
    result
  end

  test "cancellation at period end then expiry retains core and historical entitlement mode" do
    result = checkout_and_activate!
    sub = result.subscription.reload
    assert_equal "active", sub.status
    assert Entitlements::Gate.enabled?("timetable", organisation: @graph[:org_a], school: @graph[:school_a1])
    assert @core_perm.allow?("people.students.manage")

    Commercial::Subscriptions::Lifecycle.new.schedule_cancellation!(subscription: sub, at: 1.minute.ago)
    assert_equal "cancellation_scheduled", sub.reload.status

    Commercial::Subscriptions::Lifecycle.new.apply_scheduled_cancellation!(subscription: sub.reload)
    assert_equal "cancelled", sub.reload.status
    refute Entitlements::Gate.enabled?("timetable", organisation: @graph[:org_a], school: @graph[:school_a1])

    entitlement = SolutionEntitlement.find_by!(organisation: @graph[:org_a], school: @graph[:school_a1], solution_key: "timetable")
    assert_equal "historical_readonly", entitlement.access_mode
    assert_equal "expired", entitlement.status
    assert @core_perm.allow?("people.students.manage")
    assert @core_perm.allow?("billing.subscription.read")
  end

  test "renewal retains price snapshot and extends period" do
    result = checkout_and_activate!
    sub = result.subscription.reload
    original_amount = sub.items.first.unit_amount_minor
    original_end = sub.current_period_end

    # Publish a different price — renewal must not silently adopt it.
    @book.prices.find_by!(solution_key: "timetable").update!(unit_amount_minor: 999_00)

    renew_invoice = Commercial::Invoice.create!(
      billing_account: sub.billing_account,
      organisation: sub.organisation,
      school: sub.school,
      subscription: sub,
      invoice_number: Commercial::InvoiceNumbers.next!,
      currency: "GHS",
      subtotal_minor: original_amount,
      discount_minor: 0,
      tax_minor: 0,
      total_minor: original_amount,
      amount_paid_minor: 0,
      status: "open",
      finalized_at: Time.current,
      line_items: [ { "solution_key" => "timetable", "amount_minor" => original_amount } ],
      price_snapshots: sub.items.map(&:price_snapshot)
    )
    payment = Commercial::Payment.create!(
      invoice: renew_invoice,
      organisation_id: sub.organisation_id,
      provider: "recorded",
      status: "initiated",
      currency: "GHS",
      amount_minor: original_amount,
      environment: "test",
      idempotency_key: "renew-#{sub.id}-#{SecureRandom.hex(3)}"
    )
    Commercial::Payments::Verifier.new.call(
      payment: payment,
      provider_reference: "renew-ref",
      amount_minor: original_amount,
      currency: "GHS",
      event_id: "renew-evt-#{SecureRandom.hex(3)}"
    )

    Commercial::Subscriptions::Lifecycle.new.renew!(subscription: sub.reload, payment: payment.reload)
    assert_equal "active", sub.reload.status
    assert_equal original_amount, sub.items.first.unit_amount_minor
    assert sub.current_period_end > original_end
  end

  test "pending reconciliation recovers after activation failure" do
    result = checkout_and_activate!
    sub = result.subscription
    payment = result.payment

    sub.update!(status: "pending_reconciliation", metadata: sub.metadata.merge("activation_error" => "simulated"))
    result.invoice.update!(status: "pending_reconciliation")

    Commercial::Payments::Reconcile.new.call(payment: payment.reload)
    assert_equal "active", sub.reload.status
    assert_equal "paid", result.invoice.reload.status
    assert Entitlements::Gate.enabled?("timetable", organisation: @graph[:org_a], school: @graph[:school_a1])
  end

  test "concurrent duplicate payment confirmations remain safe" do
    quote = Commercial::Quotation.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(
      solution_keys: %w[timetable], billing_interval: "term", size_basis: "declared", size_value: 80
    ).quote
    result = Commercial::Checkout.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(quote: quote)
    payment = result.payment
    event = "concurrent-#{SecureRandom.hex(4)}"

    errors = []
    threads = 5.times.map do
      Thread.new do
        Commercial::Payments::Verifier.new.call(
          payment: Commercial::Payment.find(payment.id),
          provider_reference: "conc-ref-#{payment.id}",
          amount_minor: payment.amount_minor,
          currency: "GHS",
          event_id: event
        )
      rescue => e
        errors << e
      end
    end
    threads.each(&:join)

    assert_equal 1, Commercial::Subscription.where(organisation_id: @graph[:org_a].id, status: "active").count
    assert_equal 1, Commercial::Payment.where(id: payment.id, status: "verified").count
    assert payment.reload.verified?
    # Races may raise Rejected, uniqueness, or lock errors — never double-activate.
    assert_operator errors.size, :<, 5
  end

  test "recorded payment cannot activate when live payments flag enabled" do
    quote = Commercial::Quotation.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(
      solution_keys: %w[timetable], billing_interval: "term", size_basis: "declared", size_value: 50
    ).quote
    result = Commercial::Checkout.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(quote: quote)
    result.payment.update!(environment: "recorded")
    ENV["COMMERCIAL_LIVE_PAYMENTS"] = "true"

    assert_raises(Commercial::Payments::Verifier::Rejected) do
      Commercial::Payments::Verifier.new.call(
        payment: result.payment,
        provider_reference: "live-block",
        amount_minor: result.payment.amount_minor,
        currency: "GHS"
      )
    end
    assert_equal "pending_activation", result.subscription.reload.status
    refute Entitlements::Gate.enabled?("timetable", organisation: @graph[:org_a], school: @graph[:school_a1])
  ensure
    ENV.delete("COMMERCIAL_LIVE_PAYMENTS")
  end

  test "unauthorized callback amount rejected" do
    quote = Commercial::Quotation.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(
      solution_keys: %w[timetable], billing_interval: "term", size_basis: "declared", size_value: 40
    ).quote
    result = Commercial::Checkout.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(quote: quote)
    assert_raises(Commercial::Payments::Verifier::Rejected) do
      Commercial::Payments::Verifier.new.call(
        payment: result.payment,
        provider_reference: "bad-currency",
        amount_minor: result.payment.amount_minor,
        currency: "USD"
      )
    end
  end
end
