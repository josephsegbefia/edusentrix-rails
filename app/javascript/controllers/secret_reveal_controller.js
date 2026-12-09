import { Controller } from "@hotwired/stimulus"

// Local Dev Lab only: reveal/hide sensitive inspection values without logging them.
export default class extends Controller {
  static targets = ["secret", "revealButton"]
  static values = { revealed: { type: Boolean, default: false } }

  connect() {
    this.sync()
  }

  toggle(event) {
    event?.preventDefault()
    this.revealedValue = !this.revealedValue
    this.sync()
  }

  sync() {
    if (this.hasSecretTarget) {
      this.secretTarget.hidden = !this.revealedValue
      this.secretTarget.setAttribute("aria-hidden", this.revealedValue ? "false" : "true")
    }
    if (this.hasRevealButtonTarget) {
      this.revealButtonTarget.textContent = this.revealedValue ? "Hide code" : "Reveal code"
      this.revealButtonTarget.setAttribute("aria-expanded", this.revealedValue ? "true" : "false")
    }
  }
}
