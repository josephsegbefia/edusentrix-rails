/**
 * @module es/date_utils
 * @contract Civil (calendar) date helpers — no timezone shifting for Y-M-D fields.
 *   These represent calendar dates on a wall calendar, not Instants.
 *   For date-time with an explicit IANA timeZone, use `zonedDateTimeToUtcIso` / `utcIsoToZonedParts`.
 */

/** @typedef {{ y: number, m: number, d: number }} CivilDate */

const ISO_DATE_RE = /^(\d{4})-(\d{2})-(\d{2})$/

/**
 * @param {string} str
 * @returns {CivilDate | null}
 */
export function parseISODate(str) {
  const m = String(str).trim().match(ISO_DATE_RE)
  if (!m) return null
  const y = Number(m[1])
  const mo = Number(m[2])
  const d = Number(m[3])
  if (!isValidDate({ y, m: mo, d })) return null
  return { y, m: mo, d }
}

/**
 * @param {CivilDate} parts
 * @returns {string}
 */
export function formatISODate({ y, m, d }) {
  if (!isValidDate({ y, m, d })) throw new Error("Invalid civil date")
  return `${String(y).padStart(4, "0")}-${String(m).padStart(2, "0")}-${String(d).padStart(2, "0")}`
}

/**
 * @returns {CivilDate}
 */
export function todayLocal() {
  const now = new Date()
  return { y: now.getFullYear(), m: now.getMonth() + 1, d: now.getDate() }
}

/**
 * @param {CivilDate} date
 * @param {number} delta
 * @returns {CivilDate}
 */
export function addMonths({ y, m, d }, delta) {
  const total = (y * 12 + (m - 1)) + delta
  const ny = Math.floor(total / 12)
  const nm = (total % 12) + 1
  const dim = daysInMonth(ny, nm)
  return { y: ny, m: nm, d: Math.min(d, dim) }
}

/**
 * @param {number} year
 * @param {number} month 1-12
 */
export function daysInMonth(year, month) {
  return new Date(year, month, 0).getDate()
}

/**
 * @param {CivilDate} date
 * @returns {number} 0=Sun … 6=Sat (local convention for grid helpers)
 */
export function weekday({ y, m, d }) {
  return new Date(y, m - 1, d).getDay()
}

/**
 * @param {CivilDate} a
 * @param {CivilDate} b
 */
export function isBefore(a, b) {
  return compare(a, b) < 0
}

/**
 * @param {CivilDate} a
 * @param {CivilDate} b
 */
export function isAfter(a, b) {
  return compare(a, b) > 0
}

/**
 * @param {CivilDate} value
 * @param {CivilDate} min
 * @param {CivilDate} max
 */
export function clampDate(value, min, max) {
  if (isBefore(value, min)) return { ...min }
  if (isAfter(value, max)) return { ...max }
  return { ...value }
}

/**
 * Build a 6×7 month grid; leading/trailing cells are adjacent-month days.
 * @param {number} year
 * @param {number} month 1-12
 * @param {number} [weekStartsOn=0] 0=Sun
 * @returns {CivilDate[]}
 */
export function buildMonthGrid(year, month, weekStartsOn = 0) {
  const first = { y: year, m: month, d: 1 }
  let startOffset = weekday(first) - weekStartsOn
  if (startOffset < 0) startOffset += 7

  const cells = []
  let cursor = addDays(first, -startOffset)
  for (let i = 0; i < 42; i += 1) {
    cells.push(cursor)
    cursor = addDays(cursor, 1)
  }
  return cells
}

/**
 * @param {CivilDate} date
 * @param {number} days
 */
export function addDays(date, days) {
  const t = new Date(date.y, date.m - 1, date.d)
  t.setDate(t.getDate() + days)
  return { y: t.getFullYear(), m: t.getMonth() + 1, d: t.getDate() }
}

/** @param {CivilDate} p */
function isValidDate({ y, m, d }) {
  if (!Number.isInteger(y) || !Number.isInteger(m) || !Number.isInteger(d)) return false
  if (m < 1 || m > 12 || d < 1) return false
  return d <= daysInMonth(y, m)
}

/** @param {CivilDate} a @param {CivilDate} b @returns {number} */
export function compareDates(a, b) {
  if (a.y !== b.y) return a.y - b.y
  if (a.m !== b.m) return a.m - b.m
  return a.d - b.d
}

/** @param {CivilDate} a @param {CivilDate} b */
function compare(a, b) {
  return compareDates(a, b)
}

/**
 * @param {CivilDate} a
 * @param {CivilDate} b
 * @returns {number}
 */
export function daysBetween(a, b) {
  const ta = new Date(a.y, a.m - 1, a.d).getTime()
  const tb = new Date(b.y, b.m - 1, b.d).getTime()
  return Math.round((tb - ta) / 86_400_000)
}

/**
 * @param {CivilDate} a
 * @param {CivilDate} b
 */
export function isSameDate(a, b) {
  return compareDates(a, b) === 0
}

