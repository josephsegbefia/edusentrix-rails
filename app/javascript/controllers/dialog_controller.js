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
    this._closing = false
    this._presenting = false
    this._onExternalOpen = (event) => this.handleExternalOpen(event)
    this._onExternalClose = (event) => this.handleExternalClose(event)
    window.addEventListener("dialog:open", this._onExternalOpen)
    window.addEventListener("dialog:close", this._onExternalClose)

    // Recover from earlier portal experiments that left overlays on <body>.
    this.#scrubOrphanOverlays()

    // Drop stale stack entries left after a prior hide/scroll-lock desync.
    // Capture open intent first — release callbacks may flip openValue to false.
    const shouldOpen = this.openValue
    if (OverlayManager.has(this.overlayIdValue)) {
      OverlayManager.pop(this.overlayIdValue)
    }

    if (shouldOpen) {
      // An initial value callback may already have presented this dialog.
      // Popping that entry can toggle true -> false -> true within one mutation
      // batch, so do not depend on a second value callback to restore visibility.
      this.openValue = true
      this.present()
    } else {
      this.hideDom()
    }
  }

  disconnect() {
    window.removeEventListener("dialog:open", this._onExternalOpen)
    window.removeEventListener("dialog:close", this._onExternalClose)
    if (this.onStack || OverlayManager.has(this.overlayIdValue)) {
      OverlayManager.pop(this.overlayIdValue)
    } else {
      this.hideDom()
    }
  }

  open(event) {
    event?.preventDefault()
    if (this._closing) return
    this.openValue = true
  }

  close(event) {
    event?.preventDefault()
    event?.stopPropagation?.()
    if (this._closing) return
    if (!this.openValue && !this.onStack && !OverlayManager.has(this.overlayIdValue)) {
      this.hideDom()
      return
    }

    this._closing = true
    try {
      this.openValue = false
      if (this.onStack || OverlayManager.has(this.overlayIdValue)) {
        OverlayManager.pop(this.overlayIdValue)
      } else {
        this.hideDom()
      }
    } finally {
      this._closing = false
    }
  }

  openValueChanged() {
    if (this._closing || this._presenting) return
    if (this.openValue) {
      this.present()
    } else if (this.onStack || OverlayManager.has(this.overlayIdValue)) {
      OverlayManager.pop(this.overlayIdValue)
    } else {
      this.hideDom()
    }
  }

  backdropClick(event) {
    if (!this.dismissibleValue) return
    if (!this.hasBackdropTarget) return
    if (event.target === this.backdropTarget) this.close(event)
  }

  handleExternalClose(event) {
    const id = event?.detail?.id
    if (id && id !== this.overlayIdValue && id !== this.panelTarget?.id) return
    this.close(event)
  }

  handleExternalOpen(event) {
    const id = event?.detail?.id
    if (!id) return
    if (id !== this.overlayIdValue && id !== this.panelTarget?.id) return
    this.open(event)
  }

  guardConfirm(event) {
    const button = event.currentTarget
    if (button.disabled || button.getAttribute("aria-busy") === "true") {
      event.preventDefault()
      event.stopImmediatePropagation()
      return false
    }

    button.disabled = true
    button.setAttribute("aria-busy", "true")
    const allowed = this.element.dispatchEvent(
      new CustomEvent("dialog:confirm", { bubbles: true, cancelable: true, detail: { button } })
    )
    return allowed
  }

  confirmAndClose(event) {
    const allowed = this.guardConfirm(event)
    if (allowed === false) return
    this.element.dispatchEvent(
      new CustomEvent("confirm-dialog:confirmed", { bubbles: true, detail: { id: this.overlayIdValue } })
    )
    this.close(event)
  }

  present() {
    if (this._presenting) return
    if (!this.hasBackdropTarget || !this.hasPanelTarget) return
    if (this.onStack && OverlayManager.has(this.overlayIdValue) && !this.panelTarget.hidden) return

    this._presenting = true
    try {
      this.releasedFromStack = false
      this.backdropTarget.hidden = false
      this.panelTarget.hidden = false

      OverlayManager.push({
        id: this.overlayIdValue,
        kind: "modal",
        el: this.panelTarget,
        onEscape: this.dismissibleValue
          ? (ev) => {
              ev.preventDefault()
              this.close(ev)
            }
          : null,
        release: () => this.onStackRelease(),
      })

      // Re-assert after push — in-place replace must not leave us hidden.
      this.backdropTarget.hidden = false
      this.panelTarget.hidden = false
      this.onStack = true
      this.releasedFromStack = false
      if (!this.openValue) this.openValue = true

      const title = this.panelTarget.querySelector(
        ".es-dialog__title, .es-drawer__title, .es-sheet__title"
      )
      const titleText = title?.textContent?.trim()
      if (titleText) announce(`${titleText} dialog opened`)
    } finally {
      this._presenting = false
    }
  }

  onStackRelease() {
    if (this._presenting) return
    if (this.releasedFromStack) return
    this.releasedFromStack = true
    this.hideDom()
    if (this.openValue) this.openValue = false
  }

  hideDom() {
    if (this.hasBackdropTarget) this.backdropTarget.hidden = true
    if (this.hasPanelTarget) this.panelTarget.hidden = true
    this.onStack = false
    this.element.dispatchEvent(new CustomEvent("dialog:closed", { bubbles: true, detail: { id: this.overlayIdValue } }))
  }

  #scrubOrphanOverlays() {
    document.querySelectorAll("body > .es-backdrop, body > .es-dialog").forEach((node) => {
      if (this.element.contains(node)) return
      node.hidden = true
      node.remove()
    })
  }
}
