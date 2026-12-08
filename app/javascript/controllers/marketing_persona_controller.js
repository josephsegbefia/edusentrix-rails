import { Controller } from "@hotwired/stimulus"

// Switches illustrative persona product previews on the marketing homepage.
export default class extends Controller {
  static targets = ["tab", "panel"]
  static values = { active: { type: String, default: "owner" } }

  connect() {
    this.show(this.activeValue)
  }

  select(event) {
    event.preventDefault()
    const id = event.currentTarget.dataset.personaId
    if (!id) return
    this.activeValue = id
    this.show(id)
  }

  show(id) {
    this.tabTargets.forEach((tab) => {
      const selected = tab.dataset.personaId === id
      tab.setAttribute("aria-selected", selected ? "true" : "false")
      tab.classList.toggle("is-active", selected)
      tab.tabIndex = selected ? 0 : -1
    })
    this.panelTargets.forEach((panel) => {
      const match = panel.dataset.personaId === id
      panel.hidden = !match
      panel.classList.toggle("is-active", match)
    })
  }

  keydown(event) {
    const keys = ["ArrowRight", "ArrowLeft", "Home", "End"]
    if (!keys.includes(event.key)) return
    event.preventDefault()
    const tabs = this.tabTargets
    const current = tabs.findIndex((t) => t.getAttribute("aria-selected") === "true")
    let next = current
    if (event.key === "ArrowRight") next = (current + 1) % tabs.length
    if (event.key === "ArrowLeft") next = (current - 1 + tabs.length) % tabs.length
    if (event.key === "Home") next = 0
    if (event.key === "End") next = tabs.length - 1
    tabs[next].focus()
    this.activeValue = tabs[next].dataset.personaId
    this.show(this.activeValue)
  }
}
