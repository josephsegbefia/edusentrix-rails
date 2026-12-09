/**
 * @module es/money
 * @contract Decimal-string money helpers — canonical values avoid float arithmetic.
 *   `normalizeAmount(input, fractionDigits)` → canonical string (e.g. "1234.50") or throws.
 *   `formatDisplay(canonical, { locale, currency, fractionDigits })` → localized display via Intl.
 */

/**
 * @param {string | number} input
 * @param {number} [fractionDigits=2]
 * @returns {string}
 */
export function normalizeAmount(input, fractionDigits = 2) {
  if (fractionDigits < 0 || fractionDigits > 8) {
    throw new Error("fractionDigits must be 0–8")
  }

  const raw = String(input ?? "").trim().replace(/,/g, "")
  if (!raw) throw new Error("Amount is required")

  let sign = ""
  let unsigned = raw
  if (unsigned.startsWith("-")) {
    sign = "-"
    unsigned = unsigned.slice(1)
  }
  if (!/^\d*\.?\d*$/.test(unsigned) || unsigned === "." || unsigned === "") {
    throw new Error("Invalid amount format")
  }

  const [wholePart, fracPart = ""] = unsigned.split(".")
  if (fractionDigits === 0 && fracPart.length > 0 && !/^0*$/.test(fracPart)) {
    throw new Error("Fraction not allowed for this currency precision")
  }

  const whole = (wholePart === "" ? "0" : wholePart).replace(/^0+(?=\d)/, "")
  const frac = (fracPart + "0".repeat(fractionDigits)).slice(0, fractionDigits)

  const isZero = whole === "0" && (fractionDigits === 0 || /^0+$/.test(frac))
  if (isZero) {
    return fractionDigits === 0 ? "0" : `0.${"0".repeat(fractionDigits)}`
  }

  const unsignedCanonical = fractionDigits === 0 ? whole : `${whole}.${frac}`
  return `${sign}${unsignedCanonical}`
}

/**
 * @param {string} canonical
 * @param {{ locale?: string, currency?: string, fractionDigits?: number }} [opts]
 * @returns {string}
 */
export function formatDisplay(canonical, { locale, currency, fractionDigits } = {}) {
  const normalized = normalizeAmount(canonical, fractionDigits ?? 2)
  const negative = normalized.startsWith("-")
  const absolute = negative ? normalized.slice(1) : normalized
  const [whole, frac] = absolute.split(".")
  const minor = frac ?? ""
  const fd = fractionDigits ?? (minor.length || 2)

  const intPart = whole
  const decValue = Number(`${intPart}.${minor || "0"}`)
  if (Number.isNaN(decValue)) throw new Error("Invalid canonical amount")

  if (currency) {
    return new Intl.NumberFormat(locale, {
      style: "currency",
      currency,
      minimumFractionDigits: fd,
      maximumFractionDigits: fd,
    }).format(negative ? -decValue : decValue)
  }

  return new Intl.NumberFormat(locale, {
    minimumFractionDigits: fd,
    maximumFractionDigits: fd,
  }).format(negative ? -decValue : decValue)
}