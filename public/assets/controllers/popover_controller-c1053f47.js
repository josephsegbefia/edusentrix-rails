import { Controller } from "@hotwired/stimulus"
import { OverlayManager } from "es/overlay_manager"
import { bindReposition } from "es/positioning"
import { uid } from "es/id"

export default class extends Controller {
  static targets = ["triggerAnchor", "panel"]

  static values = {
    open: { type: Boolean, default: false },
    placement: { type: String, default: "bottom" },
    overlayId: String,
  }

  connect() {
    if (!this.hasOverlayIdValue) this.overlayIdValue = uid("popover")
    this.onStack = false
    this.unbindReposition = null
    if (this.openValue) this.present()
  }

  disconnect() {
    this.teardown()
  }

  toggle(event) {
    event?.preventDefault()
    event?.stopPropagation()
    if (this.openValue) this.close()
    else this.open()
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

  onTriggerKeydown(event) {
    if (event.key === "Enter" || event.key === " ") {
      event.preventDefault()
      this.toggle()
    }
    if (event.key === "Escape" && this.openValue) {
      event.preventDefault()
      this.close()
    }
  }

  present() {
    if (this.onStack) return

    const trigger = this.resolveTrigger()
    this.panelTarget.hidden = false
    trigger.setAttribute("aria-expanded", "true")
    this.onStack = true

    OverlayManager.push({
      id: this.overlayIdValue,
      kind: "nonmodal",
      el: this.panelTarget,
      dismissOnOutside: true,
      onEscape: () => this.close(),
      release: () => this.onStackRelease(),
    })

    this.unbindReposition = bindReposition(trigger, this.panelTarget, {
      placement: this.placementValue,
      offset: 6,
      matchWidth: "min",
      minWidth: 12 * 16,
      maxWidth: 24 * 16,
      padding: 8,
    })
  }

  dismiss() {
    if (this.onStack) {
      OverlayManager.pop(this.overlayIdValue)
    } else {
      this.hideDom()
    }
  }

  onStackRelease() {
    this.hideDom()
    this.openValue = false
  }

  hideDom() {
    this.unbindReposition?.()
    this.unbindReposition = null
    if (this.hasPanelTarget) this.panelTarget.hidden = true
    const trigger = this.hasTriggerAnchorTarget ? this.resolveTrigger() : null
    trigger?.setAttribute("aria-expanded", "false")
    this.onStack = false
  }

  teardown() {
    if (this.onStack) {
      OverlayManager.pop(this.overlayIdValue)
    } else {
      this.hideDom()
    }
  }

  resolveTrigger() {
    const anchor = this.triggerAnchorTarget
    const child = anchor.firstElementChild
    if (child instanceof HTMLElement) return child
    return anchor
  }
}