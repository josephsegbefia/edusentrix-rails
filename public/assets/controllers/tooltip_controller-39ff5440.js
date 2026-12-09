import { Controller } from "@hotwired/stimulus"
import { positionFloating } from "es/positioning"
import { uid } from "es/id"

export default class extends Controller {
  static targets = ["trigger", "floating"]

  static values = {
    text: String,
    placement: { type: String, default: "top" },
    overlayId: String,
  }

  connect() {
    if (!this.hasOverlayIdValue) this.overlayIdValue = uid("tooltip")
    this.visible = false
    this.#bindAria()
    this.handleKeyDown = this.handleKeyDown.bind(this)
  }

  disconnect() {
    this.hide()
    document.removeEventListener("keydown", this.handleKeyDown)
  }

  show() {
    if (this.visible) return
    this.visible = true
    this.floatingTarget.hidden = false
    positionFloating({
      trigger: this.triggerTarget,
      floating: this.floatingTarget,
      placement: this.placementValue,
    })
    document.addEventListener("keydown", this.handleKeyDown)
  }

  hide() {
    if (!this.visible) return
    this.visible = false
    this.floatingTarget.hidden = true
    document.removeEventListener("keydown", this.handleKeyDown)
  }

  handleKeyDown(event) {
    if (event.key === "Escape") this.hide()
  }

  #bindAria() {
    const tooltipId = this.floatingTarget.id || this.overlayIdValue
    this.floatingTarget.id = tooltipId

    const focusable =
      this.triggerTarget.querySelector(
        "a[href], button:not([disabled]), input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex='-1'])"
      ) || this.triggerTarget

    if (focusable instanceof HTMLElement && !focusable.getAttribute("aria-describedby")) {
      focusable.setAttribute("aria-describedby", tooltipId)
    }
  }
}