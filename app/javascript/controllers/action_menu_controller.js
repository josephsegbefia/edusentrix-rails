import { Controller } from "@hotwired/stimulus"
import { OverlayManager } from "es/overlay_manager"
import { bindReposition } from "es/positioning"
import { uid } from "es/id"

export default class extends Controller {
  static targets = ["trigger", "menu", "list", "item"]
  static values = {
    minWidth: { type: Number, default: 160 },
    maxWidth: { type: Number, default: 352 },
  }

  connect() {
    this.overlayId = uid("action-menu")
    this.opened = false
    this.highlightIndex = -1
    this.unbindReposition = null
  }

  disconnect() {
    this.closeFromRelease()
  }

  toggle(event) {
    event.preventDefault()
    if (this.triggerTarget.disabled) return
    if (this.opened) this.close()
    else this.open()
  }

  open() {
    if (this.opened) return

    this.menuTarget.hidden = false
    this.triggerTarget.setAttribute("aria-expanded", "true")
    this.opened = true
    this.highlightIndex = this.firstItemIndex()

    OverlayManager.push({
      id: this.overlayId,
      kind: "nonmodal",
      el: this.element,
      onEscape: (ev) => {
        ev.preventDefault()
        ev.stopPropagation()
        this.close()
      },
      release: () => this.closeFromRelease(),
    })

    this.unbindReposition = bindReposition(this.triggerTarget, this.menuTarget, {
      placement: "bottom-end",
      offset: 6,
      matchWidth: "min",
      minWidth: Math.min(this.minWidthValue, window.innerWidth - 16),
      maxWidth: this.maxWidthValue,
      padding: 8,
    })

    this.updateHighlight()
    this.itemTargets[this.highlightIndex]?.focus()
  }

  close() {
    if (!this.opened) return
    OverlayManager.pop(this.overlayId)
  }

  // Used by link menu items so Turbo confirm can run on the same click
  // before the menu tears down and steals focus.
  deferClose() {
    queueMicrotask(() => {
      if (this.opened) this.close()
    })
  }

  closeFromRelease() {
    if (!this.opened) return
    this.opened = false
    this.menuTarget.hidden = true
    this.triggerTarget.setAttribute("aria-expanded", "false")
    this.unbindReposition?.()
    this.unbindReposition = null
    this.highlightIndex = -1
    // Do not steal focus when a menu item is opening Turbo confirm / a dialog.
    const active = document.activeElement
    const openingConfirm =
      active?.hasAttribute?.("data-turbo-confirm") ||
      active?.closest?.("[data-turbo-confirm]") ||
      document.querySelector("[data-controller~='app-confirm'] .es-dialog:not([hidden])")
    if (!openingConfirm) this.triggerTarget.focus()
  }

  activate(event) {
    const item = event.currentTarget
    if (item.disabled || item.getAttribute("aria-disabled") === "true") return
    item.dispatchEvent(new CustomEvent("action-menu:select", { bubbles: true, detail: { item } }))
    this.close()
  }

  onTriggerKeydown(event) {
    switch (event.key) {
      case "ArrowDown":
      case "Enter":
      case " ":
        event.preventDefault()
        if (!this.opened) this.open()
        break
      case "ArrowUp":
        event.preventDefault()
        if (!this.opened) this.open()
        else this.moveHighlight(-1)
        break
      default:
        break
    }
  }

  onMenuKeydown(event) {
    switch (event.key) {
      case "ArrowDown":
        event.preventDefault()
        this.moveHighlight(1)
        break
      case "ArrowUp":
        event.preventDefault()
        this.moveHighlight(-1)
        break
      case "Home":
        event.preventDefault()
        this.highlightIndex = this.firstItemIndex()
        this.updateHighlight()
        break
      case "End":
        event.preventDefault()
        this.highlightIndex = this.lastItemIndex()
        this.updateHighlight()
        break
      case "Enter":
      case " ":
        event.preventDefault()
        this.itemTargets[this.highlightIndex]?.click()
        break
      case "Escape":
        event.preventDefault()
        this.close()
        break
      case "Tab":
        this.close()
        break
      default:
        break
    }
  }

  moveHighlight(delta) {
    const items = this.enabledItems()
    if (items.length === 0) return
    const current = items.indexOf(this.itemTargets[this.highlightIndex])
    let idx = current < 0 ? 0 : (current + delta + items.length) % items.length
    this.highlightIndex = this.itemTargets.indexOf(items[idx])
    this.updateHighlight()
  }

  enabledItems() {
    return this.itemTargets.filter(
      (el) => !el.disabled && el.getAttribute("aria-disabled") !== "true"
    )
  }

  firstItemIndex() {
    const item = this.enabledItems()[0]
    return item ? this.itemTargets.indexOf(item) : -1
  }

  lastItemIndex() {
    const items = this.enabledItems()
    const item = items[items.length - 1]
    return item ? this.itemTargets.indexOf(item) : -1
  }

  updateHighlight() {
    this.itemTargets.forEach((el, idx) => {
      el.classList.toggle("is-highlighted", idx === this.highlightIndex)
      if (idx === this.highlightIndex) el.focus()
    })
  }
}
