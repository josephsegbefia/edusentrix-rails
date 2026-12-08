# frozen_string_literal: true

require "test_helper"

module Marketing
  class PagesControllerTest < ActionDispatch::IntegrationTest
    test "homepage renders hero and key sections" do
      get root_path
      assert_response :success
      assert_select "h1", /Running your school/
      assert_select "#solutions"
      assert_select "#for-schools"
      assert_select "#showcase"
      assert_select "#products"
      assert_select "#faq"
      assert_select "a[href=?]", get_started_path
      assert_select "a[href=?]", request_demo_path
      assert_select "img[alt*='school community']"
      assert_match(/noindex/, response.body) unless Rails.env.production?
      assert_no_match(/Isolated V2|planning honesty|Sign in soon/i, response.body)
    end

    test "get started page renders enquiry form" do
      get get_started_path
      assert_response :success
      assert_select "form[action=?]", marketing_enquiries_path
      assert_select "input[name='marketing_enquiry[full_name]']"
    end

    test "request demo page renders enquiry form" do
      get request_demo_path
      assert_response :success
      assert_select "h1", /Request a demo/
      assert_select "form[action=?]", marketing_enquiries_path
    end
  end
end
