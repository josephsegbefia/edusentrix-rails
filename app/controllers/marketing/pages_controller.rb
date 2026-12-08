# frozen_string_literal: true

module Marketing
  class PagesController < ApplicationController
    layout "marketing"

    def home
    end

    def get_started
      @enquiry = MarketingEnquiry.new(
        kind: "early_access",
        solution_interest: preselected_solution
      )
    end

    def request_demo
      @enquiry = MarketingEnquiry.new(
        kind: "demo",
        solution_interest: preselected_solution
      )
    end

    private

    def preselected_solution
      value = params[:solution].to_s.strip
      return if value.blank?

      MarketingEnquiry::SOLUTIONS.find { |s| s.casecmp?(value) || s.downcase == value.downcase } ||
        MarketingEnquiry::SOLUTIONS.find { |s| s.downcase.include?(value.downcase) }
    end
  end
end
