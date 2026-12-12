import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "count"]
  static values = {
    mode: { type: String, default: "single" },
    showCount: { type: Boolean, default: false }
  }

  connect() {
    this.element.addEventListener("change", this.refresh)
    this.inputTargets.forEach((input) => this.syncCard(input))
    this.updateCount()
    this.dispatchSelectionChanged()
  }

  disconnect() {
    this.element.removeEventListener("change", this.refresh)
  }

  refresh = () => {
    this.inputTargets.forEach((input) => this.syncCard(input))
    this.updateCount()
    this.dispatchSelectionChanged()
  }

  syncCard(input) {
    const card = input.closest(".es-selection-card")
    if (!card) return
    card.classList.toggle("is-selected", Boolean(input.checked))
  }

  updateCount() {
    if (!this.showCountValue || !this.hasCountTarget) return
    const selected = this.inputTargets.filter((input) => input.checked).length
    this.countTarget.textContent = `${selected} selected`
  }

  dispatchSelectionChanged() {
    const selected = this.inputTargets.filter((input) => input.checked).map((input) => input.value)
    this.dispatch("changed", { detail: { selected, mode: this.modeValue } })
  }

  selectAll(event) {
    event?.preventDefault()
    if (this.modeValue !== "multiple") return
    this.inputTargets.forEach((input) => {
      input.checked = true
      this.syncCard(input)
    })
    this.updateCount()
    this.dispatchSelectionChanged()
    this.inputTargets[0]?.dispatchEvent(new Event("change", { bubbles: true }))
  }

  clearAll(event) {
    event?.preventDefault()
    if (this.modeValue !== "multiple") return
    this.inputTargets.forEach((input) => {
      input.checked = false
      this.syncCard(input)
    })
    this.updateCount()
    this.dispatchSelectionChanged()
    this.inputTargets[0]?.dispatchEvent(new Event("change", { bubbles: true }))
  }
}
