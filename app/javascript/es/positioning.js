/**
 * @module es/positioning
 * @contract Viewport-aware floating placement (flip + shift). No external deps.
 *   `positionFloating({ trigger, floating, placement, offset, padding })` → applied placement string.
 *   `bindReposition(trigger, floating, opts)` attaches scroll/resize listeners (capture) and returns cleanup.
 */

/** @typedef {"top" | "top-start" | "top-end" | "bottom" | "bottom-start" | "bottom-end" | "left" | "left-start" | "left-end" | "right" | "right-start" | "right-end"} Placement */

const PLACEMENTS = /** @type {const} */ ([
  "bottom",
  "bottom-start",
  "bottom-end",
  "top",
  "top-start",
  "top-end",
  "right",
  "right-start",
  "right-end",
  "left",
  "left-start",
  "left-end",
])

/**
 * @param {DOMRect} rect
 * @param {Placement} placement
 * @param {number} offset
 */
function coordsFor(rect, placement, offset) {
  const { top, left, right, bottom, width, height } = rect
  const cx = left + width / 2
  const cy = top + height / 2

  switch (placement) {
    case "top":
      return { x: cx, y: top - offset, ax: 0.5, ay: 1 }
    case "top-start":
      return { x: left, y: top - offset, ax: 0, ay: 1 }
    case "top-end":
      return { x: right, y: top - offset, ax: 1, ay: 1 }
    case "bottom":
      return { x: cx, y: bottom + offset, ax: 0.5, ay: 0 }
    case "bottom-start":
      return { x: left, y: bottom + offset, ax: 0, ay: 0 }
    case "bottom-end":
      return { x: right, y: bottom + offset, ax: 1, ay: 0 }
    case "left":
      return { x: left - offset, y: cy, ax: 1, ay: 0.5 }
    case "left-start":
      return { x: left - offset, y: top, ax: 1, ay: 0 }
    case "left-end":
      return { x: left - offset, y: bottom, ax: 1, ay: 1 }
    case "right":
      return { x: right + offset, y: cy, ax: 0, ay: 0.5 }
    case "right-start":
      return { x: right + offset, y: top, ax: 0, ay: 0 }
    case "right-end":
      return { x: right + offset, y: bottom, ax: 0, ay: 1 }
    default:
      return { x: cx, y: bottom + offset, ax: 0.5, ay: 0 }
  }
}

/**
 * @param {Placement} p
 */
function flipPlacement(p) {
  if (p.startsWith("top")) return /** @type {Placement} */ (p.replace("top", "bottom"))
  if (p.startsWith("bottom")) return /** @type {Placement} */ (p.replace("bottom", "top"))
  if (p.startsWith("left")) return /** @type {Placement} */ (p.replace("left", "right"))
  if (p.startsWith("right")) return /** @type {Placement} */ (p.replace("right", "left"))
  return p
}

/**
 * @param {DOMRect} floatRect
 * @param {number} x
 * @param {number} y
 * @param {number} ax
 * @param {number} ay
 */
function applyAnchor(floatRect, x, y, ax, ay) {
  return {
    left: x - floatRect.width * ax,
    top: y - floatRect.height * ay,
  }
}

/**
 * @param {{ left: number, top: number, width: number, height: number }} box
 * @param {{ width: number, height: number }} viewport
 * @param {number} padding
 */
function fits(box, viewport, padding) {
  return (
    box.left >= padding &&
    box.top >= padding &&
    box.left + box.width <= viewport.width - padding &&
    box.top + box.height <= viewport.height - padding
  )
}

/**
 * @param {HTMLElement} floating
 * @param {number} left
 * @param {number} top
 */
function setPosition(floating, left, top) {
  floating.style.position = "fixed"
  floating.style.left = `${Math.round(left)}px`
  floating.style.top = `${Math.round(top)}px`
  floating.style.margin = "0"
}

/**
 * @param {{
 *   trigger: HTMLElement,
 *   floating: HTMLElement,
 *   placement?: Placement,
 *   offset?: number,
 *   padding?: number,
 *   matchWidth?: boolean | "min",
 *   minWidth?: number,
 *   maxWidth?: number,
 * }} opts
 * @returns {Placement}
 */
export function positionFloating({
  trigger,
  floating,
  placement = "bottom",
  offset = 8,
  padding = 8,
  matchWidth = false,
  minWidth = 0,
  maxWidth = Infinity,
}) {
  const triggerRect = trigger.getBoundingClientRect()

  // Size before measuring so flip/shift use the final box.
  if (matchWidth === true) {
    const w = Math.min(Math.max(triggerRect.width, minWidth), maxWidth === Infinity ? triggerRect.width : maxWidth)
    floating.style.width = `${Math.round(w)}px`
    floating.style.minWidth = `${Math.round(w)}px`
    floating.style.maxWidth = `${Math.round(w)}px`
  } else if (matchWidth === "min") {
    const w = Math.min(Math.max(triggerRect.width, minWidth), maxWidth === Infinity ? Math.max(triggerRect.width, 12 * 16) : maxWidth)
    floating.style.minWidth = `${Math.round(Math.max(triggerRect.width, minWidth))}px`
    floating.style.width = "max-content"
    floating.style.maxWidth = `${Math.round(Math.min(window.innerWidth - padding * 2, maxWidth === Infinity ? window.innerWidth - padding * 2 : maxWidth))}px`
  }

  // Force layout so getBoundingClientRect reflects width rules.
  void floating.offsetWidth

  const floatingRect = floating.getBoundingClientRect()
  const vw = window.innerWidth
  const vh = window.innerHeight

  const candidates = [placement, flipPlacement(placement), ...PLACEMENTS.filter((p) => p !== placement)]

  let applied = placement
  let best = { left: 0, top: 0 }
  let found = false

  for (const candidate of candidates) {
    const { x, y, ax, ay } = coordsFor(triggerRect, candidate, offset)
    const pos = applyAnchor(floatingRect, x, y, ax, ay)
    const box = { ...pos, width: floatingRect.width, height: floatingRect.height }
    if (fits(box, { width: vw, height: vh }, padding)) {
      applied = candidate
      best = pos
      found = true
      break
    }
    if (!found) {
      applied = candidate
      best = pos
    }
  }

  let { left, top } = best
  const width = floatingRect.width
  const height = floatingRect.height

  if (left < padding) left = padding
  if (top < padding) top = padding
  if (left + width > vw - padding) left = Math.max(padding, vw - padding - width)
  if (top + height > vh - padding) top = Math.max(padding, vh - padding - height)

  setPosition(floating, left, top)
  floating.dataset.esPlacement = applied
  return applied
}

/**
 * @param {HTMLElement} trigger
 * @param {HTMLElement} floating
 * @param {Parameters<typeof positionFloating>[0]} opts
 * @returns {() => void}
 */
export function bindReposition(trigger, floating, opts) {
  const run = () => {
    positionFloating({ trigger, floating, ...opts })
  }

  run()

  const listener = () => run()
  window.addEventListener("scroll", listener, true)
  window.addEventListener("resize", listener, { capture: true })

  return () => {
    window.removeEventListener("scroll", listener, true)
    window.removeEventListener("resize", listener, true)
  }
}