import { Controller } from "@hotwired/stimulus"
import {
  addMonths,
  buildMonthGrid,
  formatISODate,
  isDateDisabled,
  parseISODate,
  todayLocal,
} from "es/date_utils"
import { announce } from "es/announce"
import {
  closeNonmodalOverlay,
  formatMonthYear,
  openNonmodalOverlay,
  PanelFocusTrap,
  weekdayLabels,
  nextOverlayId,
} from "es/picker_common"

export default class extends Controller {
  static targets = ["input", "hidden", "trigger", "panel", "calendar"]

  static values = {
    weekStartsOn: { type: Number, default: 1 },
    min: String,
    max: String,
    disabledDates: { type: Array, default: [] },
    clearable: { type: Boolean, default: true },
    locale: String,
  }

  connect() {
    this.overlayId = nextOverlayId("date-picker")
    this.focusTrap = new PanelFocusTrap()
    this.viewYear = null
    this.viewMonth = null
    this.#syncViewFromValue()
    this.renderCalendar()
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
    this.#syncViewFromValue()
    this.renderCalendar()
    openNonmodalOverlay({
      panel: this.panelTarget,
      trigger: this.hasTriggerTarget ? this.triggerTarget : this.inputTarget,
      overlayId: this.overlayId,
      onEscape: () => this.close(),
      onRelease: () => this.focusTrap.deactivate(),
    })
    this.focusTrap.activate(this.panelTarget, { onEscape: () => this.close() })
    const selected = this.panelTarget.querySelector(".es-calendar__day[aria-selected='true']")
    if (selected) selected.focus()
  }

  close() {
    closeNonmodalOverlay(this.overlayId)
  }

  closeOnEscape(event) {
    if (event.key === "Escape" && !this.panelTarget.hidden) {
      event.stopPropagation()
      this.close()
    }
  }

  clear(event) {
    event?.preventDefault()
    this.#commitValue("")
    announce("Date cleared")
  }

  onInputChange() {
    const parsed = parseISODate(this.inputTarget.value)
    if (parsed) {
      this.#commitValue(formatISODate(parsed), { silent: true })
      this.#syncViewFromValue()
      this.renderCalendar()
    }
  }

  onInputBlur() {
    const raw = this.inputTarget.value.trim()
    if (raw === "") {
      this.#commitValue("")
      return
    }
    const parsed = parseISODate(raw)
    if (!parsed) {
      announce("Invalid date. Use YYYY-MM-DD", { assertive: true })
      return
    }
  }

  prevMonth(event) {
    event.preventDefault()
    const next = addMonths({ y: this.viewYear, m: this.viewMonth, d: 1 }, -1)
    this.viewYear = next.y
    this.viewMonth = next.m
    this.renderCalendar()
  }

  nextMonth(event) {
    event.preventDefault()
    const next = addMonths({ y: this.viewYear, m: this.viewMonth, d: 1 }, 1)
    this.viewYear = next.y
    this.viewMonth = next.m
    this.renderCalendar()
  }

