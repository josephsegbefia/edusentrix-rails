import { Controller } from "@hotwired/stimulus"
import { findCountry, toE164 } from "es/phone_meta"

export default class extends Controller {
  static targets = ["country", "national", "hidden", "hint"]

  static values = {
    defaultCountry: { type: String, default: "GH" },
  }

  connect() {
    if (this.hasCountryTarget && !this.countryTarget.value) {
      this.countryTarget.value = this.defaultCountryValue
      this.countryTarget.dispatchEvent(new Event("change", { bubbles: true }))
    }
    this.sync()
  }

  sync() {
    if (!this.hasCountryTarget || !this.hasNationalTarget || !this.hasHiddenTarget) return

    const country = findCountry(this.countryTarget.value || this.defaultCountryValue)
    const national = this.nationalTarget.value
    const e164 = country ? toE164(country.dial, national) : null

    if (this.hasHintTarget && country) {
      this.hintTarget.textContent = `Example: ${country.example}`
    }

    this.hiddenTarget.value = e164 || ""
  }
}
