# frozen_string_literal: true

require "test_helper"

module Marketing
  class ProductsControllerTest < ActionDispatch::IntegrationTest
    test "products index lists all three products" do
      get products_path
      assert_response :success
      assert_select "h1", /beautifully connected/
      Marketing::ProductCatalogue.slugs.each do |slug|
        assert_select "a[href=?]", product_path(slug)
      end
    end

    test "each product page renders and links conversion with product interest" do
      Marketing::ProductCatalogue.all.each do |product|
        get product_path(product.slug)
        assert_response :success, product.slug
        assert_select "h1", text: /#{Regexp.escape(product.headline.split(".").first)}/
        assert_select "a[href=?]", get_started_path(product: product.enquiry_name)
        assert_select "details.es-mkt-faq__item", minimum: 4
        assert_select "img[src*='#{product.illustration}']"
      end
    end

    test "unknown product slug is not routed" do
      get "/products/not-real"
      assert_response :not_found
    end

    test "for schools and about pages render" do
      get for_schools_path
      assert_response :success
      assert_select "h1", /Every school is different/

      get about_path
      assert_response :success
      assert_select "h1", /Better tools/
      assert_match(/Appsentrix/, response.body)
      assert_no_match(/\bCEO\b|headquarters|our team of|joined as founder/i, response.body)
    end

    test "homepage ecosystem links to product pages and preserves illustrations" do
      get root_path
      assert_response :success
      assert_select "a[href=?]", product_path("edusentrix")
      assert_select "a[href=?]", product_path("konect")
      assert_select "a[href=?]", product_path("learn")
      assert_select "a[href=?]", for_schools_path
      assert_select "a[href=?]", about_path
      assert_select "a[href=?]", products_path
      %w[getting-started konect learn hero-community faq-conversation].each do |asset|
        assert_match(%r{marketing/illustrations/#{asset}}, response.body, asset)
      end
    end

    test "product enquiry preselect works without breaking solution interest" do
      get get_started_path(product: "konect", solution: "finance")
      assert_response :success
      assert_select "option[value=Konect][selected]"
      assert_select "option[value=Finance][selected]"
    end
  end
end
