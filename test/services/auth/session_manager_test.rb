# frozen_string_literal: true

require "test_helper"

module Auth
  class SessionManagerTest < ActiveSupport::TestCase
    setup do
      @graph = build_org_graph!
      @user = create_user!(name: "Session Owner", phone: "+233241000001", phone_verified_at: Time.current)
      @membership = create_membership!(user: @user, organisation: @graph[:org_a], scope_type: "school", school: @graph[:school_a1], roles: [ "school_owner" ])
    end

    test "creates revocable session and rejects after revoke" do
      issue = SessionManager.create_session!(user: @user, membership: @membership)
      assert SessionManager.find_active_by_raw_token(issue.raw_token)

      SessionManager.revoke!(issue.session)
      assert_nil SessionManager.find_active_by_raw_token(issue.raw_token)
    end

    test "rotation revokes prior sessions" do
      first = SessionManager.create_session!(user: @user, membership: @membership)
      second = SessionManager.create_session!(user: @user, membership: @membership)
      assert_nil SessionManager.find_active_by_raw_token(first.raw_token)
      assert SessionManager.find_active_by_raw_token(second.raw_token)
    end

    test "inactive membership is stripped from current and cable identity" do
      issue = SessionManager.create_session!(user: @user, membership: @membership)
      @membership.suspend!
      identity = SessionManager.resolve_identity(issue.raw_token)
      assert_equal @user.id, identity.user.id
      assert_nil identity.membership
    end

    test "switch membership rejects foreign membership" do
      other = create_user!(name: "Other", phone: "+233241000002", phone_verified_at: Time.current)
      foreign = create_membership!(user: other, organisation: @graph[:org_b], scope_type: "school", school: @graph[:school_b1], roles: [ "teacher" ])
      issue = SessionManager.create_session!(user: @user, membership: @membership)

      assert_raises(ArgumentError) do
        SessionManager.switch_membership!(session: issue.session, membership: foreign)
      end
    end

    test "inactive user cannot authorize via session" do
      issue = SessionManager.create_session!(user: @user, membership: @membership)
      @user.update!(status: "suspended")
      assert_nil SessionManager.resolve_identity(issue.raw_token)
    end
  end
end
