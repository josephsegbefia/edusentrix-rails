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
      assert_select "a[href=?]", solutions_path
      assert_select "img[alt*='school community']"
      assert_select "img[src*='faq-conversation']"
      assert_select ".es-mkt-faq__item", 8
      assert_match(/Start small/, response.body)
      assert_match(/Education, beautifully connected/, response.body)
      assert_match(/We.?ve got you/, response.body)
      assert_match(/noindex/, response.body) unless Rails.env.production?
      assert_no_match(/Isolated V2|planning honesty|Sign in soon/i, response.body)
    end

    test "homepage preserves all marketing illustrations" do
      get root_path
      assert_response :success
      %w[
        hero-community leadership finance timetable academics connect admissions attendance
        konect learn getting-started cta-community faq-conversation
      ].each do |asset|
        assert_match(%r{marketing/illustrations/#{asset}}, response.body, "missing illustration #{asset}")
      end
    end

    test "faq remains usable without javascript semantics" do
      get root_path
      assert_response :success
      assert_select "details.es-mkt-faq__item summary", minimum: 8
      assert_select "details.es-mkt-faq__item[open] summary", text: /What is EduSentrix/
      assert_select "a[href=?]", request_demo_path, text: /Talk to us/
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
