import { Controller } from "@hotwired/stimulus"
import { OverlayManager } from "es/overlay_manager"

const COLLAPSED_KEY = "es.workspace.sidebarCollapsed"
const GROUPS_KEY = "es.workspace.sidebarGroups"
const MOBILE_OVERLAY_ID = "workspace-mobile-navigation"

export default class extends Controller {
  static targets = ["sidebar", "overlay", "mobileNav", "mobileTrigger", "collapseToggle", "groupToggle"]
  static classes = ["collapsed", "open"]

  connect() {
    this.mobileQuery = window.matchMedia("(max-width: 960px)")
    this.onBreakpointChange = () => {
      if (!this.mobileQuery.matches) this.closeMobile()
    }
    this.mobileQuery.addEventListener("change", this.onBreakpointChange)
    this.onBeforeCache = () => this.closeMobile()
    document.addEventListener("turbo:before-cache", this.onBeforeCache)

    this.groupStates = {}
    try {
      const stored = JSON.parse(this.readPreference(GROUPS_KEY) || "{}")
      if (stored && typeof stored === "object") this.groupStates = stored
    } catch { /* Invalid saved preferences fall back to the current page. */ }
    this.groupToggleTargets.forEach((toggle) => {
      const key = toggle.dataset.group
      this.groupStates[key] = toggle.dataset.current === "true" || this.groupStates[key] === true
    })
    this.setCollapsed(this.readPreference(COLLAPSED_KEY) === "1")
    this.hideMobile()
  }

  disconnect() {
    this.closeMobile()
    this.mobileQuery?.removeEventListener("change", this.onBreakpointChange)
    document.removeEventListener("turbo:before-cache", this.onBeforeCache)
  }

  toggleSidebar() {
    const collapsed = !this.sidebarTarget.classList.contains(this.collapsedClass)
    this.setCollapsed(collapsed)
    this.savePreference(COLLAPSED_KEY, collapsed ? "1" : "0")
  }

  setCollapsed(collapsed) {
    this.sidebarTarget.classList.toggle(this.collapsedClass, collapsed)
    this.collapseToggleTargets.forEach((toggle) => {
      const label = collapsed ? "Expand sidebar" : "Collapse sidebar"
      toggle.setAttribute("aria-label", label)
      toggle.setAttribute("aria-expanded", String(!collapsed))
      toggle.title = label
    })
    this.applyGroupStates()
  }

  toggleGroup(event) {
    const key = event.currentTarget.dataset.group
    this.groupStates[key] = !this.groupStates[key]
    this.savePreference(GROUPS_KEY, JSON.stringify(this.groupStates))
    this.applyGroupStates()
  }

  applyGroupStates() {
    const collapsed = this.sidebarTarget.classList.contains(this.collapsedClass)
    this.groupToggleTargets.forEach((toggle) => {
      const expanded = (collapsed && toggle.dataset.surface === "desktop") || this.groupStates[toggle.dataset.group]
      toggle.setAttribute("aria-expanded", String(!!expanded))
      const links = document.getElementById(toggle.getAttribute("aria-controls"))
      if (links) links.hidden = !expanded
    })
  }

  openMobile() {
    if (!this.mobileQuery.matches || OverlayManager.has(MOBILE_OVERLAY_ID)) return
    this.mobileNavTarget.hidden = false
    this.mobileNavTarget.inert = false
    this.overlayTarget.hidden = false
    this.sidebarTarget.inert = true
    this.mobileTriggerTarget.setAttribute("aria-expanded", "true")
    // Commit the off-screen position before starting the entrance transition.
    this.mobileNavTarget.getBoundingClientRect()
    this.mobileNavTarget.classList.add(this.openClass)
    OverlayManager.push({
      id: MOBILE_OVERLAY_ID,
      kind: "modal",
      el: this.mobileNavTarget,
      onEscape: () => this.closeMobile(),
      release: () => this.hideMobile(),
    })
  }

  closeMobile() {
    if (OverlayManager.has(MOBILE_OVERLAY_ID)) OverlayManager.pop(MOBILE_OVERLAY_ID)
    else this.hideMobile()
  }

  hideMobile() {
    this.sidebarTarget.inert = false
    this.mobileNavTarget.classList.remove(this.openClass)
    this.mobileNavTarget.inert = true
    this.mobileNavTarget.hidden = true
    this.overlayTarget.hidden = true
    this.mobileTriggerTarget.setAttribute("aria-expanded", "false")
  }

  readPreference(key) {
    try { return window.localStorage.getItem(key) } catch { return null }
  }

  savePreference(key, value) {
    try { window.localStorage.setItem(key, value) } catch { /* Navigation also works without storage. */ }
  }
}
