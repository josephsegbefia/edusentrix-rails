# frozen_string_literal: true

require "test_helper"

class DesignStudioControllerTest < ActionDispatch::IntegrationTest
  test "design studio overview is available when enabled" do
    get design_studio_url
    assert_response :success
    assert_match(/Modern Violet foundation/, response.body)
    assert_match(/EduSentrix/, response.body)
  end

  test "design studio section pages render" do
    %w[foundations typography icons components playground coming-soon].each do |section|
      get design_studio_section_url(section)
      assert_response :success, "expected success for #{section}"
    end
  end

  test "design studio is unavailable when explicitly disabled" do
    previous = ENV["DESIGN_STUDIO_ENABLED"]
    ENV["DESIGN_STUDIO_ENABLED"] = "false"
    get design_studio_url
    assert_response :not_found
  ensure
    ENV["DESIGN_STUDIO_ENABLED"] = previous
  end
end

