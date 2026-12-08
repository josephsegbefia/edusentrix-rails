# frozen_string_literal: true

require "test_helper"
require "json"
require Rails.root.join("lib/design_tokens/generator")

class DarkModeTokensTest < ActiveSupport::TestCase
  setup do
    @tokens = JSON.parse(Rails.root.join("design_tokens/tokens.json").read)
    @css = DesignTokens::Generator::CSS_OUT.read
  end

  test "canonical primary brand primitive remains 6D28D9" do
    assert_equal "#6D28D9", @tokens.dig("primitive", "color", "violet", "600")
  end

  test "light canvas porcelain is preserved" do
    assert_equal "{primitive.color.ink.50}", @tokens.dig("semantic", "light", "color-bg-canvas")
    assert_includes @css.downcase, "#f8f7fc"
  end

  test "dark canvas uses violet midnight not pure black" do
    assert_equal "#100E18", @tokens.dig("semantic", "dark", "color-bg-canvas")
    refute_equal "#000000", @tokens.dig("semantic", "dark", "color-bg-canvas")
    assert_includes @css.downcase, "#100e18"
  end

  test "dark hierarchy tokens are present" do
    dark = @tokens.fetch("semantic").fetch("dark")
    assert_equal "#15111F", dark.fetch("color-bg-sidebar")
    assert_equal "#1C1728", dark.fetch("color-bg-surface")
    assert_equal "#251E33", dark.fetch("color-bg-elevated")
    assert_equal "#2E2540", dark.fetch("color-bg-hover")
    assert_includes @css.downcase, "#15111f"
  end

  test "dark primary action uses refined violet while brand primitive stays" do
    assert_equal "#7C3AED", @tokens.dig("semantic", "dark", "color-bg-brand")
    assert_equal "#6D28D9", @tokens.dig("primitive", "color", "violet", "600")
  end

  test "generated tokens have no drift" do
    refute DesignTokens::Generator.drift?
  end
end
