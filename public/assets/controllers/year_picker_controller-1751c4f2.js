import { Controller } from "@hotwired/stimulus"
import { parseISOYear } from "es/date_utils"
import { announce } from "es/announce"
import {
  closeNonmodalOverlay,
  openNonmodalOverlay,
  PanelFocusTrap,
  nextOverlayId,
} from "es/picker_common"

const PAGE_SIZE = 12

export default class extends Controller {
  static targets = ["input", "trigger", "panel", "grid"]

  static values = {
    min: String,
    max: String,
    clearable: { type: Boolean, default: true },
  }

  connect() {
    this.overlayId = nextOverlayId("year-picker")
    this.focusTrap = new PanelFocusTrap()
    const selected = parseISOYear(this.inputTarget.value)
    this.rangeStart = selected ? selected - (selected % PAGE_SIZE) : new Date().getFullYear() - 5
    this.renderGrid()
  }

  disconnect() {
    closeNonmodalOverlay(this.overlayId)
    this.focusTrap.deactivate()
  }

  toggle(event) {
    event?.preventDefault()
    if (this.panelTarget.hidden) this.open()
    else this.close()
  }

  open() {
    openNonmodalOverlay({
      panel: this.panelTarget,
      trigger: this.triggerTarget,
      overlayId: this.overlayId,
      onRelease: () => this.focusTrap.deactivate(),
    })
    this.focusTrap.activate(this.panelTarget, { onEscape: () => this.close() })
    this.renderGrid()
  }

  close() {
    closeNonmodalOverlay(this.overlayId)
  }

  clear(event) {
    event?.preventDefault()
    this.inputTarget.value = ""
    this.inputTarget.dispatchEvent(new Event("change", { bubbles: true }))
    announce("Year cleared")
  }

  onInputBlur() {
    const raw = this.inputTarget.value.trim()
    if (raw === "") return
    if (!parseISOYear(raw)) {
      announce("Invalid year. Use YYYY", { assertive: true })
    }
  }

  prevPage(event) {
    event.preventDefault()
    this.rangeStart -= PAGE_SIZE
    this.renderGrid()
  }

  nextPage(event) {
    event.preventDefault()
    this.rangeStart += PAGE_SIZE
    this.renderGrid()
  }

  selectYear(event) {
    event.preventDefault()
    const year = Number(event.currentTarget.dataset.year)
    const str = String(year)
    if (!this.#allowed(year)) return
    this.inputTarget.value = str
    this.inputTarget.dispatchEvent(new Event("change", { bubbles: true }))
    announce(`Selected ${str}`)
    this.close()
  }

  renderGrid() {
    const selected = parseISOYear(this.inputTarget.value)
    const end = this.rangeStart + PAGE_SIZE - 1
    const header = `<div class="es-calendar__header">
      <button type="button" class="es-btn es-btn--ghost es-btn--sm" data-action="click->year-picker#prevPage" aria-label="Previous years">&lsaquo;</button>
      <div class="es-calendar__title">${this.rangeStart} – ${end}</div>
      <button type="button" class="es-btn es-btn--ghost es-btn--sm" data-action="click->year-picker#nextPage" aria-label="Next years">&rsaquo;</button>
    </div>`
    const years = Array.from({ length: PAGE_SIZE }, (_, i) => this.rangeStart + i)
      .map((y) => {
        const disabled = !this.#allowed(y)
        const isSelected = selected === y
        return `<button type="button" class="es-calendar__day es-yearpicker__year${isSelected ? " is-selected" : ""}" data-year="${y}" data-action="click->year-picker#selectYear" ${
          disabled ? "disabled" : ""
        } aria-selected="${isSelected ? "true" : "false"}">${y}</button>`
      })
      .join("")
    this.gridTarget.innerHTML = `${header}<div class="es-yearpicker__grid" role="grid">${years}</div>`
  }

  #allowed(year) {
    const min = this.hasMinValue && this.minValue ? parseISOYear(this.minValue) : null
    const max = this.hasMaxValue && this.maxValue ? parseISOYear(this.maxValue) : null
    if (min && year < min) return false
    if (max && year > max) return false
    return true
  }
}