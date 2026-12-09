/**
 * @module es/phone_meta
 * @contract Lightweight country dial metadata for phone UI — NOT libphonenumber.
 *   `findCountry(iso2)`, `toE164(dial, national)` are best-effort helpers.
 *   ED2-03 verifies true number ownership / validation server-side.
 */

/**
 * @typedef {Object} CountryMeta
 * @property {string} iso2
 * @property {string} name
 * @property {string} dial E.164 country calling code without +
 * @property {string} example Display hint
 * @property {string} [nationalPattern] Rough national format hint (not validated)
 */

/** @type {CountryMeta[]} */
export const COUNTRIES = [
  { iso2: "GH", name: "Ghana", dial: "233", example: "24 123 4567", nationalPattern: "## ### ####" },
  { iso2: "NG", name: "Nigeria", dial: "234", example: "802 123 4567", nationalPattern: "### ### ####" },
  { iso2: "KE", name: "Kenya", dial: "254", example: "712 345678", nationalPattern: "### ######" },
  { iso2: "ZA", name: "South Africa", dial: "27", example: "71 123 4567", nationalPattern: "## ### ####" },
  { iso2: "EG", name: "Egypt", dial: "20", example: "10 1234 5678", nationalPattern: "## #### ####" },
  { iso2: "US", name: "United States", dial: "1", example: "(201) 555-0123", nationalPattern: "(###) ###-####" },
  { iso2: "CA", name: "Canada", dial: "1", example: "(416) 555-0199", nationalPattern: "(###) ###-####" },
  { iso2: "GB", name: "United Kingdom", dial: "44", example: "7400 123456", nationalPattern: "#### ######" },
  { iso2: "IE", name: "Ireland", dial: "353", example: "85 012 3456", nationalPattern: "## ### ####" },
  { iso2: "FR", name: "France", dial: "33", example: "6 12 34 56 78", nationalPattern: "# ## ## ## ##" },
  { iso2: "DE", name: "Germany", dial: "49", example: "151 23456789", nationalPattern: "### ########" },
  { iso2: "NL", name: "Netherlands", dial: "31", example: "6 12345678", nationalPattern: "# ########" },
  { iso2: "BE", name: "Belgium", dial: "32", example: "470 12 34 56", nationalPattern: "### ## ## ##" },
  { iso2: "ES", name: "Spain", dial: "34", example: "612 34 56 78", nationalPattern: "### ## ## ##" },
  { iso2: "IT", name: "Italy", dial: "39", example: "312 345 6789", nationalPattern: "### ### ####" },
  { iso2: "PT", name: "Portugal", dial: "351", example: "912 345 678", nationalPattern: "### ### ###" },
  { iso2: "IN", name: "India", dial: "91", example: "98765 43210", nationalPattern: "##### #####" },
  { iso2: "PK", name: "Pakistan", dial: "92", example: "300 1234567", nationalPattern: "### #######" },
  { iso2: "AE", name: "United Arab Emirates", dial: "971", example: "50 123 4567", nationalPattern: "## ### ####" },
  { iso2: "SA", name: "Saudi Arabia", dial: "966", example: "50 123 4567", nationalPattern: "## ### ####" },
  { iso2: "CN", name: "China", dial: "86", example: "131 2345 6789", nationalPattern: "### #### ####" },
  { iso2: "JP", name: "Japan", dial: "81", example: "90 1234 5678", nationalPattern: "## #### ####" },
  { iso2: "AU", name: "Australia", dial: "61", example: "412 345 678", nationalPattern: "### ### ###" },
  { iso2: "NZ", name: "New Zealand", dial: "64", example: "21 123 4567", nationalPattern: "## ### ####" },
  { iso2: "BR", name: "Brazil", dial: "55", example: "11 91234-5678", nationalPattern: "## #####-####" },
  { iso2: "MX", name: "Mexico", dial: "52", example: "55 1234 5678", nationalPattern: "## #### ####" },
]

/**
 * @param {string} iso2
 * @returns {CountryMeta | undefined}
 */
export function findCountry(iso2) {
  const code = String(iso2).trim().toUpperCase()
  return COUNTRIES.find((c) => c.iso2 === code)
}

/**
 * Best-effort E.164: strip non-digits from national, drop leading trunk 0, prepend +dial.
 * @param {string} dial Country calling code (no +)
 * @param {string} national User-entered national number
 * @returns {string | null}
 */
export function toE164(dial, national) {
  const d = String(dial).replace(/\D/g, "")
  if (!d) return null
  let n = String(national).replace(/\D/g, "")
  if (!n) return null
  if (n.startsWith("0")) n = n.replace(/^0+/, "")
  if (!n) return null
  return `+${d}${n}`
}