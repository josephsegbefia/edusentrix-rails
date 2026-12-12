# frozen_string_literal: true

require "test_helper"

class Scheduling::AnswerValidatorTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @org = @graph[:org_a]
    @validator = Scheduling::AnswerValidator.new(school: @school)
  end

  test "rejects closing before opening" do
    findings = @validator.validate("q.opens_closes", { "opens_at" => "06:30", "closes_at" => "06:00" })
    assert findings.any?(&:error?)
    assert_equal "invalid_window_order", findings.first.code
    assert_match(/end time must be later|close after it opens/i, findings.first.message)
  end

  test "rejects equal opening and closing" do
    findings = @validator.validate("q.opens_closes", { "opens_at" => "06:30", "closes_at" => "06:30" })
    assert_equal "zero_duration_window", findings.first.code
  end

  test "accepts valid same-day window" do
    findings = @validator.validate("q.opens_closes", { "opens_at" => "06:30", "closes_at" => "16:00" })
    assert_empty findings
    assert @validator.valid_window?("06:30", "16:00")
  end

  test "scope requires explicit levels or all_levels" do
    EducationLevel.create!(organisation: @org, school: @school, country_code: "GH", key: "p1-av", name: "Primary 1", band: "primary", position: 1, status: "active")
    EducationLevel.create!(organisation: @org, school: @school, country_code: "GH", key: "p2-av", name: "Primary 2", band: "primary", position: 2, status: "active")

    findings = @validator.validate("q.scope", { "education_level_ids" => [], "all_levels" => false })
    assert findings.any?(&:error?)

    findings = @validator.validate("q.scope", { "education_level_ids" => [], "all_levels" => true })
    assert_empty findings
  end
end
