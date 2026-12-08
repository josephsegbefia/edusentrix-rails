# frozen_string_literal: true

require "test_helper"

# Documents zoned datetime expectations using ActiveSupport::TimeZone (no app hardcode).
class ZonedDatetimeContractTest < ActiveSupport::TestCase
  test "America/New_York spring forward maps skipped local hour forward" do
    zone = ActiveSupport::TimeZone["America/New_York"]
    # 2024-03-10 02:30 local does not exist (clocks jump 02:00 → 03:00).
    shifted = zone.local(2024, 3, 10, 2, 30, 0)
    assert_equal "2024-03-10 03:30:00 -0400", shifted.to_s
    assert_equal Time.utc(2024, 3, 10, 7, 30, 0), shifted.utc

    exists = zone.local(2024, 3, 10, 3, 30, 0)
    assert_equal shifted.utc, exists.utc
  end

  test "caller-supplied zone converts civil date and wall time to UTC instant" do
    zone = ActiveSupport::TimeZone["America/New_York"]
    local = zone.local(2024, 1, 15, 9, 0, 0)
    assert_equal Time.utc(2024, 1, 15, 14, 0, 0), local.utc
    assert_equal "2024-01-15", local.to_date.iso8601
  end
end