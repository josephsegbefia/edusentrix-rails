import { Controller } from "@hotwired/stimulus"

// Host controller for the global action-oriented confirmation dialog.
// Used by Turbo.config.forms.confirm and window.EduSentrix.confirm.
export default class extends Controller {
  static targets = ["message", "detail", "confirmButton", "cancelButton"]

  connect() {
    this._resolver = null
    this._confirmed = false
    this._onDialogClosed = () => {
      if (this._confirmed) {
        this._confirmed = false
        return
      }
      this.#settle(false)
    }
    this.element.addEventListener("dialog:closed", this._onDialogClosed)
    window.EduSentrix = window.EduSentrix || {}
    window.EduSentrix.confirm = (options = {}) => this.ask(options)
    this.element.dataset.appConfirmReady = "true"
  }

  disconnect() {
    this.element.removeEventListener("dialog:closed", this._onDialogClosed)
    if (window.EduSentrix?.confirm) delete window.EduSentrix.confirm
    this.#settle(false)
  }

  ask(options = {}) {
    return new Promise((resolve) => {
      this.#settle(false)
      this._confirmed = false
      this._resolver = resolve
      this.#applyOptions(options)
      this.#open()
    })
  }

  confirm(event) {
    event?.preventDefault?.()
    this._confirmed = true
    this.#settle(true)
  }

  cancel(event) {
    event?.preventDefault?.()
    this._confirmed = false
    this.#settle(false)
  }

  #applyOptions(options) {
    const title = options.title || "Please confirm"
    const message = options.message || "Are you sure you want to continue?"
    const detail = options.detail || ""
    const confirmLabel = options.confirmLabel || options.confirm_label || "Confirm"
    const cancelLabel = options.cancelLabel || options.cancel_label || "Cancel"
    const destructive = Boolean(options.destructive)

    const titleEl = this.element.querySelector(".es-dialog__title")
    if (titleEl) titleEl.textContent = title

    if (this.hasMessageTarget) this.messageTarget.textContent = message

    if (this.hasDetailTarget) {
      this.detailTarget.textContent = detail
      this.detailTarget.hidden = !detail
    }

    if (this.hasConfirmButtonTarget) {
      this.confirmButtonTarget.textContent = confirmLabel
      this.confirmButtonTarget.classList.toggle("es-btn--danger", destructive)
      this.confirmButtonTarget.classList.toggle("es-btn--primary", !destructive)
      this.confirmButtonTarget.disabled = false
      this.confirmButtonTarget.removeAttribute("aria-busy")
    }
    if (this.hasCancelButtonTarget) {
      this.cancelButtonTarget.textContent = cancelLabel
      this.cancelButtonTarget.disabled = false
    }

    this.element.classList.toggle("es-confirm-dialog--destructive", destructive)

    const iconBadge = this.element.querySelector(".es-dialog__header .es-icon-tile")
    if (iconBadge) {
      iconBadge.classList.toggle("es-icon-tile--warning", destructive)
      iconBadge.classList.toggle("es-icon-tile--brand", !destructive)
      iconBadge.classList.toggle("es-icon-tile--info", false)
    }
  }

  #open() {
    const id = this.element.querySelector("[role='dialog']")?.id || "es-app-confirm"
    window.dispatchEvent(new CustomEvent("dialog:open", { detail: { id } }))
  }

  #settle(result) {
    const resolver = this._resolver
    this._resolver = null
    if (typeof resolver === "function") resolver(Boolean(result))
  }
}
