import { Controller } from "@hotwired/stimulus"
import { FocusTrap } from "es/focus_trap"

// Mobile navigation + Solutions/Products discovery menus.
export default class extends Controller {
  static targets = [
    "panel", "button", "backdrop",
    "solutionsButton", "solutionsMenu", "solutionsItem",
    "productsButton", "productsMenu", "productsItem"
  ]

  connect() {
    this.focusTrap = new FocusTrap()
    this.closeAll()
    this._onDocClick = this.onDocClick.bind(this)
    document.addEventListener("click", this._onDocClick)
  }

  disconnect() {
    document.removeEventListener("click", this._onDocClick)
    this.focusTrap.deactivate()
    document.documentElement.classList.remove("es-mkt-nav-open")
  }

  toggle(event) {
    event?.preventDefault()
    if (this.panelTarget.hidden) {
      this.closeMenus()
      this.openMobile()
    } else {
      this.closeMobile()
    }
  }

  toggleSolutions(event) {
    event?.preventDefault()
    event?.stopPropagation()
    const opening = this.hasSolutionsMenuTarget && this.solutionsMenuTarget.hidden
    this.closeProducts()
    this.closeMobile()
    opening ? this.openSolutions() : this.closeSolutions()
  }

  toggleProducts(event) {
    event?.preventDefault()
    event?.stopPropagation()
    const opening = this.hasProductsMenuTarget && this.productsMenuTarget.hidden
    this.closeSolutions()
    this.closeMobile()
    opening ? this.openProducts() : this.closeProducts()
  }

  openMobile() {
    this.panelTarget.hidden = false
    this.backdropTarget.hidden = false
    this.buttonTarget.setAttribute("aria-expanded", "true")
    document.documentElement.classList.add("es-mkt-nav-open")
    this.focusTrap.activate(this.panelTarget)
  }

  closeMobile() {
    if (!this.hasPanelTarget) return
    this.panelTarget.hidden = true
    this.focusTrap?.deactivate()
    if (this.hasButtonTarget) this.buttonTarget.setAttribute("aria-expanded", "false")
    document.documentElement.classList.remove("es-mkt-nav-open")
    this.syncBackdrop()
  }

  openSolutions() {
    if (!this.hasSolutionsMenuTarget) return
    this.solutionsMenuTarget.hidden = false
    this.solutionsButtonTarget.setAttribute("aria-expanded", "true")
    if (this.hasBackdropTarget) this.backdropTarget.hidden = false
  }

  closeSolutions() {
    if (!this.hasSolutionsMenuTarget) return
    this.solutionsMenuTarget.hidden = true
    if (this.hasSolutionsButtonTarget) this.solutionsButtonTarget.setAttribute("aria-expanded", "false")
    this.syncBackdrop()
  }

  openProducts() {
    if (!this.hasProductsMenuTarget) return
    this.productsMenuTarget.hidden = false
    this.productsButtonTarget.setAttribute("aria-expanded", "true")
    if (this.hasBackdropTarget) this.backdropTarget.hidden = false
  }

  closeProducts() {
    if (!this.hasProductsMenuTarget) return
    this.productsMenuTarget.hidden = true
    if (this.hasProductsButtonTarget) this.productsButtonTarget.setAttribute("aria-expanded", "false")
    this.syncBackdrop()
  }

  closeMenus() {
    this.closeSolutions()
    this.closeProducts()
  }

  close() {
    this.closeMobile()
  }

  closeAll() {
    this.closeMobile()
    this.closeMenus()
  }

  syncBackdrop() {
    if (!this.hasBackdropTarget) return
    const menusOpen =
      (this.hasSolutionsMenuTarget && !this.solutionsMenuTarget.hidden) ||
      (this.hasProductsMenuTarget && !this.productsMenuTarget.hidden) ||
      (this.hasPanelTarget && !this.panelTarget.hidden)
    this.backdropTarget.hidden = !menusOpen
  }

  onDocClick(event) {
    if (this.hasSolutionsItemTarget && this.solutionsItemTarget.contains(event.target)) return
    if (this.hasProductsItemTarget && this.productsItemTarget.contains(event.target)) return
    this.closeMenus()
  }

  keydown(event) {
    if (event.key === "Escape") {
      const trigger = this.hasSolutionsMenuTarget && !this.solutionsMenuTarget.hidden ? this.solutionsButtonTarget :
        (this.hasProductsMenuTarget && !this.productsMenuTarget.hidden ? this.productsButtonTarget : null)
      this.closeAll()
      trigger?.focus()
    }
    if (event.key === "ArrowDown" && event.target === this.solutionsButtonTarget) {
      event.preventDefault()
      this.closeProducts()
      this.openSolutions()
      this.solutionsMenuTarget.querySelector("a")?.focus()
    }
    if (event.key === "ArrowDown" && event.target === this.productsButtonTarget) {
      event.preventDefault()
      this.closeSolutions()
      this.openProducts()
      this.productsMenuTarget.querySelector("a")?.focus()
    }
  }
}
