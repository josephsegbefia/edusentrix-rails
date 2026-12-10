import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["tab", "panel"]

  connect() {
    const selected = this.tabTargets.find((tab) => tab.getAttribute("aria-selected") === "true") || this.tabTargets[0]
    if (selected) this.activate(selected.dataset.tabsIdParam)
  }

  select(event) {
    this.activate(event.params.id)
  }

  navigate(event) {
    const index = this.tabTargets.indexOf(event.target.closest('[role="tab"]'))
    if (index < 0) return
    let next
    if (event.key === "ArrowRight") next = (index + 1) % this.tabTargets.length
    if (event.key === "ArrowLeft") next = (index - 1 + this.tabTargets.length) % this.tabTargets.length
    if (event.key === "Home") next = 0
    if (event.key === "End") next = this.tabTargets.length - 1
    if (next === undefined) return
    event.preventDefault()
    const tab = this.tabTargets[next]
    this.activate(tab.dataset.tabsIdParam)
    tab.focus({ preventScroll: true })
    tab.scrollIntoView({ block: "nearest", inline: "nearest" })
  }

  activate(id) {
    this.tabTargets.forEach((tab) => {
      const active = tab.dataset.tabsIdParam === String(id)
      tab.classList.toggle("is-active", active)
      tab.setAttribute("aria-selected", active ? "true" : "false")
      tab.tabIndex = active ? 0 : -1
    })
    this.panelTargets.forEach((panel) => {
      const active = panel.dataset.tabsIdParam === String(id)
      panel.classList.toggle("is-active", active)
      panel.hidden = !active
    })
  }
}
