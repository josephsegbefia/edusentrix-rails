import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["sidebar", "overlay", "mobileNav"]
  static classes = ["collapsed", "open"]

  connect() {
    const collapsed = window.localStorage.getItem("es.workspace.sidebarCollapsed") === "1"
    if (collapsed) this.sidebarTarget.classList.add(this.collapsedClass)
  }

  toggleSidebar() {
    this.sidebarTarget.classList.toggle(this.collapsedClass)
    const collapsed = this.sidebarTarget.classList.contains(this.collapsedClass)
    window.localStorage.setItem("es.workspace.sidebarCollapsed", collapsed ? "1" : "0")
  }

  openMobile() {
    this.mobileNavTarget.classList.add(this.openClass)
    this.overlayTarget.hidden = false
    this.overlayTarget.classList.add(this.openClass)
    document.body.style.overflow = "hidden"
  }

  closeMobile() {
    this.mobileNavTarget.classList.remove(this.openClass)
    this.overlayTarget.classList.remove(this.openClass)
    this.overlayTarget.hidden = true
    document.body.style.overflow = ""
  }
}
