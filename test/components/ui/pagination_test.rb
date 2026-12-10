# frozen_string_literal: true

require "test_helper"

class Ui::PaginationTest < ViewComponent::TestCase
  def pagination(page:, count:)
    Ui::PaginationComponent.new(page: page, per_page: 24, total_count: count, item_label: "students",
      url: ->(number) { "/directory?#{ { q: "Ama Mensah", view: "table", page: number }.to_query}" })
  end

  test "first and final pages show exact ranges and disabled boundaries" do
    render_inline(pagination(page: 1, count: 49))
    assert_selector ".es-pagination__summary", text: "Showing 1–24 of 49 students"
    assert_selector '[aria-current="page"]', text: "1"
    assert_selector '[aria-disabled="true"][aria-label="Previous page"]'
    assert_selector 'a[rel="next"][href="/directory?page=2&q=Ama+Mensah&view=table"]'

    render_inline(pagination(page: 3, count: 49))
    assert_selector ".es-pagination__summary", text: "49–49 of 49 students"
    assert_selector '[aria-disabled="true"][aria-label="Next page"]'
    assert_selector 'a[rel="prev"]'
    assert_no_selector 'a[rel="next"]'
  end

  test "large directories keep a bounded page window and direct endpoints" do
    render_inline(pagination(page: 500, count: 24_000))
    assert_selector ".es-pagination__pages li", maximum: 7
    assert_selector 'a[aria-label="Go to page 1"]'
    assert_selector 'a[aria-label="Go to page 1000"]'
    assert_selector '[aria-current="page"]', text: "500"
    assert_selector ".es-pagination__gap", count: 2
  end

  test "empty and stale page requests never produce invalid ranges or links" do
    render_inline(pagination(page: -3, count: 0))
    assert_selector ".es-pagination__summary", text: "0–0 of 0 students"
    assert_no_selector "a"
    render_inline(pagination(page: 999_999, count: 49))
    assert_selector '[aria-current="page"]', text: "3"
    assert_selector ".es-pagination__summary", text: "49–49 of 49 students"
    assert_no_selector 'a[href*="999999"]'
  end
end
