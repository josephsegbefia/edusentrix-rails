import { Controller } from "@hotwired/stimulus"
import {
  addMonths,
  buildMonthGrid,
  compareDates,
  daysBetween,
  formatISODate,
  isAfter,
  isBefore,
  isDateDisabled,
  isSameDate,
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
  static targets = ["display", "startInput", "endInput", "trigger", "panel", "calendar"]

  static values = {
    weekStartsOn: { type: Number, default: 1 },
    min: String,
    max: String,
    maxRangeDays: Number,
    clearable: { type: Boolean, default: true },
    applyMode: { type: Boolean, default: false },
    locale: String,
  }

  connect() {
    this.overlayId = nextOverlayId("date-range")
    this.focusTrap = new PanelFocusTrap()
    this.viewYear = todayLocal().y
    this.viewMonth = todayLocal().m
    this.anchor = null
    this.pendingStart = parseISODate(this.startInputTarget.value)
    this.pendingEnd = parseISODate(this.endInputTarget.value)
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
    this.pendingStart = parseISODate(this.startInputTarget.value)
    this.pendingEnd = parseISODate(this.endInputTarget.value)
    this.anchor = null
    openNonmodalOverlay({
      panel: this.panelTarget,
      trigger: this.triggerTarget,
      overlayId: this.overlayId,
      onEscape: () => this.close(),
      onRelease: () => this.focusTrap.deactivate(),
    })
    this.focusTrap.activate(this.panelTarget, { onEscape: () => this.close() })
    this.renderCalendar()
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
    this.pendingStart = null
    this.pendingEnd = null
    this.#commit("", "")
    announce("Date range cleared")
  }

  apply(event) {
    event.preventDefault()
    if (!this.pendingStart) return
    const start = this.pendingStart
    const end = this.pendingEnd || this.pendingStart
    if (!this.#validRange(start, end)) {
      announce("Invalid date range", { assertive: true })
      return
    }
    this.#commit(formatISODate(start), formatISODate(end))
    this.close()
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

  selectDay(event) {
    event.preventDefault()
    const iso = event.currentTarget.dataset.date
    const date = parseISODate(iso)
    if (!date || this.#disabled(date)) return

    if (!this.anchor || (this.pendingStart && this.pendingEnd)) {
      this.anchor = date
      this.pendingStart = date
      this.pendingEnd = null
    } else {
      let start = this.anchor
      let end = date
      if (isAfter(start, end)) [start, end] = [end, start]
      if (!this.#validRange(start, end)) {
        announce("Range exceeds allowed span", { assertive: true })
        return
      }
      this.pendingStart = start
      this.pendingEnd = end
      if (!this.applyModeValue) {
        this.#commit(formatISODate(start), formatISODate(end))
        announce(`Range ${formatISODate(start)} to ${formatISODate(end)}`)
        this.close()
        return
      }
    }
    this.renderCalendar()
  }

  renderCalendar() {
    const locale = this.hasLocaleValue ? this.localeValue : undefined
    const grid = buildMonthGrid(this.viewYear, this.viewMonth, this.weekStartsOnValue)
    const today = todayLocal()
    const min = this.hasMinValue && this.minValue ? parseISODate(this.minValue) : null
    const max = this.hasMaxValue && this.maxValue ? parseISODate(this.maxValue) : null
    const start = this.pendingStart
    const end = this.pendingEnd || (this.anchor && !this.pendingEnd ? this.anchor : null)

    const header = `<div class="es-calendar__header">
      <button type="button" class="es-btn es-btn--ghost es-btn--sm" data-action="click->date-range-picker#prevMonth" aria-label="Previous month">&lsaquo;</button>
      <div class="es-calendar__title">${formatMonthYear(this.viewYear, this.viewMonth, locale)}</div>
      <button type="button" class="es-btn es-btn--ghost es-btn--sm" data-action="click->date-range-picker#nextMonth" aria-label="Next month">&rsaquo;</button>
    </div>`

    const weekdays = `<div class="es-calendar__weekdays">${weekdayLabels(this.weekStartsOnValue, locale)
      .map((w) => `<div class="es-calendar__weekday">${w}</div>`)
      .join("")}</div>`

    const days = grid
      .map((date, index) => {
        const iso = formatISODate(date)
        const outside = date.m !== this.viewMonth
        const disabled = this.#disabled(date)
        const inRange =
          start &&
          end &&
          compareDates(date, start) >= 0 &&
          compareDates(date, end) <= 0
        const inPreview =
          start &&
          !end &&
          this.anchor &&
          ((compareDates(date, start) >= 0 && compareDates(date, this.anchor) <= 0) ||
            (compareDates(date, this.anchor) >= 0 && compareDates(date, start) <= 0))
        const isToday = isSameDate(date, today)
        const isEndpoint = (start && isSameDate(date, start)) || (end && isSameDate(date, end))
        const cls = [
          "es-calendar__day",
          outside && "is-outside",
          isToday && "is-today",
          (inRange || inPreview) && "is-in-range",
          isEndpoint && "is-selected",
        ]
          .filter(Boolean)
          .join(" ")
        return `<button type="button" class="${cls}" data-date="${iso}" data-index="${index}" data-action="click->date-range-picker#selectDay" ${
          disabled ? "disabled" : ""
        } aria-selected="${isEndpoint ? "true" : "false"}">${date.d}</button>`
      })
      .join("")

    const footer = this.applyModeValue
      ? `<div class="es-datepicker__footer">
          <button type="button" class="es-btn es-btn--primary es-btn--sm" data-action="click->date-range-picker#apply" ${
            this.pendingStart ? "" : "disabled"
          }>Apply</button>
        </div>`
      : ""

    this.calendarTarget.innerHTML = `${header}${weekdays}
      <div class="es-calendar__grid" role="grid">${days}</div>${footer}`
  }

  #commit(startIso, endIso) {
    this.startInputTarget.value = startIso
    this.endInputTarget.value = endIso
    this.displayTarget.value = startIso && endIso ? `${startIso} – ${endIso}` : ""
    this.startInputTarget.dispatchEvent(new Event("change", { bubbles: true }))
    this.endInputTarget.dispatchEvent(new Event("change", { bubbles: true }))
  }

  #disabled(date) {
    const min = this.hasMinValue && this.minValue ? parseISODate(this.minValue) : null
    const max = this.hasMaxValue && this.maxValue ? parseISODate(this.maxValue) : null
    return isDateDisabled(date, { min, max })
  }

  #validRange(start, end) {
    if (isAfter(start, end)) return false
    if (this.hasMaxRangeDaysValue && this.maxRangeDaysValue > 0) {
      if (daysBetween(start, end) > this.maxRangeDaysValue) return false
    }
    if (this.hasMinValue && this.minValue) {
      const min = parseISODate(this.minValue)
      if (min && isBefore(start, min)) return false
    }
    if (this.hasMaxValue && this.maxValue) {
      const max = parseISODate(this.maxValue)
      if (max && isAfter(end, max)) return false
    }
    return true
  }
}