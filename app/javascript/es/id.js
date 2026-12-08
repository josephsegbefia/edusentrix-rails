/**
 * @module es/id
 * @contract Unique, stable-enough DOM ids for EduSentrix interactive components.
 *   `uid(prefix)` returns `${prefix}-${n}` with a monotonic counter (safe for one page session).
 */

let counter = 0

/**
 * @param {string} [prefix="es"]
 * @returns {string}
 */
export function uid(prefix = "es") {
  counter += 1
  const safe = String(prefix).replace(/[^a-zA-Z0-9_-]/g, "") || "es"
  return `${safe}-${counter}`
}