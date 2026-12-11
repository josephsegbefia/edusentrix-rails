# frozen_string_literal: true

require "test_helper"

class Commercial::DraftLoaderTest < ActiveSupport::TestCase
  test "ghana draft loads unpublished" do
    book = Commercial::DraftPriceBookLoader.load_ghana_draft!
    assert_equal "draft", book.status
    assert book.prices.exists?(solution_key: "timetable", unit_amount_minor: 200_00)
    assert Commercial::Bundle.find_by(code: "essential_school").status == "draft"
    assert_equal 0, Commercial::PriceBook.published.where(code: book.code).count
  end
end
