import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["tab", "panel"]

  select(event) {
    const id = event.params.id
    this.tabTargets.forEach((tab) => {
      const active = tab.dataset.tabsIdParam === String(id)
      tab.classList.toggle("is-active", active)
      tab.setAttribute("aria-selected", active ? "true" : "false")
    })
    this.panelTargets.forEach((panel) => {
      const active = panel.dataset.tabsIdParam === String(id)
      panel.classList.toggle("is-active", active)
      panel.hidden = !active
    })
  }
}
