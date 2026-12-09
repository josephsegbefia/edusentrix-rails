import { Controller } from "@hotwired/stimulus"

// Progressive enhancement only. Content is visible by default in CSS.
export default class extends Controller {
  static targets = ["item"]

  connect() {
    this.element.classList.add("es-mkt-reveal-ready")
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      this.itemTargets.forEach((el) => el.classList.add("is-visible"))
      return
    }
    this.observer = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add("is-visible")
            this.observer.unobserve(entry.target)
          }
        })
      },
      { threshold: 0.12, rootMargin: "0px 0px -6% 0px" }
    )
    this.itemTargets.forEach((el) => this.observer.observe(el))
  }

  disconnect() {
    this.observer?.disconnect()
  }
}
