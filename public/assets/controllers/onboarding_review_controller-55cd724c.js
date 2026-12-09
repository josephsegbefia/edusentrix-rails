import { Controller } from "@hotwired/stimulus"

// Keeps the review "Create school workspace" button's interactive state,
// visual disabled styling, and submit/loading lock in sync with confirmation.
export default class extends Controller {
  static targets = ["submit"]

  connect() {
    this.submitting = false
    this._confirmWasChecked = false
    this.element.addEventListener("change", this.sync)
    this.element.addEventListener("submit", this.handleSubmit)
    this.bindConfirmToggle()
    this.sync()
  }

  disconnect() {
    this.element.removeEventListener("change", this.sync)
    this.element.removeEventListener("submit", this.handleSubmit)
    this.unbindConfirmToggle()
  }

  get confirmInput() {
    return this.element.querySelector('input[name="onboarding[confirmed]"]')
  }

  get confirmCard() {
    return this.confirmInput?.closest("label.es-selection-card")
  }

  get confirmed() {
    return Boolean(this.confirmInput?.checked)
  }

  bindConfirmToggle() {
    const input = this.confirmInput
    const card = this.confirmCard
    if (!input || !card) return

    // Lone confirmation radio: allow click/Space to clear so the CTA re-disables.
    card.addEventListener("mousedown", this.rememberConfirmState)
    card.addEventListener("click", this.toggleConfirmIfNeeded)
    input.addEventListener("keydown", this.handleConfirmKeydown)
  }

  unbindConfirmToggle() {
    const input = this.confirmInput
    const card = this.confirmCard
    if (card) {
      card.removeEventListener("mousedown", this.rememberConfirmState)
      card.removeEventListener("click", this.toggleConfirmIfNeeded)
    }
    if (input) {
      input.removeEventListener("keydown", this.handleConfirmKeydown)
    }
  }

  rememberConfirmState = () => {
    this._confirmWasChecked = Boolean(this.confirmInput?.checked)
  }

  toggleConfirmIfNeeded = (event) => {
    const input = this.confirmInput
    if (!input || !this._confirmWasChecked) return

    // Native radios cannot uncheck themselves; clear and notify listeners.
    event.preventDefault()
    this.clearConfirmation()
  }

  handleConfirmKeydown = (event) => {
    if (event.key !== " " && event.code !== "Space") return
    const input = this.confirmInput
    if (!input?.checked) return

    event.preventDefault()
    this.clearConfirmation()
  }

  clearConfirmation() {
    const input = this.confirmInput
    if (!input) return

    input.checked = false
    this.confirmCard?.classList.remove("is-selected")
    input.dispatchEvent(new Event("change", { bubbles: true }))
    this._confirmWasChecked = false
    this.sync()
  }

  sync = () => {
    if (!this.hasSubmitTarget) return
    const enabled = this.confirmed && !this.submitting
    this.applySubmitState({ enabled, loading: this.submitting })
  }

  applySubmitState({ enabled, loading }) {
    const button = this.submitTarget
    button.disabled = !enabled
    button.classList.toggle("is-disabled", !enabled)
    button.classList.toggle("is-loading", Boolean(loading))

    if (loading) {
      button.setAttribute("aria-busy", "true")
    } else {
      button.removeAttribute("aria-busy")
    }

    if (!enabled) {
      button.setAttribute("aria-disabled", "true")
    } else {
      button.removeAttribute("aria-disabled")
    }
  }

  handleSubmit = (event) => {
    const submitter = event.submitter
    const isContinue =
      submitter === this.submitTarget ||
      (submitter?.getAttribute?.("name") === "intent" && submitter?.value === "continue")

    if (!isContinue) return

    if (!this.confirmed || this.submitting) {
      event.preventDefault()
      this.sync()
      return
    }

    this.submitting = true
    this.persistOriginalLabel()
    this.showLoadingLabel()
    this.sync()
  }

  persistOriginalLabel() {
    const button = this.submitTarget
    if (!button.dataset.originalHtml) {
      button.dataset.originalHtml = button.innerHTML
    }
  }

  showLoadingLabel() {
    this.submitTarget.innerHTML =
      `<span class="es-spinner es-spinner--sm" role="status" aria-hidden="true">` +
      `<svg class="es-icon" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">` +
      `<path d="M21 12a9 9 0 1 1-6.219-8.56"/></svg></span>` +
      `<span>Creating workspace…</span>`
  }

  restoreAfterFailure() {
    this.submitting = false
    const button = this.submitTarget
    if (button?.dataset.originalHtml) {
      button.innerHTML = button.dataset.originalHtml
    }
    this.sync()
  }
}
