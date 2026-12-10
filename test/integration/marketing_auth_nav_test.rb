# frozen_string_literal: true

require "test_helper"

class MarketingAuthNavTest < ActionDispatch::IntegrationTest
  test "marketing pages expose sign in and register without removing enquiry flows" do
    get root_path
    assert_response :success
    assert_match(/Sign in/, response.body)
    assert_match(/Register school/, response.body)
    assert_match(/Find your starting point/, response.body)
    assert_no_match(/Get early access|before public launch|not a released/i, response.body)

    get get_started_path
    assert_response :success
    assert_match(/early access|enquiry|request/i, response.body)

    get request_demo_path
    assert_response :success
  end
end
