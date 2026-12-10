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
    this.#moveTo(this.indexValue + 1)
  }

  back(event) {
    event?.preventDefault()
    if (this.indexValue <= 0) return
    this.#moveTo(this.indexValue - 1)
  }

  goTo(event) {
    event?.preventDefault()
    const raw = event.currentTarget?.dataset?.wizardStepsIndexParam
    const index = Number(raw)
    if (Number.isNaN(index) || index < 0 || index > this.#lastIndex()) return
    if (index > this.indexValue && !this.#validateCurrent()) return
    // Validate every skipped step before jumping forward.
    for (let i = this.indexValue; i < index; i += 1) {
      const invalid = this.#firstInvalid(this.panelTargets[i])
      if (invalid) {
        this.#moveTo(i)
        this.#reportInvalid(invalid)
        return
      }
    }
    this.#moveTo(index)
  }

  validateAll(event) {
    for (let i = 0; i < this.panelTargets.length; i += 1) {
      const invalid = this.#firstInvalid(this.panelTargets[i])
      if (!invalid) continue
      event.preventDefault()
      this.#moveTo(i)
      this.#reportInvalid(invalid)
      return
    }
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
      if (i === index) item.setAttribute("aria-current", "step")
      else item.removeAttribute("aria-current")
    })

    if (this.hasBackTarget) this.backTarget.hidden = index === 0
    if (this.hasNextTarget) this.nextTarget.hidden = index >= this.#lastIndex()
    if (this.hasSubmitTarget) this.submitTarget.hidden = index < this.#lastIndex()
  }

  #validateCurrent() {
    const panel = this.panelTargets[this.indexValue]
    if (!panel) return true

    const invalid = this.#firstInvalid(panel)
    if (invalid) {
      this.#reportInvalid(invalid)
      return false
    }
    return true
  }

  #firstInvalid(panel) {
    return Array.from(panel.querySelectorAll("input:not([type='hidden']), select, textarea"))
      .find((field) => field.willValidate && !field.checkValidity())
  }

  #reportInvalid(field) {
    const trigger = field.closest(".es-select")?.querySelector(".es-select__trigger")
    if (trigger) trigger.focus()
    else {
      field.reportValidity()
      field.focus()
    }
  }

  #moveTo(index) {
    this.indexValue = index
    this.#render()
    this.panelTargets[index]?.querySelector("[data-wizard-steps-heading]")?.focus({ preventScroll: true })
    const scroller = this.panelTargets[index]?.closest(".es-form-wizard__panels")
    if (scroller) scroller.scrollTop = 0
  }
}
