import { Controller } from "@hotwired/stimulus"
import { OverlayManager } from "es/overlay_manager"
import { announce } from "es/announce"
import { uid } from "es/id"

export default class extends Controller {
  static targets = ["backdrop", "panel", "confirm", "cancel"]

  static values = {
    open: { type: Boolean, default: false },
    dismissible: { type: Boolean, default: true },
    overlayId: String,
  }

  connect() {
    if (!this.hasOverlayIdValue) this.overlayIdValue = uid("dialog")
    this.onStack = false
    this.releasedFromStack = false
    if (this.openValue) this.present()
  }

  disconnect() {
    if (this.onStack) {
      OverlayManager.pop(this.overlayIdValue)
    } else {
      this.hideDom()
    }
  }

  open(event) {
    event?.preventDefault()
    this.openValue = true
  }

  close(event) {
    event?.preventDefault()
    if (!this.openValue && !this.onStack) return
    this.openValue = false
    this.dismiss()
  }

  openValueChanged() {
    if (this.openValue) {
      this.present()
    } else if (this.onStack) {
      this.dismiss()
    }
  }

  backdropClick(event) {
    if (!this.dismissibleValue) return
    if (event.target === this.backdropTarget) this.close()
  }

  handleExternalClose() {
    this.close()
  }

  guardConfirm(event) {
    const button = event.currentTarget
    if (button.disabled || button.getAttribute("aria-busy") === "true") {
      event.preventDefault()
      event.stopImmediatePropagation()
      return
    }

    button.disabled = true
    button.setAttribute("aria-busy", "true")
    this.element.dispatchEvent(
      new CustomEvent("dialog:confirm", { bubbles: true, cancelable: true, detail: { button } })
    )
  }

  present() {
    if (this.onStack) return

    this.backdropTarget.hidden = false
    this.panelTarget.hidden = false
    this.onStack = true
    this.releasedFromStack = false

    OverlayManager.push({
      id: this.overlayIdValue,
      kind: "modal",
      el: this.panelTarget,
      onEscape: this.dismissibleValue
        ? (ev) => {
            ev.preventDefault()
            this.close()
          }
        : null,
      release: () => this.onStackRelease(),
    })

    const title = this.panelTarget.querySelector(
      ".es-dialog__title, .es-drawer__title, .es-sheet__title"
    )
    const titleText = title?.textContent?.trim()
    if (titleText) announce(`${titleText} dialog opened`)
  }

  dismiss() {
    if (this.onStack) {
      OverlayManager.pop(this.overlayIdValue)
    } else {
      this.hideDom()
    }
  }

  onStackRelease() {
    if (this.releasedFromStack) return
    this.releasedFromStack = true
    this.hideDom()
    this.openValue = false
  }

  hideDom() {
    if (this.hasBackdropTarget) this.backdropTarget.hidden = true
    if (this.hasPanelTarget) this.panelTarget.hidden = true
    this.onStack = false
  }
}