# frozen_string_literal: true

require "test_helper"

class Commercial::MoneyTest < ActiveSupport::TestCase
  test "rejects floating point major amounts" do
    assert_raises(ArgumentError) { Commercial::Money.from_major(1.5, currency: "GHS") }
  end

  test "adds and multiplies with exact decimal scaling" do
    a = Commercial::Money.new(200_00, currency: "GHS")
    b = Commercial::Money.new(150_00, currency: "GHS")
    assert_equal 350_00, (a + b).amount_minor
    assert_equal 320_00, (a * BigDecimal("1.6")).amount_minor
  end

  test "rejects currency mismatch" do
    assert_raises(ArgumentError) do
      Commercial::Money.new(100, currency: "GHS") + Commercial::Money.new(100, currency: "USD")
    end
  end
end
