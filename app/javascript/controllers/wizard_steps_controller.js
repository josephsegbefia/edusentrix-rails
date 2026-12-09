import { Controller } from "@hotwired/stimulus"

// Client-side step panels for modal wizards (single form, no Turbo round-trips).
export default class extends Controller {
  static targets = ["panel", "indicator", "back", "next", "submit"]

  static values = {
    index: { type: Number, default: 0 },
  }

  connect() {
    this.#render()
  }

  next(event) {
    event?.preventDefault()
    if (!this.#validateCurrent()) return
    if (this.indexValue >= this.#lastIndex()) return
    this.indexValue += 1
  }

  back(event) {
    event?.preventDefault()
    if (this.indexValue <= 0) return
    this.indexValue -= 1
  }

  goTo(event) {
    event?.preventDefault()
    const raw = event.currentTarget?.dataset?.wizardStepsIndexParam
    const index = Number(raw)
    if (Number.isNaN(index) || index < 0 || index > this.#lastIndex()) return
    if (index > this.indexValue && !this.#validateCurrent()) return
    this.indexValue = index
  }

  indexValueChanged() {
    this.#render()
  }

  #lastIndex() {
    return Math.max(this.panelTargets.length - 1, 0)
  }

  #render() {
    if (this.panelTargets.length === 0) return

    const index = Math.min(Math.max(this.indexValue, 0), this.#lastIndex())
    if (this.indexValue !== index) {
      this.indexValue = index
      return
    }

    this.panelTargets.forEach((panel, i) => {
      panel.hidden = i !== index
    })

    this.indicatorTargets.forEach((item, i) => {
      item.classList.toggle("is-active", i === index)
      item.classList.toggle("is-done", i < index)
    })

    if (this.hasBackTarget) this.backTarget.hidden = index === 0
    if (this.hasNextTarget) this.nextTarget.hidden = index >= this.#lastIndex()
    if (this.hasSubmitTarget) this.submitTarget.hidden = index < this.#lastIndex()
  }

  #validateCurrent() {
    const panel = this.panelTargets[this.indexValue]
    if (!panel) return true

    const fields = panel.querySelectorAll("input:not([type='hidden']), select, textarea")
    for (const field of fields) {
      if (field.disabled || field.closest("[hidden]")) continue
      if (typeof field.checkValidity === "function" && !field.checkValidity()) {
        field.reportValidity()
        field.focus()
        return false
      }
    }
    return true
  }
}
