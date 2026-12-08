# frozen_string_literal: true

require "test_helper"

class DevLabControllerTest < ActionDispatch::IntegrationTest
  setup do
    @previous = ENV["DEV_LAB_ENABLED"]
  end

  teardown do
    ENV["DEV_LAB_ENABLED"] = @previous
  end

  test "dev lab is unavailable without explicit opt-in" do
    ENV["DEV_LAB_ENABLED"] = "false"
    get "/dev-lab"
    assert_response :not_found
  end

  test "dev lab is unavailable when env var unset" do
    ENV.delete("DEV_LAB_ENABLED")
    get "/dev-lab"
    assert_response :not_found
  end

  test "dev lab overview is available when explicitly enabled in test" do
    ENV["DEV_LAB_ENABLED"] = "true"
    require Rails.root.join("lib/demo/scenario_catalogue")
    require Rails.root.join("lib/demo/seeder")
    require Rails.root.join("lib/demo/validator")
    Demo::Seeder.seed!(verbose: false)

    get "/dev-lab"
    assert_response :success
    assert_match(/Development Lab/, response.body)
    assert_match(/Demo organisations/, response.body)
    assert_match(/demo_key/, response.body)
    assert_no_match(/SECRET_KEY_BASE|otp_code/i, response.body)

    get "/dev-lab/institutions"
    assert_response :success
    assert_match(/Sunrise Education Group/, response.body)
    assert_match(/Oakwood Preparatory School/, response.body)
  end

  test "dev lab sections render when enabled" do
    ENV["DEV_LAB_ENABLED"] = "true"
    %w[
      institutions personas permissions events jobs tasks audit
      notifications storage diagnostics roadmap
    ].each do |section|
      get "/dev-lab/#{section}"
      assert_response :success, "expected success for #{section}"
    end
  end

  test "dev lab allowlisted demo creates durable event" do
    ENV["DEV_LAB_ENABLED"] = "true"
    require Rails.root.join("lib/demo/scenario_catalogue")
    require Rails.root.join("lib/demo/seeder")
    Demo::Seeder.seed!(verbose: false)

    assert_difference -> { OutboxEvent.count }, +1 do
      post "/dev-lab/demo/create_event"
    end
    assert_response :redirect
  end

  test "dev lab rejects unknown demo actions at routing" do
    ENV["DEV_LAB_ENABLED"] = "true"
    post "/dev-lab/demo/drop_all_tables"
    assert_response :not_found
  end


  test "dev lab rejects production and staging environments even with opt-in" do
    ENV["DEV_LAB_ENABLED"] = "true"
    production = ActiveSupport::StringInquirer.new("production")
    staging = ActiveSupport::StringInquirer.new("staging")

    assert DevLab.production_like?(production)
    assert DevLab.production_like?(staging)
    assert_not DevLab.enabled?(env: production)
    assert_not DevLab.enabled?(env: staging)
  end


  test "dev lab requires development or test plus explicit opt-in" do
    ENV["DEV_LAB_ENABLED"] = "true"
    assert DevLab.enabled?(env: ActiveSupport::StringInquirer.new("development"))
    assert DevLab.enabled?(env: ActiveSupport::StringInquirer.new("test"))

    ENV["DEV_LAB_ENABLED"] = "false"
    assert_not DevLab.enabled?(env: ActiveSupport::StringInquirer.new("development"))
  end

  test "dev lab refuses non-local requests even when enabled" do
    ENV["DEV_LAB_ENABLED"] = "true"
    get "/dev-lab", headers: { "REMOTE_ADDR" => "203.0.113.10" }
    assert_response :forbidden
  end

  test "dev lab has no authentication bypass controls" do
    ENV["DEV_LAB_ENABLED"] = "true"
    get "/dev-lab/personas"
    assert_response :success
    assert_no_match(/impersonate|sign in as|become user|bypass authori/i, response.body)
    assert_no_match(/<form[^>]+impersonat/i, response.body)
    assert_match(/canonical Auth::SessionManager/, response.body)
    assert_match(/never an authorization bypass/, response.body)
  end
end


