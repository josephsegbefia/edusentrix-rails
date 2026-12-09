import { Controller } from "@hotwired/stimulus"
import { announce } from "es/announce"

export default class extends Controller {
  static targets = ["cell", "hidden"]

  static values = {
    length: { type: Number, default: 6 },
  }

  onInput(event) {
    const input = event.target
    const index = this.cellTargets.indexOf(input)
    if (index < 0) return

    const digits = input.value.replace(/\D/g, "")

    // Autofill / paste-into-cell can land the whole code in one box.
    if (digits.length > 1) {
      this.#applyDigits(digits, index)
      return
    }

    input.value = digits.slice(-1)

    if (input.value) {
      const next = this.cellTargets[index + 1]
      if (next) next.focus()
    }

    this.#syncHidden()
  }

  onKeydown(event) {
    if (event.key !== "Backspace") return

    const input = event.target
    if (input.value) return

    const index = this.cellTargets.indexOf(input)
    const prev = this.cellTargets[index - 1]
    if (prev) {
      prev.focus()
      prev.value = ""
      this.#syncHidden()
    }
  }

  onPaste(event) {
    event.preventDefault()
    const targetCell = event.target?.closest?.("input.es-otp__cell") || event.target
    const start = this.cellTargets.indexOf(targetCell)
    const text = event.clipboardData
      .getData("text")
      .replace(/\D/g, "")
      .slice(0, this.lengthValue)

    this.#applyDigits(text, start >= 0 ? start : 0)
  }

  #applyDigits(text, startIndex = 0) {
    const digits = String(text).replace(/\D/g, "").slice(0, this.lengthValue - startIndex)
    const end = Math.min(startIndex + digits.length, this.cellTargets.length)

    for (let i = startIndex; i < this.cellTargets.length; i += 1) {
      this.cellTargets[i].value = digits[i - startIndex] || ""
    }

    this.#syncHidden()

    const focusIndex = Math.min(Math.max(end - 1, startIndex), this.cellTargets.length - 1)
    this.cellTargets[focusIndex]?.focus()

    if (this.hiddenTarget.value.length === this.lengthValue) {
      announce("Code pasted")
    }
  }

  #syncHidden() {
    const code = this.cellTargets.map((cell) => cell.value).join("")
    this.hiddenTarget.value = code
  }
}
