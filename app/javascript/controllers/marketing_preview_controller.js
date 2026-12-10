import { Controller } from "@hotwired/stimulus"

// Swap supplied product captures without recreating or altering their content.
export default class extends Controller {
  static targets = ["image", "button"]

  select(event) {
    const button = event.currentTarget
    this.imageTarget.src = button.dataset.image
    this.imageTarget.alt = button.dataset.alt
    this.buttonTargets.forEach((item) => {
      const selected = item === button
      item.classList.toggle("is-active", selected)
      item.setAttribute("aria-pressed", String(selected))
    })
  }
}
