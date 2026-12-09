import { Controller } from "@hotwired/stimulus"

// Shared directory chrome: filters panel toggle + "/" focus search.
export default class extends Controller {
  static targets = ["panel", "search", "filtersToggle"]
  static values = { open: { type: Boolean, default: false } }

  connect() {
    this.syncPanel()
    this.boundKeydown = this.onKeydown.bind(this)
    document.addEventListener("keydown", this.boundKeydown)
  }

  disconnect() {
    document.removeEventListener("keydown", this.boundKeydown)
  }

  toggleFilters(event) {
    event.preventDefault()
    this.openValue = !this.openValue
    this.syncPanel()
  }

  syncPanel() {
    if (!this.hasPanelTarget) return

    this.panelTarget.hidden = !this.openValue
    this.panelTarget.classList.toggle("is-open", this.openValue)
    if (this.hasFiltersToggleTarget) {
      this.filtersToggleTarget.setAttribute("aria-expanded", this.openValue ? "true" : "false")
      this.filtersToggleTarget.classList.toggle("is-active", this.openValue)
    }
  }

  onKeydown(event) {
    if (event.key !== "/" || event.metaKey || event.ctrlKey || event.altKey) return
    const tag = event.target?.tagName
    if (tag === "INPUT" || tag === "TEXTAREA" || event.target?.isContentEditable) return
    if (!this.hasSearchTarget) return

    event.preventDefault()
    this.searchTarget.focus()
    this.searchTarget.select?.()
  }
}
