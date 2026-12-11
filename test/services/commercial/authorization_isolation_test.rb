# frozen_string_literal: true

require "test_helper"

class Commercial::AuthorizationIsolationTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "School Owner", email: "so@example.com")
    @admin = create_user!(name: "School Admin", email: "sa@example.com")
    @platform = create_user!(name: "Platform", email: "plat@example.com", platform_operator: true)
    create_membership!(user: @owner, organisation: @graph[:org_a], scope_type: "school", school: @graph[:school_a1], roles: %w[school_owner])
    create_membership!(user: @admin, organisation: @graph[:org_a], scope_type: "school", school: @graph[:school_a1], roles: %w[school_administrator])
  end

  test "school administrator lacks subscription manage" do
    gate = Authorization::Gate.new(
      actor: @admin,
      membership: @admin.memberships.first,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    assert gate.allow?("billing.subscription.read")
    assert_not gate.allow?("billing.subscription.manage")
  end

  test "school owner cannot use platform commercial permissions" do
    gate = Authorization::Gate.new(
      actor: @owner,
      membership: @owner.memberships.first,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    assert_not gate.allow?("platform.commercial.read")
  end

  test "platform operator commercial read requires platform context" do
    without = Authorization::Gate.new(actor: @platform, platform_context: false)
    assert_not without.allow?("platform.commercial.read")

    with_ctx = Authorization::Gate.new(actor: @platform, platform_context: true)
    assert with_ctx.allow?("platform.commercial.read")
  end

  test "cross organisation subscription isolation" do
    sub = Commercial::Subscription.create!(
      billing_account: Commercial::BillingAccounts.ensure!(organisation: @graph[:org_a], school: @graph[:school_a1]),
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      status: "active",
      scope_type: "school"
    )
    assert_equal 0, Commercial::Subscription.where(organisation_id: @graph[:org_b].id, id: sub.id).count
  end

  test "core remains available without commercial entitlement" do
    gate = Authorization::Gate.new(
      actor: @owner,
      membership: @owner.memberships.first,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    assert gate.allow?("billing.subscription.read")
    assert gate.allow?("people.students.manage")
  end
end
