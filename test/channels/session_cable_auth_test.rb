# frozen_string_literal: true

require "test_helper"

class SessionCableAuthTest < ActiveSupport::TestCase
  setup do
    @graph = build_org_graph!
    @user = create_user!(name: "Cable User", phone: "+233246000001", phone_verified_at: Time.current)
    @membership = create_membership!(
      user: @user,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: [ "school_owner" ]
    )
    @issue = Auth::SessionManager.create_session!(user: @user, membership: @membership)
  end

  test "cable resolves active session membership" do
    request = ActionDispatch::TestRequest.create
    request.cookie_jar[Auth::SessionManager::COOKIE_NAME] = @issue.raw_token
    identity = Cable::Authenticator.resolve(request)
    assert_equal @user.id, identity.user.id
    assert_equal @membership.id, identity.membership.id
  end

  test "cable drops institutional membership after suspension" do
    @membership.suspend!
    request = ActionDispatch::TestRequest.create
    request.cookie_jar[Auth::SessionManager::COOKIE_NAME] = @issue.raw_token
    identity = Cable::Authenticator.resolve(request)
    assert_equal @user.id, identity.user.id
    assert_nil identity.membership
  end

  test "revoked session cannot authorize cable" do
    Auth::SessionManager.revoke!(@issue.session)
    request = ActionDispatch::TestRequest.create
    request.cookie_jar[Auth::SessionManager::COOKIE_NAME] = @issue.raw_token
    assert_nil Cable::Authenticator.resolve(request)
  end
end
