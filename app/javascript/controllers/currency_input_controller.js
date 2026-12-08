import { Controller } from "@hotwired/stimulus"
import { normalizeAmount, formatDisplay } from "es/money"

export default class extends Controller {
  static targets = ["display", "hidden"]

  static values = {
    currency: { type: String, default: "GHS" },
    fractionDigits: { type: Number, default: 2 },
    locale: String,
  }

  connect() {
    if (!this.hiddenTarget.value) return

    try {
      this.displayTarget.value = formatDisplay(this.hiddenTarget.value, this.#formatOpts())
    } catch {
      this.displayTarget.value = this.hiddenTarget.value
    }
  }

  onInput() {
    const raw = this.displayTarget.value
    if (!raw.trim()) {
      this.hiddenTarget.value = ""
      this.displayTarget.setCustomValidity("")
      return
    }

    try {
      const canonical = normalizeAmount(raw, this.fractionDigitsValue)
      this.hiddenTarget.value = canonical
      this.displayTarget.setCustomValidity("")
    } catch (error) {
      this.hiddenTarget.value = ""
      this.displayTarget.setCustomValidity(error?.message || "Invalid amount")
    }
  }

  onBlur() {
    if (!this.hiddenTarget.value) return

    try {
      this.displayTarget.value = formatDisplay(this.hiddenTarget.value, this.#formatOpts())
      this.displayTarget.setCustomValidity("")
    } catch {
      /* keep user text on blur when invalid */
    }
  }

  #formatOpts() {
    return {
      currency: this.currencyValue,
      fractionDigits: this.fractionDigitsValue,
      locale: this.hasLocaleValue ? this.localeValue : undefined,
    }
  }
}