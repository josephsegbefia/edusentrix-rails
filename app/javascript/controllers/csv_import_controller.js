import { Controller } from "@hotwired/stimulus"

// Keep the selected file in the form while the server renders a real preview.
// A different file always requires a new preview before confirmation.
export default class extends Controller {
  static values = { frame: { type: String, default: "student_import_preview" }, item: { type: String, default: "student" } }

  static targets = ["file", "confirm", "preview", "submit", "uploadStep", "reviewStep", "error"]

  connect() {
    this.ready = 0
  }

  reset() {
    this.ready = 0
    this.previewTarget.replaceChildren()
    this.errorTarget.hidden = true
    this.sync()
  }

  submitting() {
    this.pendingFile = this.fileTarget.files[0]
    this.errorTarget.hidden = true
    this.element.setAttribute("aria-busy", "true")
  }

  review() {
    if (this.pendingFile !== this.fileTarget.files[0]) {
      this.reset()
      return
    }
    const result = this.previewTarget.querySelector("[data-import-result]")
    this.ready = Number(result?.dataset.importValidRows || 0)
    this.sync()
    result?.focus()
    result?.scrollIntoView({ block: "nearest" })
  }

  submitted(event) {
    this.element.removeAttribute("aria-busy")
    if (!event.detail.fetchResponse) {
      this.ready = 0
      this.errorTarget.hidden = false
    }
    this.sync()
  }

  sync() {
    const ready = this.ready > 0
    this.confirmTarget.value = ready ? "1" : "0"
    this.element.dataset.turboFrame = ready ? "_top" : this.frameValue
    this.submitTarget.textContent = ready ? `Import ${this.ready} ${this.itemValue}${this.ready === 1 ? "" : "s"}` : "Preview file"
    this.submitTarget.dataset.turboSubmitsWith = ready ? "Importing…" : "Checking file…"
    this.uploadStepTarget.classList.toggle("is-active", !ready)
    this.reviewStepTarget.classList.toggle("is-active", ready)
    this.uploadStepTarget.toggleAttribute("aria-current", !ready)
    this.reviewStepTarget.toggleAttribute("aria-current", ready)
    ;(ready ? this.reviewStepTarget : this.uploadStepTarget).setAttribute("aria-current", "step")
  }
}
