import { Controller } from "@hotwired/stimulus"

// Live preview for School week setup. Debounced, sequence-protected, preview-only.
export default class extends Controller {
  static targets = ["preview", "form", "continue", "fieldError"]
  static values = {
    previewUrl: String,
    sequence: { type: Number, default: 0 },
    requireSelection: { type: Boolean, default: false }
  }

  connect() {
    this._timer = null
    this._clientValid = true
    this.element.addEventListener("selection-group:changed", this.syncContinue)
    this.element.addEventListener("change", this.syncContinue)
    this.element.addEventListener("input", this.syncContinue)
    this._onTurbo = () => this.syncContinue()
    document.addEventListener("turbo:render", this._onTurbo)
    document.addEventListener("turbo:before-stream-render", this._onTurbo)
    this.syncContinue()
  }

  disconnect() {
    if (this._timer) window.clearTimeout(this._timer)
    this.element.removeEventListener("selection-group:changed", this.syncContinue)
    this.element.removeEventListener("change", this.syncContinue)
    this.element.removeEventListener("input", this.syncContinue)
    document.removeEventListener("turbo:render", this._onTurbo)
    document.removeEventListener("turbo:before-stream-render", this._onTurbo)
  }

  queuePreview() {
    this.syncContinue()
    if (this._timer) window.clearTimeout(this._timer)
    this._timer = window.setTimeout(() => this.fetchPreview(), 280)
  }

  syncContinue = () => {
    if (!this.hasContinueTarget) return

    const form = this.hasFormTarget ? this.formTarget : this.element.querySelector("form")
    if (!form) return

    const clientOk = this.validateClient(form)
    this._clientValid = clientOk

    const radios = form.querySelectorAll('input[type="radio"][name="value"]')
    const checkboxes = form.querySelectorAll('input[type="checkbox"][name="value[]"], input[type="checkbox"][name="scope[education_level_ids][]"]')
    const allLevels = form.querySelector('input[name="scope[all_levels]"]')

    let selectionOk = true
    if (radios.length) {
      selectionOk = Array.from(radios).some((input) => input.checked)
    } else if (checkboxes.length && this.requireSelectionValue) {
      const levelChecked = Array.from(checkboxes).some((input) => input.checked)
      const allChecked = allLevels && (allLevels.checked || allLevels.value === "1" || allLevels.value === "true")
      selectionOk = levelChecked || allChecked || !form.querySelector('[name="scope[education_level_ids][]"]')
      if (form.querySelector('[name="value[]"]')) {
        selectionOk = Array.from(form.querySelectorAll('input[type="checkbox"][name="value[]"]')).some((i) => i.checked)
      }
    }

    this.continueTarget.disabled = !(clientOk && selectionOk)
  }

  validateClient(form) {
    const question = form.querySelector('input[name="question"]')?.value
    this.clearFieldErrorHost()

    if (question === "q.opens_closes") {
      const opens = form.querySelector('[name="opens_at"]')?.value?.trim()
      const closes = form.querySelector('[name="closes_at"]')?.value?.trim()
      if (!opens || !closes) return false
      if (!this.isHhmm(opens) || !this.isHhmm(closes)) {
        this.showFieldError("Use times like 06:30.")
        return false
      }
      const openMin = this.toMinutes(opens)
      const closeMin = this.toMinutes(closes)
      if (closeMin === openMin) {
        this.showFieldError("School opening and closing times cannot be the same.")
        return false
      }
      if (closeMin < openMin) {
        this.showFieldError("School must close after it opens.")
        return false
      }
    }

    if (question === "q.scope") {
      const levels = form.querySelectorAll('input[name="scope[education_level_ids][]"]')
      if (levels.length) {
        const any = Array.from(levels).some((i) => i.checked)
        const all = form.querySelector('input[name="scope[all_levels]"]')
        const allOn = all && (all.checked || all.value === "true" || all.value === "1")
        if (!any && !allOn) return false
      }
    }

    const questionErrors = this.element.querySelector(".es-school-week-question-card__errors")
    if (questionErrors) questionErrors.hidden = true
    return true
  }

  showFieldError(message) {
    const host = this.hasFieldErrorTarget ? this.fieldErrorTarget : this.element.querySelector("[data-school-week-setup-target='fieldError']")
    if (!host) return
    host.hidden = false
    host.textContent = message
  }

  clearFieldErrorHost() {
    const host = this.hasFieldErrorTarget ? this.fieldErrorTarget : this.element.querySelector("[data-school-week-setup-target='fieldError']")
    if (!host) return
    host.hidden = true
    host.textContent = ""
  }

  clearFieldErrors() {
    this.clearFieldErrorHost()
  }

  isHhmm(value) {
    return /^([01]\d|2[0-3]):([0-5]\d)$/.test(value)
  }

  toMinutes(value) {
    const [h, m] = value.split(":").map(Number)
    return h * 60 + m
  }

