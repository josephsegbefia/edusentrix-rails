# frozen_string_literal: true

require "test_helper"

class PlatformFoundationControllerTest < ActionDispatch::IntegrationTest
  test "liveness endpoint responds" do
    get rails_health_check_path
    assert_response :success
  end

  test "readiness endpoint reports ready without leaking internals" do
    get readiness_check_path
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal "ready", body["status"]
    assert_equal "ok", body.dig("checks", "primary")
    assert_nil body["database"]
    assert_nil body["password"]
    assert_nil body["database_url"]
  end


  test "api v1 ping is available without tenant data" do
    get "/api/v1/ping"
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal "v1", body["api"]
    assert_equal "ok", body["status"]
    assert body["request_id"].present?
  end

  test "marketing homepage still works" do
    get root_path
    assert_response :success
  end

  test "marketing enquiry still persists without creating institutions" do
    assert_difference -> { MarketingEnquiry.count } => 1 do
      assert_no_difference -> { Organisation.count } do
        assert_no_difference -> { User.count } do
          post marketing_enquiries_path, params: {
            marketing_enquiry: {
              kind: "early_access",
              full_name: "Test Person",
              organisation_name: "Test School",
              country: "Ghana",
              contact: "person@example.com",
              product_interest: "EduSentrix"
            }
          }
        end
      end
    end
    assert_response :redirect
    assert_match %r{/thank-you}, response.redirect_url
  end
end

