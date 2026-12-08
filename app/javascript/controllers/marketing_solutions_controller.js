import { Controller } from "@hotwired/stimulus"

// Visitor-controlled solution explorer. No autoplay content replacement.
export default class extends Controller {
  static targets = [
    "card",
    "preview",
    "previewTitle",
    "previewHeadline",
    "previewBody",
    "previewIcon",
    "previewImage",
    "previewHighlights",
    "exploreLink",
    "earlyAccessLink",
    "demoLink"
  ]
  static values = { active: { type: String, default: "finance" } }

  connect() {
    this.activate(this.activeValue)
  }

  select(event) {
    const key = event.currentTarget.dataset.solutionKey
    if (!key) return
    this.activate(key)
  }

  keydown(event) {
    if (!["Enter", " ", "ArrowRight", "ArrowLeft", "ArrowDown", "ArrowUp"].includes(event.key)) return
    event.preventDefault()
    const cards = this.cardTargets
    const index = cards.indexOf(event.currentTarget)
    if (index < 0) return

    if (event.key === "Enter" || event.key === " ") {
      this.activate(event.currentTarget.dataset.solutionKey)
      return
    }

    const delta = ["ArrowRight", "ArrowDown"].includes(event.key) ? 1 : -1
    const next = cards[(index + delta + cards.length) % cards.length]
    next?.focus()
    if (next) this.activate(next.dataset.solutionKey)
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

    const accent = activeCard.dataset.solutionAccent || "#6d28d9"
    if (this.hasPreviewTarget) this.previewTarget.style.setProperty("--solution-accent", accent)

    if (this.hasPreviewTitleTarget) this.previewTitleTarget.textContent = activeCard.dataset.solutionName
    if (this.hasPreviewHeadlineTarget) {
      this.previewHeadlineTarget.textContent = activeCard.dataset.solutionHeadline || activeCard.dataset.solutionName
    }
    if (this.hasPreviewBodyTarget) this.previewBodyTarget.textContent = activeCard.dataset.solutionPreview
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
    if (this.hasPreviewHighlightsTarget) {
      let highlights = []
      try {
        highlights = JSON.parse(activeCard.dataset.solutionHighlights || "[]")
      } catch (_error) {
        highlights = []
      }
      this.previewHighlightsTarget.innerHTML = highlights
        .map((item) => `<li>${this.escapeHtml(item)}</li>`)
        .join("")
    }

    const solution = encodeURIComponent(activeCard.dataset.solutionName || "")
    const slug = activeCard.dataset.solutionKey
    if (this.hasExploreLinkTarget && slug) {
      this.exploreLinkTarget.href = `/solutions/${slug}`
      this.exploreLinkTarget.textContent = `Explore ${activeCard.dataset.solutionName}`
    }
    if (this.hasEarlyAccessLinkTarget) {
      this.earlyAccessLinkTarget.href = `/get-started?solution=${solution}`
    }
    if (this.hasDemoLinkTarget) {
      this.demoLinkTarget.href = `/request-demo?solution=${solution}`
    }
  }

  escapeHtml(value) {
    return String(value)
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll(">", "&gt;")
      .replaceAll('"', "&quot;")
      .replaceAll("'", "&#39;")
  }
}
