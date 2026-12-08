# frozen_string_literal: true

require "test_helper"

module Marketing
  class SolutionsControllerTest < ActionDispatch::IntegrationTest
    test "solutions index renders all six solutions" do
      get solutions_path
      assert_response :success
      assert_select "h1", /next chapter/
      Marketing::SolutionCatalogue.slugs.each do |slug|
        assert_select "a[href=?]", solution_path(slug)
      end
      assert_select "img[src*='finance']"
      assert_match(/noindex/, response.body) unless Rails.env.production?
    end

    test "each solution page renders catalogue content and conversion links" do
      Marketing::SolutionCatalogue.all.each do |solution|
        get solution_path(solution.slug)
        assert_response :success, "expected #{solution.slug} to render"
        assert_select "h1", text: /#{Regexp.escape(solution.headline.split(".").first)}/
        assert_select "title", text: /#{Regexp.escape(solution.seo_title.split("—").first.strip)}/i
        assert_select "a[href=?]", get_started_path(solution: solution.name)
        assert_select "a[href=?]", request_demo_path(solution: solution.name)
        assert_select "img[src*='#{solution.illustration}']"
        assert_select "details.es-mkt-faq__item", minimum: 6
        assert_select ".es-mkt-demo"
      end
    end

    test "unknown solution slug is not routed" do
      get "/solutions/not-a-real-solution"
      assert_response :not_found
    end

    test "homepage and header expose dedicated solution links" do
      get root_path
      assert_response :success
      assert_select "a[href=?]", solutions_path
      assert_select "a[href=?]", solution_path("finance")
      assert_select "a[href=?]", solution_path("attendance")
    end

    test "solution enquiry preselect accepts slug or name" do
      get get_started_path(solution: "finance")
      assert_response :success
      assert_select "option[value=Finance][selected]"

      get request_demo_path(solution: "Timetable")
      assert_response :success
      assert_select "option[value=Timetable][selected]"
    end
  end
end
