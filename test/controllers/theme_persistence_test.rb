# frozen_string_literal: true

require "test_helper"

class ThemePersistenceTest < ActionDispatch::IntegrationTest
  test "design studio includes theme controller and boot script hooks" do
    get design_studio_url
    assert_response :success
    assert_match(/data-controller="theme"/, response.body)
    assert_match(/edusentrix-theme/, response.body)
    assert_match(/theme-select/, response.body)
  end

  test "design studio remains disabled when production flag off" do
    previous = ENV["DESIGN_STUDIO_ENABLED"]
    ENV["DESIGN_STUDIO_ENABLED"] = "false"
    get design_studio_url
    assert_response :not_found
  ensure
    ENV["DESIGN_STUDIO_ENABLED"] = previous
  end
end
