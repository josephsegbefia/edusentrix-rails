/**
 * @module es/focus_trap
 * @contract Trap keyboard focus inside a container while active.
 *   `activate(container, { initialFocus, restoreFocus, onEscape })` — Tab cycles focusables;
 *   optional `onEscape` when Escape is pressed inside the trap.
 *   `deactivate()` restores focus if `restoreFocus` was true (default).
 */

const FOCUSABLE_SELECTOR = [
  "a[href]",
  "button:not([disabled])",
  "input:not([disabled])",
  "select:not([disabled])",
  "textarea:not([disabled])",
  "[tabindex]:not([tabindex='-1'])",
  "[contenteditable='true']",
].join(",")

export class FocusTrap {
  /** @type {HTMLElement | null} */
  #container = null
  /** @type {HTMLElement | null} */
  #previouslyFocused = null
  /** @type {boolean} */
  #restoreFocus = true
  /** @type {((ev: KeyboardEvent) => void) | null} */
  #onEscape = null
  /** @type {boolean} */
  #active = false

  /**
   * @param {HTMLElement} container
   * @param {{ initialFocus?: HTMLElement | null, restoreFocus?: boolean, onEscape?: (ev: KeyboardEvent) => void }} [opts]
   */
  activate(container, { initialFocus = null, restoreFocus = true, onEscape = null } = {}) {
    if (this.#active) this.deactivate()

    this.#container = container
    this.#restoreFocus = restoreFocus !== false
    this.#onEscape = typeof onEscape === "function" ? onEscape : null
    this.#previouslyFocused = document.activeElement instanceof HTMLElement ? document.activeElement : null
    this.#active = true

    container.addEventListener("keydown", this.#handleKeyDown)
    document.addEventListener("focusin", this.#handleFocusIn, true)

    const target =
      initialFocus && container.contains(initialFocus)
        ? initialFocus
        : this.#firstFocusable(container)
    if (target) {
      target.focus()
    } else {
      container.setAttribute("tabindex", "-1")
      container.focus()
    }
  }

  deactivate() {
    if (!this.#active || !this.#container) return

    this.#container.removeEventListener("keydown", this.#handleKeyDown)
    document.removeEventListener("focusin", this.#handleFocusIn, true)

    if (this.#restoreFocus && this.#previouslyFocused && document.contains(this.#previouslyFocused)) {
      this.#previouslyFocused.focus()
    }

    this.#container = null
    this.#previouslyFocused = null
    this.#onEscape = null
    this.#active = false
  }

  /** @param {HTMLElement} root */
  #focusables(root) {
    return Array.from(root.querySelectorAll(FOCUSABLE_SELECTOR)).filter((el) => {
      if (!(el instanceof HTMLElement)) return false
      if (el.getAttribute("aria-hidden") === "true") return false
      if (el.hasAttribute("disabled")) return false
      if (typeof el.checkVisibility === "function") {
        return el.checkVisibility({ checkOpacity: true, checkVisibilityCSS: true })
      }
      return el.getClientRects().length > 0
    })
  }

  /** @param {HTMLElement} root */
  #firstFocusable(root) {
    const list = this.#focusables(root)
    return list[0] ?? null
  }

  /** @param {HTMLElement} root */
  #lastFocusable(root) {
    const list = this.#focusables(root)
    return list[list.length - 1] ?? null
  }

  /** @type {(ev: KeyboardEvent) => void} */
  #handleKeyDown = (ev) => {
    if (!this.#active || !this.#container) return

    if (ev.key === "Escape" && this.#onEscape) {
      this.#onEscape(ev)
      return
    }

    if (ev.key !== "Tab") return

    const focusables = this.#focusables(this.#container)
    if (focusables.length === 0) {
      ev.preventDefault()
      return
    }

    const first = focusables[0]
    const last = focusables[focusables.length - 1]
    const active = document.activeElement

    if (ev.shiftKey) {
      if (active === first || !this.#container.contains(active)) {
        ev.preventDefault()
        last.focus()
      }
    } else if (active === last) {
      ev.preventDefault()
      first.focus()
    }
  }

  /** @type {(ev: FocusEvent) => void} */
  #handleFocusIn = (ev) => {
    if (!this.#active || !this.#container) return
    const target = ev.target
    if (target instanceof Node && !this.#container.contains(target)) {
      const first = this.#firstFocusable(this.#container)
      if (first) first.focus()
    }
  }
}