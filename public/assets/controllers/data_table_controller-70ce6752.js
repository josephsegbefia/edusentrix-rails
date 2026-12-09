import { Controller } from "@hotwired/stimulus"
import { announce } from "es/announce"

export default class extends Controller {
  static targets = ["selectAll", "rowSelect", "bulkBar", "selectedCount", "columnToggle", "column"]

  static values = {
    turboFrame: String,
    selectionScope: { type: String, default: "none" },
  }

  connect() {
    this.syncSelectionUi()
  }

  toggleSelectAll(event) {
    const checked = event.target.checked
    this.rowSelectTargets.forEach((checkbox) => {
      checkbox.checked = checked
      this.#setRowSelected(checkbox, checked)
    })
    this.syncSelectionUi()
    if (this.selectionScopeValue === "page") {
      announce(checked ? "All rows on this page selected" : "Page selection cleared")
    }
  }

  toggleRow(event) {
    this.#setRowSelected(event.target, event.target.checked)
    this.syncSelectionUi()
  }

  syncSelectionUi() {
    const boxes = this.rowSelectTargets
    const checked = boxes.filter((box) => box.checked)
    const count = checked.length

    if (this.hasBulkBarTarget) {
      this.bulkBarTarget.hidden = count === 0
    }
    if (this.hasSelectedCountTarget) {
      this.selectedCountTarget.textContent = String(count)
    }
    if (this.hasSelectAllTarget && boxes.length > 0) {
      const all = count === boxes.length
      const some = count > 0 && !all
      this.selectAllTarget.checked = all
      this.selectAllTarget.indeterminate = some
    }
  }

  toggleColumn(event) {
    const key = event.target.dataset.columnKey
    const visible = event.target.checked
    this.columnTargets
      .filter((el) => el.dataset.columnKey === key)
      .forEach((el) => {
        el.hidden = !visible
      })
    announce(visible ? "Column shown" : "Column hidden")
  }

  stopPropagation(event) {
    event.stopPropagation()
  }

  runBulkAction(event) {
    const key = event.target.dataset.bulkAction
  }

  #setRowSelected(checkbox, selected) {
    const row = checkbox.closest("tr")
    if (row) row.classList.toggle("is-selected", selected)
  }
}