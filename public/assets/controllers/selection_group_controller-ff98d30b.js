import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "count"]
  static values = {
    mode: { type: String, default: "single" },
    showCount: { type: Boolean, default: false }
  }

  connect() {
    this.inputTargets.forEach((input) => {
      input.addEventListener("change", this.refresh)
      this.syncCard(input)
    })
    this.updateCount()
  }

  disconnect() {
    this.inputTargets.forEach((input) => input.removeEventListener("change", this.refresh))
  }

  refresh = (event) => {
    const changed = event?.target
    if (this.modeValue === "single" && changed) {
      this.inputTargets.forEach((input) => this.syncCard(input))
    } else if (changed) {
      this.syncCard(changed)
    } else {
      this.inputTargets.forEach((input) => this.syncCard(input))
    }
    this.updateCount()
  }

  syncCard(input) {
    const card = input.closest(".es-selection-card")
    if (!card) return
    card.classList.toggle("is-selected", input.checked)
  }

  updateCount() {
    if (!this.showCountValue || !this.hasCountTarget) return
    const selected = this.inputTargets.filter((input) => input.checked).length
    this.countTarget.textContent = `${selected} selected`
  }
}
