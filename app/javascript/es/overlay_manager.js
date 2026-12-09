/**
 * @module es/overlay_manager
 * @contract Singleton stack for modals and non-modal overlays.
 *   Entries: `{ id, kind: 'modal'|'nonmodal', el, onEscape?, release?, dismissOnOutside? }`.
 *   Modal kind increments nested body scroll lock; Escape dismisses the top entry that allows it.
 *   Outside-click applies to nonmodal entries (or when `dismissOnOutside` is true).
 *   `release` is invoked when an entry is popped (including stack cleanup).
 */

import { FocusTrap } from "es/focus_trap"

/** @typedef {'modal' | 'nonmodal'} OverlayKind */

/**
 * @typedef {Object} OverlayEntry
 * @property {string} id
 * @property {OverlayKind} kind
 * @property {HTMLElement} el
 * @property {((ev: KeyboardEvent) => void) | null} [onEscape]
 * @property {(() => void) | null} [release]
 * @property {boolean} [dismissOnOutside]
 */

const BODY_LOCK_ATTR = "data-es-scroll-lock"
const BODY_LOCK_COUNT_ATTR = "data-es-scroll-lock-count"

class OverlayManagerImpl {
  /** @type {OverlayEntry[]} */
  #stack = []
  /** @type {FocusTrap | null} */
  #focusTrap = new FocusTrap()
  /** @type {((ev: MouseEvent) => void) | null} */
  #pointerListener = null
  /** @type {((ev: KeyboardEvent) => void) | null} */
  #keydownListener = null

  /**
   * @param {OverlayEntry} entry
   */
  push(entry) {
    if (!entry?.id || !entry.el) {
      throw new Error("OverlayManager.push requires id and el")
    }

    const normalized = {
      dismissOnOutside: entry.kind === "nonmodal",
      onEscape: entry.onEscape ?? null,
      release: entry.release ?? null,
      ...entry,
    }

    // Same id being re-presented (Stimulus reconnect / open-after-orphan): replace in
    // place. Do NOT release — release hides the dialog and desyncs scroll lock.
    const existingIdx = this.#stack.findIndex((e) => e.id === entry.id)
    if (existingIdx !== -1) {
      this.#stack[existingIdx] = normalized
      this.#applyScrollLock()
      this.#bindGlobalHandlers()
      this.#syncFocusTrap()
      return
    }

    this.#stack.push(normalized)
    this.#applyScrollLock()
    this.#bindGlobalHandlers()
    this.#syncFocusTrap()
  }

  /** Drop every overlay (Turbo navigation / page teardown). */
  clear() {
    while (this.#stack.length > 0) {
      this.popTop()
    }
  }

  /**
   * @param {string} id
   * @returns {boolean}
   */
  pop(id) {
    const idx = this.#stack.findIndex((e) => e.id === id)
    if (idx === -1) return false

    const [removed] = this.#stack.splice(idx, 1)
    this.#invokeRelease(removed)
    this.#applyScrollLock()
    this.#syncFocusTrap()
    if (this.#stack.length === 0) this.#unbindGlobalHandlers()
    return true
  }

  /** @param {string} id */
  popTo(id) {
    while (this.#stack.length > 0 && this.#stack[this.#stack.length - 1].id !== id) {
      this.popTop()
    }
  }

  popTop() {
    const top = this.#stack[this.#stack.length - 1]
    if (!top) return false
    return this.pop(top.id)
  }

  popAll() {
    while (this.#stack.length > 0) {
      this.popTop()
    }
  }

  /** @returns {OverlayEntry | null} */
  top() {
    return this.#stack[this.#stack.length - 1] ?? null
  }

  /** @param {string} id */
  has(id) {
    return this.#stack.some((e) => e.id === id)
  }

  size() {
    return this.#stack.length
  }

  /** @param {OverlayEntry} entry */
  #invokeRelease(entry) {
    try {
      entry.release?.()
    } catch (err) {
      console.error("OverlayManager release() failed", err)
    }
  }

  #applyScrollLock() {
    const modalCount = this.#stack.filter((e) => e.kind === "modal").length
    const body = document.body
    if (modalCount > 0) {
      body.setAttribute(BODY_LOCK_ATTR, "")
      body.setAttribute(BODY_LOCK_COUNT_ATTR, String(modalCount))
      body.style.overflow = "hidden"
    } else {
      body.removeAttribute(BODY_LOCK_ATTR)
      body.removeAttribute(BODY_LOCK_COUNT_ATTR)
      body.style.overflow = ""
    }
  }

  #bindGlobalHandlers() {
    if (!this.#keydownListener) {
      this.#keydownListener = (ev) => {
        if (ev.key !== "Escape" || this.#stack.length === 0) return
        const top = this.top()
        if (!top) return
        if (top.onEscape) {
          top.onEscape(ev)
        } else if (top.kind === "modal") {
          this.pop(top.id)
        }
      }
      document.addEventListener("keydown", this.#keydownListener)
    }

    if (!this.#pointerListener) {
      this.#pointerListener = (ev) => {
        const top = this.top()
        if (!top || !top.dismissOnOutside) return
        if (!(ev.target instanceof Node)) return
        if (top.el.contains(ev.target)) return
        // Date-picker backdrop is a sibling of the panel; treat it as inside the picker surface.
        if (ev.target.closest?.("[data-custom-date-picker-popover]")) return
        this.pop(top.id)
      }
      document.addEventListener("mousedown", this.#pointerListener, true)
    }
  }

  #unbindGlobalHandlers() {
    if (this.#keydownListener) {
      document.removeEventListener("keydown", this.#keydownListener)
      this.#keydownListener = null
    }
    if (this.#pointerListener) {
      document.removeEventListener("mousedown", this.#pointerListener, true)
      this.#pointerListener = null
    }
    this.#focusTrap?.deactivate()
  }

  #syncFocusTrap() {
    const modal = [...this.#stack].reverse().find((e) => e.kind === "modal")
    if (!modal) {
      this.#focusTrap?.deactivate()
      return
    }

    if (this.#focusTrap) {
      this.#focusTrap.activate(modal.el, {
        initialFocus: modal.el.querySelector("[autofocus], [data-es-autofocus]"),
        restoreFocus: true,
      })
    }
  }
}

/** @type {OverlayManagerImpl} */
export const OverlayManager = new OverlayManagerImpl()

/**
 * Register overlay root element in DOM (optional helper for ViewComponents).
 * @param {HTMLElement} root
 */
export function ensureOverlayRoot(root) {
  if (!root.classList.contains("es-overlay-root")) {
    root.classList.add("es-overlay-root")
  }
  root.setAttribute("aria-hidden", OverlayManager.size() > 0 ? "false" : "true")
}