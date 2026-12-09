import { Controller } from "@hotwired/stimulus"

// Opens a Ui::Dialog by id without inline onclick handlers.
export default class extends Controller {
  static values = {
    id: String,
  }

  open(event) {
    event?.preventDefault()
    const id = this.idValue
    if (!id) return

    window.dispatchEvent(
      new CustomEvent("dialog:open", {
        detail: { id },
      })
    )
  }
}
