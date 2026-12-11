# frozen_string_literal: true

require "test_helper"

module Exports
  class SafeCsvTest < ActiveSupport::TestCase
    test "prefixes formula injection markers in user-controlled cells" do
      row = SafeCsv.row([ "=1+1", "+233", "-value", "@mention", "\tsecret", "normal name" ])

      assert_equal "'=1+1", row[0]
      assert_equal "'+233", row[1]
      assert_equal "'-value", row[2]
      assert_equal "'@mention", row[3]
      assert_equal "'\tsecret", row[4]
      assert_equal "normal name", row[5]
    end
  end
end