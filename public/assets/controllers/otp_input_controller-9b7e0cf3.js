import { Controller } from "@hotwired/stimulus"
import { announce } from "es/announce"

export default class extends Controller {
  static targets = ["cell", "hidden"]

  static values = {
    length: { type: Number, default: 6 },
  }

  onInput(event) {
    const input = event.target
    const digit = input.value.replace(/\D/g, "").slice(-1)
    input.value = digit

    if (digit) {
      const index = this.cellTargets.indexOf(input)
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
    const text = event.clipboardData
      .getData("text")
      .replace(/\D/g, "")
      .slice(0, this.lengthValue)

    this.cellTargets.forEach((cell, index) => {
      cell.value = text[index] || ""
    })
    this.#syncHidden()

    const focusIndex = Math.min(text.length, this.cellTargets.length) - 1
    if (focusIndex >= 0) this.cellTargets[focusIndex].focus()

    if (text.length === this.lengthValue) {
      announce("Code pasted")
    }
  }

  #syncHidden() {
    const code = this.cellTargets.map((cell) => cell.value).join("")
    this.hiddenTarget.value = code
  }
}