# frozen_string_literal: true

require "test_helper"

class DesignStudioSecurityTest < ActionDispatch::IntegrationTest
  test "path-traversal section tokens are not routed to arbitrary templates" do
    # Slashes/dots are rejected by routing before the controller — fail closed.
    get "/design-studio/../../../etc/passwd"
    assert_includes [ 404, 400 ], response.status
  end

  test "section allowlist rejects arbitrary template selection" do
    get design_studio_section_url("components")
    assert_response :success

    get design_studio_section_url("not-a-real-section")
    assert_response :success
    assert_match(/Modern Violet foundation|Overview/i, response.body)
    assert_no_match(/not-a-real-section/, response.body)
  end


  test "section partials are drawn only from the static allowlist" do
    DesignStudioController::SECTIONS.each do |item|
      assert DesignStudioController::SECTION_PARTIALS.key?(item[:id]),
             "missing allowlisted partial for #{item[:id]}"
    end

    DesignStudioController::SECTION_PARTIALS.each_value do |partial|
      assert partial.start_with?("design_studio/sections/"), partial
      assert_no_match(/\.\.|%2e|params/i, partial)
    end
  end
end
