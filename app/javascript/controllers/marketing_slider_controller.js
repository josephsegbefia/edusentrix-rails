import { Controller } from "@hotwired/stimulus"

// Accessible autoplay slider for marketing sections. Respects reduced motion.
export default class extends Controller {
  static targets = ["slide", "dot", "status"]
  static values = {
    index: { type: Number, default: 0 },
    interval: { type: Number, default: 5200 }
  }

  connect() {
    this.show(this.indexValue)
    this.start()
  }

  disconnect() {
    this.stop()
  }

  start() {
    this.stop()
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return
    if (this.slideTargets.length < 2) return
    this.timer = window.setInterval(() => this.next(), this.intervalValue)
  }

  stop() {
    if (this.timer) window.clearInterval(this.timer)
    this.timer = null
  }

  next(event) {
    event?.preventDefault()
    this.show((this.indexValue + 1) % this.slideTargets.length)
  }

  prev(event) {
    event?.preventDefault()
    this.show((this.indexValue - 1 + this.slideTargets.length) % this.slideTargets.length)
  }

  go(event) {
    event.preventDefault()
    const idx = Number(event.currentTarget.dataset.index)
    if (Number.isNaN(idx)) return
    this.show(idx)
    this.start()
  }

  show(index) {
    this.indexValue = index
    this.slideTargets.forEach((slide, i) => {
      const active = i === index
      slide.hidden = !active
      slide.classList.toggle("is-active", active)
      slide.setAttribute("aria-hidden", active ? "false" : "true")
    })
    this.dotTargets.forEach((dot, i) => {
      const active = i === index
      dot.classList.toggle("is-active", active)
      dot.setAttribute("aria-current", active ? "true" : "false")
    })
    if (this.hasStatusTarget) {
      this.statusTarget.textContent = `Slide ${index + 1} of ${this.slideTargets.length}`
    }
  }
}
