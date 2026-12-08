# frozen_string_literal: true

require "test_helper"

module Marketing
  class EnquiriesControllerTest < ActionDispatch::IntegrationTest
    test "creates early access enquiry and confirms only after persistence" do
      assert_difference -> { MarketingEnquiry.count }, 1 do
        post marketing_enquiries_path, params: {
          marketing_enquiry: {
            kind: "early_access",
            full_name: "Ama Mensah",
            organisation_name: "Sunrise Academy",
            country: "Ghana",
            contact: "ama@example.com",
            solution_interest: "Finance"
          }
        }
      end
      assert_redirected_to thank_you_path(kind: "early_access")
      follow_redirect!
      assert_select "h1", /Thank you/
      assert_match(/early-access interest has been received/i, response.body)
    end

    test "direct thank you visit is not a confirmation" do
      get thank_you_path(kind: "early_access")
      assert_response :success
      assert_select "h1", /right place/
      assert_no_match(/has been received/i, response.body)
    end

    test "rejects invalid enquiry without creating a record" do
      assert_no_difference -> { MarketingEnquiry.count } do
        post marketing_enquiries_path, params: {
          marketing_enquiry: {
            kind: "demo",
            full_name: "",
            organisation_name: "Test School",
            country: "Kenya",
            contact: "not-valid",
            solution_interest: "Timetable"
          }
        }
      end
      assert_response :unprocessable_entity
    end

    test "honeypot submissions do not persist or confirm receipt" do
      assert_no_difference -> { MarketingEnquiry.count } do
        post marketing_enquiries_path, params: {
          marketing_enquiry: {
            kind: "demo",
            full_name: "Bot",
            organisation_name: "Spam School",
            country: "Ghana",
            contact: "bot@example.com",
            website: "http://spam.test"
          }
        }
      end
      assert_redirected_to root_path
    end

    test "get started can preselect solution interest" do
      get get_started_path(solution: "Finance")
      assert_response :success
      assert_select "option[value=Finance][selected]"
    end

    test "creates enquiry with product interest while preserving solution interest" do
      assert_difference -> { MarketingEnquiry.count }, 1 do
        post marketing_enquiries_path, params: {
          marketing_enquiry: {
            kind: "demo",
            full_name: "Kojo Asante",
            organisation_name: "Harbour Primary",
            country: "Ghana",
            contact: "kojo@example.com",
            product_interest: "EduSentrix Learn",
            solution_interest: "Academics"
          }
        }
      end
      enquiry = MarketingEnquiry.order(:id).last
      assert_equal "EduSentrix Learn", enquiry.product_interest
      assert_equal "Academics", enquiry.solution_interest
      assert_redirected_to thank_you_path(kind: "demo")
    end
  end
end

