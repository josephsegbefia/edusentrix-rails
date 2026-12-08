import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "item"]

  filter() {
    const q = this.inputTarget.value.trim().toLowerCase()
    this.itemTargets.forEach((el) => {
      const hay = (el.dataset.search || el.textContent).toLowerCase()
      el.hidden = q.length > 0 && !hay.includes(q)
    })
  }
}
