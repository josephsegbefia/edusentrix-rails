import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { duration: { type: Number, default: 1200 } }

  toggle(event) {
    const button = event.currentTarget
    if (button.disabled) return
    button.disabled = true
    button.classList.add("is-loading")
    button.setAttribute("aria-busy", "true")
    const original = button.innerHTML
    button.dataset.originalHtml = original
    button.innerHTML = `<span class="es-spinner es-spinner--sm" role="status"><svg class="es-icon" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="M21 12a9 9 0 1 1-6.219-8.56"/></svg><span class="es-sr-only">Loading</span></span> Working…`
    window.setTimeout(() => {
      button.disabled = false
      button.classList.remove("is-loading")
      button.removeAttribute("aria-busy")
      button.innerHTML = button.dataset.originalHtml
    }, this.durationValue)
  }
}
