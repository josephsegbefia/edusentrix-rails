# frozen_string_literal: true

module Marketing
  class PagesController < ApplicationController
    layout "marketing"

    def home
    end

    def for_schools
    end

    def about
    end

    def get_started
      @enquiry = MarketingEnquiry.new(
        kind: "early_access",
        solution_interest: preselected_solution,
        product_interest: preselected_product
      )
    end

    def request_demo
      @enquiry = MarketingEnquiry.new(
        kind: "demo",
        solution_interest: preselected_solution,
        product_interest: preselected_product
      )
    end

    private

    def preselected_solution
      value = params[:solution].to_s.strip
      return if value.blank?

      Marketing::SolutionCatalogue.enquiry_name_for(value) ||
        MarketingEnquiry::SOLUTIONS.find { |s| s.casecmp?(value) } ||
        MarketingEnquiry::SOLUTIONS.find { |s| s.downcase.include?(value.downcase) }
    end

    def preselected_product
      value = params[:product].to_s.strip
      return if value.blank?

      Marketing::ProductCatalogue.enquiry_name_for(value) ||
        MarketingEnquiry::PRODUCTS.find { |p| p.casecmp?(value) } ||
        MarketingEnquiry::PRODUCTS.find { |p| p.downcase.include?(value.downcase) }
    end
  end
end
