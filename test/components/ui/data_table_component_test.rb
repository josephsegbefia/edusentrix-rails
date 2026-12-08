# frozen_string_literal: true

require "test_helper"

class Ui::DataTableComponentTest < ViewComponent::TestCase
  COLUMNS = [
    { key: :name, label: "Name", sortable: true },
    { key: :balance, label: "Balance", align: :end, numeric: true }
  ].freeze

  ROWS = [
    { id: "1", name: "Ama", balance: 10 },
    { id: "2", name: "Kofi", balance: 20 }
  ].freeze

  test "renders semantic table with rows" do
    render_inline(Ui::DataTableComponent.new(columns: COLUMNS, rows: ROWS))

    assert_selector "table.es-datatable"
    assert_selector "tbody tr", count: 2
    assert_text "Ama"
    assert_text "Kofi"
  end

  test "renders page selection note when selectable with page scope" do
    render_inline(
      Ui::DataTableComponent.new(
        columns: COLUMNS,
        rows: ROWS,
        selectable: true,
        selection_scope: :page,
        bulk_actions: [{ key: "export", label: "Export" }]
      )
    )

    assert_selector "[data-controller='data-table']"
    assert_text "this page only"
    assert_selector "input[data-data-table-target='selectAll']"
    assert_selector "input[data-data-table-target='rowSelect']", count: 2
    assert_selector ".es-datatable__bulk[hidden]", visible: :all
  end

  test "renders empty state when no rows" do
    render_inline(Ui::DataTableComponent.new(columns: COLUMNS, rows: [], empty_title: "Nothing here"))

    assert_selector ".es-empty__title", text: "Nothing here"
  end

  test "renders loading spinner" do
    render_inline(Ui::DataTableComponent.new(columns: COLUMNS, rows: [], loading: true))

    assert_selector ".es-datatable__loading .es-spinner"
  end
end