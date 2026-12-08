# frozen_string_literal: true

require "test_helper"

class MoneyContractTest < ActiveSupport::TestCase
  test "GHS uses 2 fraction digits" do
    assert_equal 2, MoneyContract.fraction_digits("GHS")
  end

  test "JPY uses 0 fraction digits" do
    assert_equal 0, MoneyContract.fraction_digits("JPY")
  end

  test "KWD uses 3 fraction digits" do
    assert_equal 3, MoneyContract.fraction_digits("KWD")
  end

  test "unknown currencies default to 2 fraction digits" do
    assert_equal 2, MoneyContract.fraction_digits("USD")
  end
end