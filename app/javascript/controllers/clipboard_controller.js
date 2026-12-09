import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["source"]

  async copy(event) {
    const text = event?.params?.text || this.sourceTarget?.textContent?.trim()
    if (!text) return

    try {
      await navigator.clipboard.writeText(text)
      const button = event.currentTarget
      const original = button.textContent
      button.textContent = "Copied"
      window.setTimeout(() => { button.textContent = original }, 1500)
    } catch (_error) {
      // Fall back silently; local browsers without clipboard permission still show the URL.
    }
  }
}
