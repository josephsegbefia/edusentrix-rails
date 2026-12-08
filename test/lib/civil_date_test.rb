# frozen_string_literal: true

require "test_helper"

# Server-side mirror of es/date_utils civil YYYY-MM-DD contract.
class CivilDateTest < ActiveSupport::TestCase
  test "parses valid ISO civil dates" do
    assert_equal Date.new(2024, 2, 29), CivilDate.parse("2024-02-29")
    assert_equal Date.new(2024, 12, 31), CivilDate.parse("2024-12-31")
  end

  test "rejects impossible civil dates" do
    assert_raises(ArgumentError) { CivilDate.parse("2024-02-30") }
    assert_raises(ArgumentError) { CivilDate.parse("2023-02-29") }
    assert_raises(ArgumentError) { CivilDate.parse("24-02-29") }
    assert_raises(ArgumentError) { CivilDate.parse("not-a-date") }
  end

  test "round-trips without timezone shifting" do
    date = CivilDate.parse("2024-06-15")
    assert_equal "2024-06-15", date.iso8601
    assert_equal 2024, date.year
    assert_equal 6, date.month
    assert_equal 15, date.day
  end
end