  async fetchPreview() {
    if (!this.hasPreviewUrlValue || !this.hasPreviewTarget) return

    const sequence = this.sequenceValue + 1
    this.sequenceValue = sequence

    const form = this.hasFormTarget ? this.formTarget : this.element.querySelector("form")
    if (!form) return

    const body = new FormData(form)
    // The question form is a PATCH update form; preview is POST-only.
    body.delete("_method")
    body.set("sequence", String(sequence))

    try {
      this.previewTarget.setAttribute("aria-busy", "true")
      const response = await fetch(this.previewUrlValue, {
        method: "POST",
        headers: {
          Accept: "text/vnd.turbo-stream.html, text/html",
          "X-CSRF-Token": this.csrfToken
        },
        body,
        credentials: "same-origin"
      })
      if (!response.ok) {
        if (sequence === this.sequenceValue) {
          this.previewTarget.dataset.previewFailed = "true"
        }
        return
      }
      const contentType = response.headers.get("Content-Type") || ""
      const html = await response.text()
      if (sequence !== this.sequenceValue) return

      this.previewTarget.dataset.previewFailed = "false"
      if (contentType.includes("turbo-stream") && window.Turbo) {
        window.Turbo.renderStreamMessage(html)
      } else {
        this.previewTarget.innerHTML = html
      }
      this.previewTarget.dataset.sequence = String(sequence)
      this.syncContinue()
    } catch (_error) {
      if (sequence === this.sequenceValue) {
        this.previewTarget.dataset.previewFailed = "true"
      }
    } finally {
      if (sequence === this.sequenceValue) {
        this.previewTarget.removeAttribute("aria-busy")
      }
    }
  }

  applySuggestion(event) {
    const value = event.currentTarget.dataset.value
    const input = this.element.querySelector('input[name="value"]')
    if (input && value) {
      input.value = value
      input.dispatchEvent(new Event("input", { bubbles: true }))
      input.dispatchEvent(new Event("change", { bubbles: true }))
    }
  }

  setField(event) {
    const name = event.currentTarget.dataset.name
    const value = event.currentTarget.dataset.value
    const input = this.element.querySelector(`[name="${name}"]`)
    if (input && value != null) {
      input.value = value
      input.dispatchEvent(new Event("input", { bubbles: true }))
      input.dispatchEvent(new Event("change", { bubbles: true }))
    }
  }

  selectWeekdays(event) {
    event.preventDefault()
    const days = (event.currentTarget.dataset.days || "").split(",").filter(Boolean)
    const form = this.hasFormTarget ? this.formTarget : this.element.querySelector("form")
    if (!form) return
    form.querySelectorAll('input[type="checkbox"][name="value[]"]').forEach((input) => {
      input.checked = days.includes(input.value)
      input.dispatchEvent(new Event("change", { bubbles: true }))
    })
    this.queuePreview()
  }

  selectAllLevels(event) {
    event.preventDefault()
    const form = this.hasFormTarget ? this.formTarget : this.element.querySelector("form")
    if (!form) return
    const scope = event.currentTarget.dataset.band
    form.querySelectorAll('input[type="checkbox"][name="scope[education_level_ids][]"]').forEach((input) => {
      if (!scope || input.dataset.band === scope) {
        input.checked = true
        input.dispatchEvent(new Event("change", { bubbles: true }))
      }
    })
    const allFlag = form.querySelector('input[name="scope[all_levels]"]')
    if (allFlag && !scope) {
      allFlag.value = "true"
      if (allFlag.type === "checkbox") allFlag.checked = true
      allFlag.dispatchEvent(new Event("change", { bubbles: true }))
    }
    this.queuePreview()
  }

  clearLevelGroup(event) {
    event.preventDefault()
    const form = this.hasFormTarget ? this.formTarget : this.element.querySelector("form")
    if (!form) return
    const scope = event.currentTarget.dataset.band
    form.querySelectorAll('input[type="checkbox"][name="scope[education_level_ids][]"]').forEach((input) => {
      if (!scope || input.dataset.band === scope) {
        input.checked = false
        input.dispatchEvent(new Event("change", { bubbles: true }))
      }
    })
    const allFlag = form.querySelector('input[name="scope[all_levels]"]')
    if (allFlag) {
      allFlag.value = "false"
      if (allFlag.type === "checkbox") allFlag.checked = false
      allFlag.dispatchEvent(new Event("change", { bubbles: true }))
    }
    this.queuePreview()
  }

  toggleAllLevels(event) {
    const on = event.currentTarget.checked
    const form = this.hasFormTarget ? this.formTarget : this.element.querySelector("form")
    if (!form) return
    form.querySelectorAll('input[type="checkbox"][name="scope[education_level_ids][]"]').forEach((input) => {
      input.checked = on
      input.dispatchEvent(new Event("change", { bubbles: true }))
    })
    this.queuePreview()
  }

  get csrfToken() {
    const tag = document.querySelector('meta[name="csrf-token"]')
    if (tag?.content) return tag.content
    const form = this.hasFormTarget ? this.formTarget : this.element.querySelector("form")
    const input = form?.querySelector('input[name="authenticity_token"]')
    return input?.value || ""
  }
}
