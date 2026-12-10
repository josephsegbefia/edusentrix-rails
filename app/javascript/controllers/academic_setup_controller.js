import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  toggleLevel(event) {
    const streams = event.currentTarget.closest("[data-academic-level]")?.querySelector('input[type="number"]')
    if (streams) streams.disabled = !event.currentTarget.checked
  }

  selectStage(event) {
    event.currentTarget.closest("[data-academic-stage]")?.querySelectorAll('input[type="checkbox"]:not(:disabled)').forEach((input) => {
      input.checked = true
      input.dispatchEvent(new Event("change", { bubbles: true }))
    })
  }
}
