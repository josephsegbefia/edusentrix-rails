# frozen_string_literal: true

require "test_helper"

class DevLabPersonaSessionTest < ActionDispatch::IntegrationTest
  setup do
    @previous = ENV["DEV_LAB_ENABLED"]
    ENV["DEV_LAB_ENABLED"] = "true"
    require Rails.root.join("lib/demo/scenario_catalogue")
    require Rails.root.join("lib/demo/seeder")
    Demo::Seeder.seed!(verbose: false)
    @membership = Membership.where.not(demo_key: nil).active.includes(:user).first
  end

  teardown do
    ENV["DEV_LAB_ENABLED"] = @previous
  end

  test "persona session uses canonical session manager" do
    skip "No demo membership seeded" unless @membership

    post dev_lab_persona_sessions_path, params: { membership_id: @membership.id }
    assert_redirected_to workspace_path
    follow_redirect!
    assert_response :success
    assert_match(@membership.user.display_name, response.body)
  end

  test "persona routes unavailable when disabled" do
    ENV["DEV_LAB_ENABLED"] = "false"
    post "/dev-lab/persona-sessions", params: { membership_id: "x" }
    assert_response :not_found
  end
end
