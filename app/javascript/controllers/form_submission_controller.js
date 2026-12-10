import { Controller } from "@hotwired/stimulus"

// Busy feedback for forms that render a full response instead of a Turbo redirect.
export default class extends Controller {
  static targets = ["submit"]
  static values = { label: { type: String, default: "Saving…" } }

  connect() {
    this.originalMarkup = this.submitTarget.innerHTML
    this.originalDisabled = this.submitTarget.disabled
    this.onPageShow = () => this.reset()
    window.addEventListener("pageshow", this.onPageShow)
  }

  disconnect() {
    window.removeEventListener("pageshow", this.onPageShow)
  }

  submit(event) {
    if (event.defaultPrevented) return
    if (this.submitting) {
      event.preventDefault()
      return
    }
    this.submitting = true
    this.element.setAttribute("aria-busy", "true")
    this.submitTarget.disabled = true
    this.submitTarget.setAttribute("aria-busy", "true")
    this.submitTarget.textContent = this.labelValue
  }

  reset() {
    this.submitting = false
    this.element.removeAttribute("aria-busy")
    this.submitTarget.disabled = this.originalDisabled
    this.submitTarget.removeAttribute("aria-busy")
    this.submitTarget.innerHTML = this.originalMarkup
  }
}
