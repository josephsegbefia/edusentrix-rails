# frozen_string_literal: true

require "test_helper"

class TenantContextIsolationTest < ActiveSupport::TestCase
  setup do
    @graph = build_org_graph!
    @user_a = create_user!(name: "Ctx A", email: "ctx-a@example.com", phone: "+233201000111")
    @user_b = create_user!(name: "Ctx B", email: "ctx-b@example.com", phone: "+234801000111")
    @membership_a = create_membership!(
      user: @user_a, organisation: @graph[:org_a], scope_type: "school",
      school: @graph[:school_a1], roles: %w[school_administrator]
    )
    @membership_b = create_membership!(
      user: @user_b, organisation: @graph[:org_b], scope_type: "school",
      school: @graph[:school_b1], roles: %w[school_administrator]
    )
  end

  test "sequential context switches do not leak previous tenant" do
    Current.establish!(actor: @user_a, membership: @membership_a, organisation: @graph[:org_a], school: @graph[:school_a1])
    assert_equal @graph[:org_a].id, Current.organisation.id

    Current.reset
    assert_nil Current.organisation

    Current.establish!(actor: @user_b, membership: @membership_b, organisation: @graph[:org_b], school: @graph[:school_b1])
    assert_equal @graph[:org_b].id, Current.organisation.id
    assert_not_equal @graph[:org_a].id, Current.organisation.id
  end

  test "concurrent threads keep isolated Current attributes" do
    errors = []
    threads = [
      Thread.new do
        Current.establish!(actor: @user_a, membership: @membership_a, organisation: @graph[:org_a], school: @graph[:school_a1])
        sleep 0.05
        errors << "A leaked" unless Current.organisation&.id == @graph[:org_a].id
      ensure
        Current.reset
      end,
      Thread.new do
        Current.establish!(actor: @user_b, membership: @membership_b, organisation: @graph[:org_b], school: @graph[:school_b1])
        sleep 0.05
        errors << "B leaked" unless Current.organisation&.id == @graph[:org_b].id
      ensure
        Current.reset
      end
    ]
    threads.each(&:join)
    assert_empty errors
  end
end
