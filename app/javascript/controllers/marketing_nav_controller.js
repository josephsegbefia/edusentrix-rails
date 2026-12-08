import { Controller } from "@hotwired/stimulus"

// Mobile navigation for the public marketing header.
export default class extends Controller {
  static targets = ["panel", "button", "backdrop"]

  connect() {
    this.close()
  }

  toggle(event) {
    event?.preventDefault()
    if (this.panelTarget.hidden) {
      this.open()
    } else {
      this.close()
    }
  }

  open() {
    this.panelTarget.hidden = false
    this.backdropTarget.hidden = false
    this.buttonTarget.setAttribute("aria-expanded", "true")
    document.documentElement.classList.add("es-mkt-nav-open")
  }

  close() {
    if (!this.hasPanelTarget) return
    this.panelTarget.hidden = true
    if (this.hasBackdropTarget) this.backdropTarget.hidden = true
    if (this.hasButtonTarget) this.buttonTarget.setAttribute("aria-expanded", "false")
    document.documentElement.classList.remove("es-mkt-nav-open")
  }

  keydown(event) {
    if (event.key === "Escape") this.close()
  }
}
