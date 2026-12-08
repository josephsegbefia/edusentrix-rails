/**
 * @module es/announce
 * @contract Screen-reader announcements via a single polite (default) or assertive live region.
 *   `announce(message, { assertive })` updates `#es-live-region` (created once on first use).
 */

const LIVE_REGION_ID = "es-live-region"

/**
 * @returns {HTMLElement}
 */
function ensureLiveRegion() {
  let el = document.getElementById(LIVE_REGION_ID)
  if (el) return el

  el = document.createElement("div")
  el.id = LIVE_REGION_ID
  el.className = "es-sr-only"
  el.setAttribute("aria-live", "polite")
  el.setAttribute("aria-atomic", "true")
  el.setAttribute("role", "status")
  document.body.appendChild(el)
  return el
}

/**
 * @param {string} message
 * @param {{ assertive?: boolean }} [opts]
 */
export function announce(message, { assertive = false } = {}) {
  const text = String(message ?? "").trim()
  if (!text) return

  const el = ensureLiveRegion()
  el.setAttribute("aria-live", assertive ? "assertive" : "polite")

  // Clear then set so duplicate messages are re-announced.
  el.textContent = ""
  requestAnimationFrame(() => {
    el.textContent = text
  })
}