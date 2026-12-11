# frozen_string_literal: true

require "test_helper"

class Commercial::CheckoutFlowTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Owner", email: "owner-commercial@example.com")
    create_membership!(user: @owner, organisation: @graph[:org_a], scope_type: "school", school: @graph[:school_a1], roles: %w[school_owner])

    Commercial::ImplementationAvailability.clear_test_overrides!
    Commercial::ImplementationAvailability.register_test_override!("timetable")
    Commercial::ProductCatalogue.ensure_rows!
    Commercial::Product.find_by!(solution_key: "timetable").update!(publication_status: "published", purchase_status: "purchasable")

    @book = Commercial::PriceBook.create!(
      code: "TEST-GH",
      name: "Test GH",
      market_code: "GH",
      currency: "GHS",
      version: 1,
      status: "published",
      effective_from: Date.current - 1.day
    )
    @book.prices.create!(solution_key: "timetable", size_band: "up_to_200", billing_interval: "term", interval_count: 1, unit_amount_minor: 200_00)
  end

  teardown do
    Commercial::ImplementationAvailability.clear_test_overrides!
  end

  test "quote checkout verify activates entitlement without trusting client total" do
    quote = Commercial::Quotation.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(
      solution_keys: %w[timetable],
      billing_interval: "term",
      size_basis: "declared",
      size_value: 120
    ).quote

    assert_equal 200_00, quote.total_minor

    assert_raises(Commercial::Checkout::Unavailable) do
      Commercial::Checkout.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(
        quote: quote,
        client_total_minor: 1
      )
    end

    result = Commercial::Checkout.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(
      quote: quote,
      client_total_minor: quote.total_minor,
      payment_provider: "recorded"
    )

    assert_equal "pending_activation", result.subscription.status
    assert_equal "open", result.invoice.status

    Commercial::Payments::Verifier.new.call(
      payment: result.payment,
      provider_reference: "rec-1",
      amount_minor: result.payment.amount_minor,
      currency: "GHS",
      event_id: "evt-1"
    )

    result.subscription.reload
    assert_equal "active", result.subscription.status
    assert Entitlements::Gate.enabled?("timetable", organisation: @graph[:org_a], school: @graph[:school_a1])

    # Duplicate webhook is safe
    Commercial::Payments::Verifier.new.call(
      payment: result.payment.reload,
      provider_reference: "rec-1",
      amount_minor: result.payment.amount_minor,
      currency: "GHS",
      event_id: "evt-1"
    )
    assert_equal 1, Commercial::Subscription.where(organisation_id: @graph[:org_a].id).count
  end

  test "amount mismatch rejects activation" do
    quote = Commercial::Quotation.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(
      solution_keys: %w[timetable],
      billing_interval: "term",
      size_basis: "declared",
      size_value: 50
    ).quote
    result = Commercial::Checkout.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(quote: quote)

    assert_raises(Commercial::Payments::Verifier::Rejected) do
      Commercial::Payments::Verifier.new.call(
        payment: result.payment,
        provider_reference: "bad",
        amount_minor: 1,
        currency: "GHS"
      )
    end
    assert_equal "pending_activation", result.subscription.reload.status
  end

  test "expired quote cannot checkout" do
    quote = Commercial::Quotation.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(
      solution_keys: %w[timetable],
      billing_interval: "term",
      size_basis: "declared",
      size_value: 50
    ).quote
    quote.update!(expires_at: 1.minute.ago)

    assert_raises(Commercial::Checkout::Unavailable) do
      Commercial::Checkout.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(quote: quote)
    end
  end

  test "unimplemented product cannot quote even with price" do
    Commercial::ImplementationAvailability.clear_test_overrides!
    Commercial::Product.find_by!(solution_key: "finance").update!(publication_status: "published", purchase_status: "purchasable")
    @book.prices.create!(solution_key: "finance", size_band: "up_to_200", billing_interval: "term", interval_count: 1, unit_amount_minor: 350_00)

    assert_raises(Commercial::Quotation::Unavailable) do
      Commercial::Quotation.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(
        solution_keys: %w[finance],
        billing_interval: "term",
        size_basis: "declared",
        size_value: 50
      )
    end
  end

  test "price publication does not mutate finalized invoice" do
    quote = Commercial::Quotation.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(
      solution_keys: %w[timetable],
      billing_interval: "term",
      size_basis: "declared",
      size_value: 50
    ).quote
    invoice = Commercial::Checkout.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(quote: quote).invoice
    original = invoice.total_minor

    @book.prices.find_by!(solution_key: "timetable").update!(unit_amount_minor: 999_00)
    assert_equal original, invoice.reload.total_minor
    assert_raises(ActiveRecord::RecordNotSaved) do
      invoice.update!(total_minor: 1)
    end
  end
end
