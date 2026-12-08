import { Controller } from "@hotwired/stimulus"

// Visitor-controlled solution explorer. No autoplay content replacement.
export default class extends Controller {
  static targets = ["card", "previewTitle", "previewBody", "previewIcon", "previewImage", "previewCaption", "earlyAccessLink", "demoLink"]
  static values = { active: { type: String, default: "finance" } }

  connect() {
    this.activate(this.activeValue)
  }

  select(event) {
    const key = event.currentTarget.dataset.solutionKey
    if (!key) return
    this.activate(key)
  }

  activate(key) {
    this.activeValue = key
    let activeCard = null
    this.cardTargets.forEach((card) => {
      const match = card.dataset.solutionKey === key
      card.classList.toggle("is-active", match)
      card.setAttribute("aria-current", match ? "true" : "false")
      if (match) activeCard = card
    })
    if (!activeCard) return

    if (this.hasPreviewTitleTarget) this.previewTitleTarget.textContent = activeCard.dataset.solutionName
    if (this.hasPreviewBodyTarget) this.previewBodyTarget.textContent = activeCard.dataset.solutionPreview
    if (this.hasPreviewCaptionTarget) this.previewCaptionTarget.textContent = activeCard.dataset.solutionBlurb || ""
    if (this.hasPreviewIconTarget) {
      this.previewIconTarget.innerHTML = activeCard.querySelector(".es-mkt-solution__icon")?.innerHTML || ""
    }
    if (this.hasPreviewImageTarget) {
      const src = activeCard.dataset.solutionImage
      const alt = activeCard.dataset.solutionImageAlt || activeCard.dataset.solutionName
      if (src) {
        this.previewImageTarget.src = src
        this.previewImageTarget.alt = alt
        this.previewImageTarget.hidden = false
      }
    }

    const solution = encodeURIComponent(activeCard.dataset.solutionName || "")
    if (this.hasEarlyAccessLinkTarget) {
      this.earlyAccessLinkTarget.href = `/get-started?solution=${solution}`
    }
    if (this.hasDemoLinkTarget) {
      this.demoLinkTarget.href = `/request-demo?solution=${solution}`
    }
  }
}
