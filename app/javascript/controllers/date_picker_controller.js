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
  formatDisplayDate,
  formatMonthYear,
  nextOverlayId,
  weekdayLabels,
} from "es/picker_common"
import { OverlayManager } from "es/overlay_manager"

export default class extends Controller {
  static targets = ["hidden", "trigger", "display", "clear", "backdrop", "panel", "calendar"]

  static values = {
    weekStartsOn: { type: Number, default: 0 },
    min: String,
    max: String,
    disabledDates: { type: Array, default: [] },
    clearable: { type: Boolean, default: true },
    locale: String,
    placeholder: { type: String, default: "Select date" },
  }

  connect() {
    this.overlayId = nextOverlayId("date-picker")
    this.viewYear = null
    this.viewMonth = null
    this._onTriggerPointerDown = (event) => {
      // Keep OverlayManager from treating the trigger as an outside dismiss
      // (which would close then immediately reopen on the click).
      if (!this.panelTarget.hidden) event.stopPropagation()
    }
    this.triggerTarget.addEventListener("mousedown", this._onTriggerPointerDown)
    this.#syncViewFromValue()
    this.#syncDisplay()
    this.#syncClearVisibility()
  }

  disconnect() {
    this.triggerTarget?.removeEventListener("mousedown", this._onTriggerPointerDown)
    this.#teardownOverlay()
  }

  toggle(event) {
    event?.preventDefault()
    if (this.panelTarget.hidden) this.open()
    else this.close()
  }

  onTriggerKeydown(event) {
    if (event.key === "Enter" || event.key === " ") {
      event.preventDefault()
      this.toggle(event)
    }
  }

  open() {
    this.#syncViewFromValue()
    this.renderCalendar()

    this.backdropTarget.hidden = false
    this.panelTarget.hidden = false
    this.triggerTarget.setAttribute("aria-expanded", "true")
    this.triggerTarget.classList.add("is-open")

    OverlayManager.push({
      id: this.overlayId,
      kind: "modal",
      el: this.panelTarget,
      dismissOnOutside: true,
      onEscape: (ev) => {
        ev.preventDefault()
        this.close()
      },
      release: () => this.#onOverlayRelease(),
    })

    const selected = this.panelTarget.querySelector(".es-calendar__day[aria-selected='true']")
    ;(selected || this.panelTarget.querySelector("button.es-calendar__day:not([disabled])"))?.focus()
  }

  close(event) {
    event?.preventDefault?.()
    if (this.panelTarget.hidden) return
    if (OverlayManager.has(this.overlayId)) {
      OverlayManager.pop(this.overlayId)
    } else {
      this.#onOverlayRelease()
    }
  }

  closeOnEscape(event) {
    if (event.key === "Escape" && !this.panelTarget.hidden) {
      event.stopPropagation()
      this.close()
    }
  }

  clear(event) {
    event?.preventDefault()
    event?.stopPropagation?.()
    this.#commitValue("")
    announce("Date cleared")
    this.close()
  }