const ISO_MONTH_RE = /^(\d{4})-(\d{2})$/

/** @param {string} str @returns {{ y: number, m: number } | null} */
export function parseISOMonth(str) {
  const m = String(str).trim().match(ISO_MONTH_RE)
  if (!m) return null
  const y = Number(m[1])
  const mo = Number(m[2])
  if (!Number.isInteger(y) || mo < 1 || mo > 12) return null
  return { y, m: mo }
}

/** @param {{ y: number, m: number }} parts @returns {string} */
export function formatISOMonth({ y, m }) {
  if (m < 1 || m > 12) throw new Error("Invalid month")
  return `${String(y).padStart(4, "0")}-${String(m).padStart(2, "0")}`
}

const ISO_YEAR_RE = /^(\d{4})$/

/** @param {string} str @returns {number | null} */
export function parseISOYear(str) {
  const m = String(str).trim().match(ISO_YEAR_RE)
  if (!m) return null
  return Number(m[1])
}

/**
 * @param {CivilDate} date
 * @param {{ min?: CivilDate | null, max?: CivilDate | null, disabled?: string[] }} [bounds]
 */
export function isDateDisabled(date, { min = null, max = null, disabled = [] } = {}) {
  if (min && isBefore(date, min)) return true
  if (max && isAfter(date, max)) return true
  const iso = formatISODate(date)
  return disabled.includes(iso)
}

const TIME_RE = /^(\d{1,2}):(\d{2})(?::(\d{2}))?$/

/**
 * @param {string} str HH:mm or HH:mm:ss (24h)
 * @returns {{ h: number, m: number, s: number } | null}
 */
export function parseTime(str) {
  const m = String(str).trim().match(TIME_RE)
  if (!m) return null
  const h = Number(m[1])
  const min = Number(m[2])
  const s = m[3] ? Number(m[3]) : 0
  if (h < 0 || h > 23 || min < 0 || min > 59 || s < 0 || s > 59) return null
  return { h, m: min, s }
}

/**
 * @param {{ h: number, m: number, s?: number }} parts
 * @param {{ seconds?: boolean }} [opts]
 */
export function formatTime({ h, m, s = 0 }, { seconds = false } = {}) {
  const hh = String(h).padStart(2, "0")
  const mm = String(m).padStart(2, "0")
  if (seconds) return `${hh}:${mm}:${String(s).padStart(2, "0")}`
  return `${hh}:${mm}`
}

/**
 * @param {{ h: number, m: number }} parts
 */
export function to12Hour({ h, m }) {
  const period = h >= 12 ? "PM" : "AM"
  const hr = h % 12 === 0 ? 12 : h % 12
  return { h: hr, m, period }
}

/**
 * @param {{ h: number, m: number, period: 'AM' | 'PM' }} parts
 */
export function from12Hour({ h, m, period }) {
  let hr = h % 12
  if (period === "PM") hr += 12
  return { h: hr, m }
}

/**
 * Interpret civil date + time in `timeZone`, return UTC ISO string.
 * @param {CivilDate} date
 * @param {{ h: number, m: number, s?: number }} time
 * @param {string} timeZone IANA zone (caller-supplied; never hardcoded)
 */
export function zonedDateTimeToUtcIso(date, time, timeZone) {
  const { h, m, s = 0 } = time
  const guess = Date.UTC(date.y, date.m - 1, date.d, h, m, s)
  const offset = getTimeZoneOffsetMs(guess, timeZone)
  const utcMs = guess - offset
  return new Date(utcMs).toISOString()
}

/**
 * @param {string} utcIso
 * @param {string} timeZone
 */
export function utcIsoToZonedParts(utcIso, timeZone) {
  const instant = new Date(utcIso)
  if (Number.isNaN(instant.getTime())) throw new Error("Invalid UTC ISO string")

  const dtf = new Intl.DateTimeFormat("en-US", {
    timeZone,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    second: "2-digit",
    hourCycle: "h23",
  })
  const parts = Object.fromEntries(dtf.formatToParts(instant).map((p) => [p.type, p.value]))
  return {
    date: {
      y: Number(parts.year),
      m: Number(parts.month),
      d: Number(parts.day),
    },
    time: {
      h: Number(parts.hour),
      m: Number(parts.minute),
      s: Number(parts.second),
    },
  }
}

/**
 * @param {number} utcMs
 * @param {string} timeZone
 */
function getTimeZoneOffsetMs(utcMs, timeZone) {
  const dtf = new Intl.DateTimeFormat("en-US", {
    timeZone,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    second: "2-digit",
    hourCycle: "h23",
  })
  const parts = Object.fromEntries(dtf.formatToParts(new Date(utcMs)).map((p) => [p.type, p.value]))
  const asUtc = Date.UTC(
    Number(parts.year),
    Number(parts.month) - 1,
    Number(parts.day),
    Number(parts.hour),
    Number(parts.minute),
    Number(parts.second),
  )
  return asUtc - utcMs
}