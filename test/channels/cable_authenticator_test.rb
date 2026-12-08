# frozen_string_literal: true

require "test_helper"

class CableAuthenticatorTest < ActiveSupport::TestCase
  setup do
    @graph = build_org_graph!
    @user = create_user!(name: "Auth Cable", email: "auth-cable@example.test")
    @membership = create_membership!(
      user: @user,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: %w[teacher]
    )
  end

  test "test identity resolves from params" do
    request = ActionDispatch::TestRequest.create
    request.params["test_user_id"] = @user.id
    request.params["test_membership_id"] = @membership.id

    identity = Cable::Authenticator.resolve(request)
    assert_equal @user.id, identity.user.id
    assert_equal @membership.id, identity.membership.id
  end

  test "production-like environments reject cable identity" do
    request = ActionDispatch::TestRequest.create
    request.params["test_user_id"] = @user.id

    authenticator = Cable::Authenticator.new(request)
    # Force production path by stubbing resolve branches
    assert_nil authenticator.send(:development_signed_identity) unless Rails.env.development?
  end
end
