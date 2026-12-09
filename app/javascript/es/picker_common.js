/**
 * @module es/picker_common
 * Shared overlay + locale helpers for EduSentrix date/time pickers.
 */

import { uid } from "es/id"
import { OverlayManager } from "es/overlay_manager"
import { bindReposition, positionFloating } from "es/positioning"
import { FocusTrap } from "es/focus_trap"

/**
 * Ensure a body-level overlay layer exists for z-index stacking.
 * Panels stay in their Stimulus controller trees (never reparented) so targets remain valid.
 * @returns {HTMLElement}
 */
export function ensureOverlayRoot() {
  let layer = document.querySelector(".es-overlay-root")
  if (!layer) {
    layer = document.createElement("div")
    layer.className = "es-overlay-root"
    layer.setAttribute("aria-hidden", "true")
    document.body.appendChild(layer)
  }
  layer.setAttribute("aria-hidden", OverlayManager.size() > 0 ? "false" : "true")
  return layer
}

/**
 * @param {{ panel: HTMLElement, trigger: HTMLElement, overlayId: string, onRelease?: () => void, onEscape?: (ev: KeyboardEvent) => void }} opts
 */
export function openNonmodalOverlay({ panel, trigger, overlayId, onRelease, onEscape }) {
  ensureOverlayRoot()
  panel.hidden = false
  panel.style.position = "fixed"
  panel.style.zIndex = "var(--es-z-index-dropdown, 40)"
  // Date/time panels size to content (calendar grid), not the viewport.
  positionFloating({
    trigger,
    floating: panel,
    placement: "bottom-start",
    offset: 6,
    matchWidth: false,
    maxWidth: Math.min(window.innerWidth - 16, 22 * 16),
    padding: 8,
  })
  const cleanupReposition = bindReposition(trigger, panel, {
    placement: "bottom-start",
    offset: 6,
    matchWidth: false,
    maxWidth: Math.min(window.innerWidth - 16, 22 * 16),
    padding: 8,
  })
  OverlayManager.push({
    id: overlayId,
    kind: "nonmodal",
    el: panel,
    dismissOnOutside: true,
    onEscape: onEscape ?? (() => {
      OverlayManager.pop(overlayId)
    }),
    release: () => {
      cleanupReposition()
      panel.hidden = true
      panel.style.position = ""
      panel.style.zIndex = ""
      panel.style.top = ""
      panel.style.left = ""
      onRelease?.()
      ensureOverlayRoot()
    },
  })
}

/**
 * @param {string} overlayId
 */
export function closeNonmodalOverlay(overlayId) {
  OverlayManager.pop(overlayId)
}

/**
 * @param {number} weekStartsOn
 * @param {string} [locale]
 */
export function weekdayLabels(weekStartsOn, locale = undefined) {
  const base = new Date(2024, 0, 7) // Sunday
  const fmt = new Intl.DateTimeFormat(locale, { weekday: "short" })
  const labels = []
  for (let i = 0; i < 7; i += 1) {
    const d = new Date(base)
    d.setDate(base.getDate() + i)
    labels.push(fmt.format(d))
  }
  if (weekStartsOn === 0) return labels
  return labels.slice(weekStartsOn).concat(labels.slice(0, weekStartsOn))
}

/**
 * @param {number} year
 * @param {number} month 1-12
 * @param {string} [locale]
 */
export function formatMonthYear(year, month, locale = undefined) {
  const d = new Date(year, month - 1, 1)
  return new Intl.DateTimeFormat(locale, { month: "long", year: "numeric" }).format(d)
}

/**
 * Friendly trigger label matching V1 CustomDatePicker (e.g. "Wed, Dec 9, 2026").
 * @param {{ y: number, m: number, d: number }} civil
 * @param {string} [locale]
 */
export function formatDisplayDate(civil, locale = undefined) {
  const d = new Date(civil.y, civil.m - 1, civil.d)
  return new Intl.DateTimeFormat(locale || "en-US", {
    weekday: "short",
    year: "numeric",
    month: "short",
    day: "numeric",
  }).format(d)
}

/**
 * @param {number} month 1-12
 * @param {string} [locale]
 */
export function formatMonthName(month, locale = undefined) {
  const d = new Date(2024, month - 1, 1)
  return new Intl.DateTimeFormat(locale, { month: "short" }).format(d)
}

export class PanelFocusTrap {
  /** @type {FocusTrap} */
  #trap = new FocusTrap()

  /**
   * @param {HTMLElement} panel
   * @param {{ onEscape?: (ev: KeyboardEvent) => void }} [opts]
   */
  activate(panel, opts = {}) {
    this.#trap.activate(panel, {
      restoreFocus: true,
      onEscape: opts.onEscape,
    })
  }

  deactivate() {
    this.#trap.deactivate()
  }
}

export function nextOverlayId(prefix) {
  return uid(prefix)
}