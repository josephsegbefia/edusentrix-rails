import { Controller } from "@hotwired/stimulus"
import { COUNTRIES, findCountry, toE164 } from "es/phone_meta"
import { announce } from "es/announce"

export default class extends Controller {
  static targets = ["country", "national", "hidden", "hint"]

  static values = {
    defaultCountry: { type: String, default: "GH" },
  }

  connect() {
    if (this.hasCountryTarget) this.#populateCountries()
    this.sync()
  }

  #populateCountries() {
    if (this.countryTarget.options.length > 1) return

    const select = this.countryTarget
    select.innerHTML = ""
    COUNTRIES.forEach((country) => {
      const option = document.createElement("option")
      option.value = country.iso2
      option.textContent = `${country.name} (+${country.dial})`
      select.appendChild(option)
    })
    select.value = this.defaultCountryValue
  }

  sync() {
    const country = findCountry(this.countryTarget.value)
    const national = this.nationalTarget.value
    const e164 = country ? toE164(country.dial, national) : null

    if (this.hasHintTarget && country) {
      this.hintTarget.textContent = `Example: ${country.example}`
    }

    this.hiddenTarget.value = e164 || ""
  }
}