import { Controller } from "@hotwired/stimulus"

const STORAGE_KEY = "edusentrix-theme"

export default class extends Controller {
  static targets = ["select"]

  connect() {
    this.apply(this.storedPreference())
    this.media = window.matchMedia("(prefers-color-scheme: dark)")
    this.mediaListener = () => {
      if (this.storedPreference() === "system") this.apply("system")
    }
    this.media.addEventListener("change", this.mediaListener)
    if (this.hasSelectTarget) this.selectTarget.value = this.storedPreference()
  }

  disconnect() {
    this.media?.removeEventListener("change", this.mediaListener)
  }

  change(event) {
    const value = event.target.value
    localStorage.setItem(STORAGE_KEY, value)
    this.apply(value)
  }

  storedPreference() {
    return localStorage.getItem(STORAGE_KEY) || "light"
  }

  apply(preference) {
    const dark = preference === "dark" || (preference === "system" && window.matchMedia("(prefers-color-scheme: dark)").matches)
    document.documentElement.classList.toggle("dark", dark)
    document.documentElement.dataset.theme = preference
    document.documentElement.style.colorScheme = dark ? "dark" : "light"
  }
}
