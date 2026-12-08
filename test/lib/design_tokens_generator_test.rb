# frozen_string_literal: true

require "test_helper"
require Rails.root.join("lib/design_tokens/generator")

class DesignTokensGeneratorTest < ActiveSupport::TestCase
  test "generated tokens have no drift" do
    refute DesignTokens::Generator.drift?, "run bin/rails design_tokens:generate"
  end

  test "css contains brand violet" do
    css = DesignTokens::Generator::CSS_OUT.read
    assert_includes css, "#6D28D9"
    assert_includes css, "html.dark"
  end
end
