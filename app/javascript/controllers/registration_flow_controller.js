import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    // Each saved step is rendered by the server into the same modal frame.
    // Orient keyboard and screen-reader users after replacement.
    requestAnimationFrame(() => {
      if (!this.element.isConnected || this.element.closest("[hidden]")) return
      this.element.querySelector("[data-registration-heading]")?.focus({ preventScroll: true })
    })
  }
}
