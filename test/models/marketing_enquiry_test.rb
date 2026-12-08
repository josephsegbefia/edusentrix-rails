# frozen_string_literal: true

require "test_helper"

class MarketingEnquiryTest < ActiveSupport::TestCase
  test "requires reachable contact" do
    enquiry = MarketingEnquiry.new(
      kind: "early_access",
      full_name: "Kojo",
      organisation_name: "Ridge School",
      country: "Ghana",
      contact: "hello"
    )
    assert_not enquiry.valid?
    assert_includes enquiry.errors[:contact], "must be a valid email or phone number"
  end

  test "accepts phone contact" do
    enquiry = MarketingEnquiry.new(
      kind: "demo",
      full_name: "Kojo",
      organisation_name: "Ridge School",
      country: "Ghana",
      contact: "+233241234567",
      solution_interest: "Attendance"
    )
    assert enquiry.valid?
  end
end
