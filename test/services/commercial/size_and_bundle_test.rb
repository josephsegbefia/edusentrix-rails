# frozen_string_literal: true

require "test_helper"

class Commercial::SizeAndBundleTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Owner", email: "size@example.com")
    create_membership!(user: @owner, organisation: @graph[:org_a], scope_type: "school", school: @graph[:school_a1], roles: %w[school_owner])
    Commercial::ImplementationAvailability.clear_test_overrides!
    Commercial::ImplementationAvailability.register_test_override!("timetable")
    Commercial::ImplementationAvailability.register_test_override!("academics")
    Commercial::ProductCatalogue.ensure_rows!
    %w[timetable academics].each do |key|
      Commercial::Product.find_by!(solution_key: key).update!(publication_status: "published", purchase_status: "purchasable")
    end
    @book = Commercial::PriceBook.create!(
      code: "SIZE-GH", name: "Size", market_code: "GH", currency: "GHS", version: 1,
      status: "published", effective_from: Date.current - 1
    )
    [
      [ "timetable", "up_to_200", 200_00 ],
      [ "timetable", "from_201_to_500", 320_00 ],
      [ "academics", "up_to_200", 300_00 ]
    ].each do |key, band, amount|
      @book.prices.create!(solution_key: key, size_band: band, billing_interval: "term", interval_count: 1, unit_amount_minor: amount)
    end
  end

  teardown { Commercial::ImplementationAvailability.clear_test_overrides! }

  test "declared size selects band without requiring imported students" do
    quote = Commercial::Quotation.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(
      solution_keys: %w[timetable],
      billing_interval: "term",
      size_basis: "declared",
      size_value: 250
    ).quote
    assert_equal "from_201_to_500", quote.size_band
    assert_equal 320_00, quote.total_minor
  end

  test "bundle overlap with existing subscription is blocked" do
    account = Commercial::BillingAccounts.ensure!(organisation: @graph[:org_a], school: @graph[:school_a1])
    sub = Commercial::Subscription.create!(billing_account: account, organisation: @graph[:org_a], school: @graph[:school_a1], status: "active", scope_type: "school")
    sub.items.create!(solution_key: "timetable", unit_amount_minor: 200_00, currency: "GHS", billing_interval: "term", quantity: 1, price_snapshot: {})
    Commercial::Bundle.create!(
      code: "test_bundle", name: "Test", status: "published", pricing_mode: "fixed",
      fixed_amount_minor: 400_00, currency: "GHS", solution_keys: %w[timetable academics]
    )

    assert_raises(Commercial::Quotation::Ambiguous) do
      Commercial::Quotation.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(
        solution_keys: %w[timetable academics],
        billing_interval: "term",
        size_basis: "declared",
        size_value: 100,
        bundle_code: "test_bundle"
      )
    end
  end

  test "custom quote band above 1000 is unavailable for automated checkout" do
    assert_raises(Commercial::Quotation::Unavailable) do
      Commercial::Quotation.new(actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1]).call(
        solution_keys: %w[timetable],
        billing_interval: "term",
        size_basis: "declared",
        size_value: 1500
      )
    end
  end
end
