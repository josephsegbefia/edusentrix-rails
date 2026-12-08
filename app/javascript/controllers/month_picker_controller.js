import { Controller } from "@hotwired/stimulus"
import { formatISOMonth, parseISOMonth, parseISODate } from "es/date_utils"
import { announce } from "es/announce"
import {
  closeNonmodalOverlay,
  formatMonthName,
  openNonmodalOverlay,
  PanelFocusTrap,
  nextOverlayId,
} from "es/picker_common"

export default class extends Controller {
  static targets = ["input", "trigger", "panel", "grid"]

  static values = {
    min: String,
    max: String,
    clearable: { type: Boolean, default: true },
    locale: String,
  }

  connect() {
    this.overlayId = nextOverlayId("month-picker")
    this.focusTrap = new PanelFocusTrap()
    const parsed = parseISOMonth(this.inputTarget.value)
    this.viewYear = parsed?.y ?? new Date().getFullYear()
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
    announce("Month cleared")
  }

  onInputBlur() {
    const raw = this.inputTarget.value.trim()
    if (raw === "") return
    if (!parseISOMonth(raw)) {
      announce("Invalid month. Use YYYY-MM", { assertive: true })
    }
  }

  prevYear(event) {
    event.preventDefault()
    this.viewYear -= 1
    this.renderGrid()
  }

  nextYear(event) {
    event.preventDefault()
    this.viewYear += 1
    this.renderGrid()
  }

  selectMonth(event) {
    event.preventDefault()
    const month = Number(event.currentTarget.dataset.month)
    const value = formatISOMonth({ y: this.viewYear, m: month })
    if (!this.#allowed(value)) return
    this.inputTarget.value = value
    this.inputTarget.dispatchEvent(new Event("change", { bubbles: true }))
    announce(`Selected ${value}`)
    this.close()
  }

  renderGrid() {
    const locale = this.hasLocaleValue ? this.localeValue : undefined
    const selected = parseISOMonth(this.inputTarget.value)
    const header = `<div class="es-calendar__header">
      <button type="button" class="es-btn es-btn--ghost es-btn--sm" data-action="click->month-picker#prevYear" aria-label="Previous year">&lsaquo;</button>
      <div class="es-calendar__title">${this.viewYear}</div>
      <button type="button" class="es-btn es-btn--ghost es-btn--sm" data-action="click->month-picker#nextYear" aria-label="Next year">&rsaquo;</button>
    </div>`
    const months = Array.from({ length: 12 }, (_, i) => i + 1)
      .map((m) => {
        const value = formatISOMonth({ y: this.viewYear, m })
        const disabled = !this.#allowed(value)
        const isSelected = selected && selected.y === this.viewYear && selected.m === m
        return `<button type="button" class="es-calendar__day es-monthpicker__month${isSelected ? " is-selected" : ""}" data-month="${m}" data-action="click->month-picker#selectMonth" ${
          disabled ? "disabled" : ""
        } aria-selected="${isSelected ? "true" : "false"}">${formatMonthName(m, locale)}</button>`
      })
      .join("")
    this.gridTarget.innerHTML = `${header}<div class="es-monthpicker__grid" role="grid">${months}</div>`
  }

  #allowed(isoMonth) {
    if (this.hasMinValue && this.minValue) {
      const min = parseISOMonth(this.minValue) || parseISODate(`${this.minValue}-01`)
      const current = parseISOMonth(isoMonth)
      if (min && current && (current.y < min.y || (current.y === min.y && current.m < min.m))) return false
    }
    if (this.hasMaxValue && this.maxValue) {
      const max = parseISOMonth(this.maxValue) || parseISODate(`${this.maxValue}-01`)
      const current = parseISOMonth(isoMonth)
      if (max && current && (current.y > max.y || (current.y === max.y && current.m > max.m))) return false
    }
    return true
  }
}