  cancel(event) {
    event?.preventDefault()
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

  prevYear(event) {
    event.preventDefault()
    const next = addMonths({ y: this.viewYear, m: this.viewMonth, d: 1 }, -12)
    this.viewYear = next.y
    this.viewMonth = next.m
    this.renderCalendar()
  }

  nextYear(event) {
    event.preventDefault()
    const next = addMonths({ y: this.viewYear, m: this.viewMonth, d: 1 }, 12)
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
    event.stopPropagation()
    const btn = event.currentTarget
    const iso = btn.dataset.date
    if (!iso) return
    const parsed = parseISODate(iso)
    if (!parsed || this.#disabled(parsed)) return
    this.#selectDate(parsed)
  }

  onGridKeydown(event) {
    const btn = event.target
    if (!btn.classList?.contains("es-calendar__day") || btn.tagName !== "BUTTON") return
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
      this.selectDay({ preventDefault() {}, stopPropagation() {}, currentTarget: btn })
      return
    } else return

    event.preventDefault()
    const next = this.#dateFromIndex(btn.dataset.index, delta)
    if (!next) return
    if (next.crossMonth) {
      this.viewYear = next.date.y
      this.viewMonth = next.date.m
      this.renderCalendar()
    }
    this.calendarTarget.querySelector(`button.es-calendar__day[data-index="${next.index}"]`)?.focus()
  }

  renderCalendar() {
    const locale = this.hasLocaleValue && this.localeValue ? this.localeValue : undefined
    const grid = buildMonthGrid(this.viewYear, this.viewMonth, this.weekStartsOnValue)
    const today = todayLocal()
    const selectedIso = parseISODate(this.hiddenTarget.value)
    const min = this.hasMinValue && this.minValue ? parseISODate(this.minValue) : null
    const max = this.hasMaxValue && this.maxValue ? parseISODate(this.maxValue) : null

    const navBtn = (action, label, double = false) => {
      const chevron = action.includes("prev") ? "‹" : "›"
      const content = double ? `${chevron}${chevron}` : chevron
      return `<button type="button" class="es-datepicker__nav" data-action="click->date-picker#${action}" aria-label="${label}">${content}</button>`
    }

    const header = `<div class="es-calendar__header">
        <div class="es-datepicker__nav-group">
          ${navBtn("prevYear", "Previous year", true)}
          ${navBtn("prevMonth", "Previous month")}
        </div>
        <div class="es-calendar__title">${formatMonthYear(this.viewYear, this.viewMonth, locale)}</div>
        <div class="es-datepicker__nav-group">
          ${navBtn("nextMonth", "Next month")}
          ${navBtn("nextYear", "Next year", true)}
        </div>
      </div>`

    const weekdays = `<div class="es-calendar__weekdays">${weekdayLabels(this.weekStartsOnValue, locale)
      .map((w) => `<div class="es-calendar__weekday">${w.slice(0, 2)}</div>`)
      .join("")}</div>`

    const days = grid
      .map((date, index) => {
        const iso = formatISODate(date)
        const outside = date.m !== this.viewMonth
        if (outside) {
          return `<span class="es-calendar__day is-outside" data-index="${index}" aria-hidden="true">${date.d}</span>`
        }
        const disabled = isDateDisabled(date, { min, max, disabled: this.disabledDatesValue })
        const isToday = iso === formatISODate(today)
        const isSelected = selectedIso && iso === formatISODate(selectedIso)
        const cls = ["es-calendar__day", isToday && "is-today", isSelected && "is-selected"]
          .filter(Boolean)
          .join(" ")
        return `<button type="button" class="${cls}" data-date="${iso}" data-index="${index}" data-action="click->date-picker#selectDay" ${
          disabled ? "disabled" : ""
        } aria-selected="${isSelected ? "true" : "false"}" tabindex="${isSelected ? "0" : "-1"}">${date.d}${
          isToday && !isSelected ? '<span class="es-calendar__today-dot" aria-hidden="true"></span>' : ""
        }</button>`
      })
      .join("")

    this.calendarTarget.innerHTML = `${header}${weekdays}
      <div class="es-calendar__grid" role="grid" data-action="keydown->date-picker#onGridKeydown">${days}</div>
      <div class="es-datepicker__footer">
        <button type="button" class="es-btn es-btn--ghost es-btn--sm es-datepicker__today" data-action="click->date-picker#today">Today</button>
        <button type="button" class="es-btn es-btn--ghost es-btn--sm" data-action="click->date-picker#cancel">Cancel</button>
      </div>`
  }

  #selectDate(date) {
    const iso = formatISODate(date)
    this.#commitValue(iso)
    const locale = this.hasLocaleValue && this.localeValue ? this.localeValue : "en-US"
    announce(`Selected ${formatDisplayDate(date, locale)}`)
    this.close()
  }

  #commitValue(iso) {
    this.hiddenTarget.value = iso
    this.hiddenTarget.dispatchEvent(new Event("input", { bubbles: true }))
    this.hiddenTarget.dispatchEvent(new Event("change", { bubbles: true }))
    this.#syncDisplay()
    this.#syncClearVisibility()
    this.triggerTarget.classList.toggle("is-empty", !iso)
  }

  #syncDisplay() {
    const parsed = parseISODate(this.hiddenTarget.value)
    const locale = this.hasLocaleValue && this.localeValue ? this.localeValue : "en-US"
    this.displayTarget.textContent = parsed
      ? formatDisplayDate(parsed, locale)
      : this.placeholderValue
  }

  #syncClearVisibility() {
    if (!this.hasClearTarget) return
    const show = this.clearableValue && !!this.hiddenTarget.value
    this.clearTarget.hidden = !show
    this.clearTarget.classList.toggle("is-hidden", !show)
  }

  #disabled(date) {
    const min = this.hasMinValue && this.minValue ? parseISODate(this.minValue) : null
    const max = this.hasMaxValue && this.maxValue ? parseISODate(this.maxValue) : null
    return isDateDisabled(date, { min, max, disabled: this.disabledDatesValue })
  }

  #syncViewFromValue() {
    const parsed = parseISODate(this.hiddenTarget.value) || todayLocal()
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

  #onOverlayRelease() {
    this.backdropTarget.hidden = true
    this.panelTarget.hidden = true
    this.triggerTarget.setAttribute("aria-expanded", "false")
    this.triggerTarget.classList.remove("is-open")
  }

  #teardownOverlay() {
    if (OverlayManager.has(this.overlayId)) {
      OverlayManager.pop(this.overlayId)
    } else if (this.hasPanelTarget && !this.panelTarget.hidden) {
      this.#onOverlayRelease()
    }
  }
}
