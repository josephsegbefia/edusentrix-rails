# frozen_string_literal: true

require "test_helper"

class EdusentrixRuntimeTest < ActionDispatch::IntegrationTest
  setup do
    @previous = {
      "EDUSENTRIX_EXTERNAL_DISPATCH" => ENV["EDUSENTRIX_EXTERNAL_DISPATCH"],
      "EDUSENTRIX_SOLID_ON_PRIMARY" => ENV["EDUSENTRIX_SOLID_ON_PRIMARY"],
      "EDUSENTRIX_DEPLOY_ENV" => ENV["EDUSENTRIX_DEPLOY_ENV"],
      "APP_HOST" => ENV["APP_HOST"],
      "DESIGN_STUDIO_ENABLED" => ENV["DESIGN_STUDIO_ENABLED"],
      "DEV_LAB_ENABLED" => ENV["DEV_LAB_ENABLED"]
    }
  end

  teardown do
    @previous.each do |key, value|
      if value.nil?
        ENV.delete(key)
      else
        ENV[key] = value
      end
    end
  end

  test "external dispatch is disabled by default" do
    ENV.delete("EDUSENTRIX_EXTERNAL_DISPATCH")
    assert_not Edusentrix::Runtime.external_dispatch_enabled?
    assert_raises(Edusentrix::ExternalDispatch::DisabledError) do
      Edusentrix::ExternalDispatch.ensure_enabled!("sms")
    end
  end

  test "dev lab and design studio are denied on staging and production" do
    ENV["DEV_LAB_ENABLED"] = "true"
    ENV["DESIGN_STUDIO_ENABLED"] = "true"
    production = ActiveSupport::StringInquirer.new("production")
    staging = ActiveSupport::StringInquirer.new("staging")

    assert_not DevLab.enabled?(env: production)
    assert_not DevLab.enabled?(env: staging)
    assert_not DesignStudio.enabled?(env: production)
    assert_not DesignStudio.enabled?(env: staging)
  end

  test "readiness endpoint reports ready against local postgres" do
    get "/ready"
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal "ready", body["status"]
    assert_equal "ok", body.dig("checks", "primary")
    assert_nil body["password"]
    assert_nil body["database_url"]
  end

  test "staging deploy identity disables public indexing" do
    ENV["EDUSENTRIX_DEPLOY_ENV"] = "staging"
    assert Edusentrix::Runtime.staging?
    assert_not Edusentrix::Runtime.public_indexing?

    get "/"
    assert_response :success
    assert_equal "noindex, nofollow", response.headers["X-Robots-Tag"]
    assert_match(/noindex/, response.body)
  end

  test "production deploy identity allows public indexing flag" do
    ENV["EDUSENTRIX_DEPLOY_ENV"] = "production"
    assert Edusentrix::Runtime.production_deploy?
    assert Edusentrix::Runtime.public_indexing?
  end
end

