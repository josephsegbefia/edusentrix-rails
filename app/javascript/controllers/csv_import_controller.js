import { Controller } from "@hotwired/stimulus"

// Keeps the reviewed import on the server. Confirmation references import_review_id.
export default class extends Controller {
  static values = { frame: { type: String, default: "student_import_preview" }, item: { type: String, default: "student" } }

  static targets = ["file", "confirm", "preview", "submit", "uploadStep", "reviewStep", "error", "reviewId"]

  connect() {
    this.ready = 0
    this.reviewId = ""
  }

  reset() {
    this.ready = 0
    this.reviewId = ""
    this.reviewIdTarget.value = ""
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
    this.reviewId = result?.dataset.importReviewId || ""
    this.reviewIdTarget.value = this.reviewId
    const canImport = result?.dataset.importReady === "1"
    this.ready = canImport ? Number(result?.dataset.importValidRows || 0) : 0
    this.sync()
    result?.focus()
    result?.scrollIntoView({ block: "nearest" })
  }

  submitted(event) {
    this.element.removeAttribute("aria-busy")
    if (!event.detail.fetchResponse) {
      this.ready = 0
      this.reviewId = ""
      this.reviewIdTarget.value = ""
      this.errorTarget.hidden = false
    }
    this.sync()
  }

  sync() {
    const ready = this.ready > 0 && this.reviewId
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