  today(event) {
    event.preventDefault()
    const t = todayLocal()
    if (this.#disabled(t)) return
    this.#selectDate(t)
  }

  selectDay(event) {
    event.preventDefault()
    const btn = event.currentTarget
  /** @type {string | undefined} */
    const iso = btn.dataset.date
    if (!iso) return
    const parsed = parseISODate(iso)
    if (!parsed || this.#disabled(parsed)) return
    this.#selectDate(parsed)
  }

  onGridKeydown(event) {
    const btn = event.target
    if (!btn.classList?.contains("es-calendar__day")) return
    const iso = btn.dataset.date
    const parsed = parseISODate(iso)
    if (!parsed) return

    let delta = 0
    if (event.key === "ArrowLeft") delta = -1
    else if (event.key === "ArrowRight") delta = 1
    else if (event.key === "ArrowUp") delta = -7
    else if (event.key === "ArrowDown") delta = 7
    else if (event.key === "Enter" || event.key === " ") {
      event.preventDefault()
      this.selectDay({ preventDefault: () => {}, currentTarget: btn })
      return
    } else return

    event.preventDefault()
    const next = this.#dateFromIndex(btn.dataset.index, delta)
    if (!next) return
    const focusEl = this.calendarTarget.querySelector(`[data-index="${next.index}"]`)
    focusEl?.focus()
    if (next.crossMonth) {
      this.viewYear = next.date.y
      this.viewMonth = next.date.m
      this.renderCalendar()
      this.calendarTarget.querySelector(`[data-index="${next.index}"]`)?.focus()
    }
  }

  renderCalendar() {
    const locale = this.hasLocaleValue ? this.localeValue : undefined
    const grid = buildMonthGrid(this.viewYear, this.viewMonth, this.weekStartsOnValue)
    const today = todayLocal()
    const selectedIso = parseISODate(this.inputTarget.value)
    const min = this.hasMinValue && this.minValue ? parseISODate(this.minValue) : null
    const max = this.hasMaxValue && this.maxValue ? parseISODate(this.maxValue) : null

    const header = `<div class="es-calendar__header">
        <button type="button" class="es-btn es-btn--ghost es-btn--sm" data-action="click->date-picker#prevMonth" aria-label="Previous month">&lsaquo;</button>
        <div class="es-calendar__title">${formatMonthYear(this.viewYear, this.viewMonth, locale)}</div>
        <button type="button" class="es-btn es-btn--ghost es-btn--sm" data-action="click->date-picker#nextMonth" aria-label="Next month">&rsaquo;</button>
      </div>`

    const weekdays = `<div class="es-calendar__weekdays">${weekdayLabels(this.weekStartsOnValue, locale)
      .map((w) => `<div class="es-calendar__weekday">${w}</div>`)
      .join("")}</div>`

    const days = grid
      .map((date, index) => {
        const iso = formatISODate(date)
        const outside = date.m !== this.viewMonth
        const disabled = isDateDisabled(date, { min, max, disabled: this.disabledDatesValue })
        const isToday = iso === formatISODate(today)
        const isSelected = selectedIso && iso === formatISODate(selectedIso)
        const cls = ["es-calendar__day", outside && "is-outside", isToday && "is-today", isSelected && "is-selected"]
          .filter(Boolean)
          .join(" ")
        return `<button type="button" class="${cls}" data-date="${iso}" data-index="${index}" data-action="click->date-picker#selectDay" ${
          disabled ? "disabled" : ""
        } aria-selected="${isSelected ? "true" : "false"}" tabindex="${isSelected ? "0" : "-1"}">${date.d}</button>`
      })
      .join("")

    this.calendarTarget.innerHTML = `${header}${weekdays}
      <div class="es-calendar__grid" role="grid" data-action="keydown->date-picker#onGridKeydown">${days}</div>
      <div class="es-datepicker__footer">
        <button type="button" class="es-btn es-btn--ghost es-btn--sm" data-action="click->date-picker#today">Today</button>
      </div>`
  }

  #selectDate(date) {
    const iso = formatISODate(date)
    this.#commitValue(iso)
    announce(`Selected ${iso}`)
    this.close()
  }

  #commitValue(iso, { silent = false } = {}) {
    this.inputTarget.value = iso
    if (this.hasHiddenTarget) this.hiddenTarget.value = iso
    this.inputTarget.dispatchEvent(new Event("input", { bubbles: true }))
    this.inputTarget.dispatchEvent(new Event("change", { bubbles: true }))
    if (!silent && iso) this.renderCalendar()
  }

  #disabled(date) {
    const min = this.hasMinValue && this.minValue ? parseISODate(this.minValue) : null
    const max = this.hasMaxValue && this.maxValue ? parseISODate(this.maxValue) : null
    return isDateDisabled(date, { min, max, disabled: this.disabledDatesValue })
  }

  #syncViewFromValue() {
    const parsed = parseISODate(this.inputTarget.value) || todayLocal()
    this.viewYear = parsed.y
    this.viewMonth = parsed.m
  }

  #dateFromIndex(indexStr, delta) {
    const index = Number(indexStr) + delta
    if (index < 0 || index > 41) return null
    const grid = buildMonthGrid(this.viewYear, this.viewMonth, this.weekStartsOnValue)
    const date = grid[index]
    return { date, index, crossMonth: date.m !== this.viewMonth }
  }
}