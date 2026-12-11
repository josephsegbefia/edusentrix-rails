import { Controller } from "@hotwired/stimulus"
import { OverlayManager } from "es/overlay_manager"
import { bindReposition } from "es/positioning"
import { announce } from "es/announce"
import { uid } from "es/id"

export default class extends Controller {
  static targets = [
    "native",
    "trigger",
    "panel",
    "list",
    "value",
    "tags",
    "search",
    "clear",
    "status",
    "option",
  ]

  static values = {
    multiple: Boolean,
    searchable: Boolean,
    clearable: Boolean,
    readonly: Boolean,
    placeholder: String,
    url: String,
    parent: String,
    maxSelected: Number,
    matchWidth: { type: Boolean, default: true },
  }

  connect() {
    this.overlayId = uid("select")
    this.opened = false
    this.highlightIndex = -1
    this.typeahead = ""
    this.typeaheadTimer = null
    this.searchTimer = null
    this.fetchSeq = 0
    this.abortController = null
    this.unbindReposition = null

    this.syncFromNative()
    this.bindParent()
  }

  disconnect() {
    this.closeFromRelease()
    this.unbindParent()
    this.abortController?.abort()
    window.clearTimeout(this.searchTimer)
    window.clearTimeout(this.typeaheadTimer)
  }

  toggle(event) {
    event?.preventDefault()
    if (this.readonlyValue || this.#isDisabled()) return
    // Ignore clicks that originate on nested interactive controls (clear / tag remove).
    if (event?.target?.closest?.(".es-select__clear, .es-select__tag-remove")) return
    if (this.opened) this.close()
    else this.open()
  }

  #isDisabled() {
    return (
      this.triggerTarget.getAttribute("aria-disabled") === "true" ||
      this.triggerTarget.classList.contains("is-disabled")
    )
  }

  open() {
    if (this.opened) return

    this.panelTarget.hidden = false
    this.triggerTarget.setAttribute("aria-expanded", "true")
    this.opened = true
    this.highlightIndex = this.firstSelectableIndex()

    OverlayManager.push({
      id: this.overlayId,
      kind: "nonmodal",
      el: this.element,
      onEscape: (ev) => {
        ev.preventDefault()
        ev.stopPropagation()
        this.close()
      },
      release: () => this.closeFromRelease(),
    })

    this.unbindReposition = bindReposition(this.triggerTarget, this.panelTarget, {
      placement: "bottom-start",
      offset: 6,
      matchWidth: this.matchWidthValue,
      padding: 8,
    })
    if (!this.matchWidthValue) {
      this.panelTarget.style.minWidth = Math.max(this.triggerTarget.getBoundingClientRect().width, 240) + "px"
    }

    this.filterOptions("")
    if (this.hasSearchTarget) {
      this.searchTarget.value = ""
      if (this.urlValue && this.optionTargets.length === 0) {
        this.fetchOptions("")
      }
    }

    this.updateHighlight()
    if (this.hasSearchTarget) {
      this.searchTarget.focus()
    } else {
      this.panelTarget.focus()
    }
  }

  close() {
    if (!this.opened) return
    OverlayManager.pop(this.overlayId)
  }

  closeFromRelease() {
    if (!this.opened) return
    this.opened = false
    this.panelTarget.hidden = true
    this.panelTarget.style.width = ""
    this.panelTarget.style.minWidth = ""
    this.panelTarget.style.maxWidth = ""
    this.panelTarget.style.left = ""
    this.panelTarget.style.top = ""
    this.panelTarget.style.position = ""
    this.triggerTarget.setAttribute("aria-expanded", "false")
    this.triggerTarget.removeAttribute("aria-activedescendant")
    this.typeahead = ""
    this.unbindReposition?.()
    this.unbindReposition = null
    this.triggerTarget.focus()
  }

  clear(event) {
    event?.preventDefault()
    event?.stopPropagation()
    if (!this.clearableValue) return
    this.setValues([])
    announce("Selection cleared")
  }

  chooseOption(event) {
    const el = event.currentTarget
    if (el.dataset.disabled === "true") return
    const value = el.dataset.value
    const label = el.dataset.label

    if (this.multipleValue) {
      const current = this.currentValues()
      let next
      if (current.includes(value)) {
        next = current.filter((v) => v !== value)
      } else {
        if (this.hasMaxSelectedValue && current.length >= this.maxSelectedValue) {
          announce(`Maximum of ${this.maxSelectedValue} selections`)
          return
        }
        next = [...current, value]
      }
      this.setValues(next)
      announce(label)
      this.filterOptions(this.hasSearchTarget ? this.searchTarget.value : "")
      return
    }

    this.setValues([value])
    announce(label)
    this.close()
  }

  onTriggerKeydown(event) {
    if (this.readonlyValue) return

    switch (event.key) {
      case "ArrowDown":
      case "ArrowUp":
      case " ":
      case "Enter":
        event.preventDefault()
        if (!this.opened) this.open()
        else if (event.key === "ArrowDown" || event.key === "ArrowUp") this.moveHighlight(event.key === "ArrowDown" ? 1 : -1)
        break
      case "Escape":
        if (this.opened) {
          event.preventDefault()
          event.stopPropagation()
          this.close()
        }
        break
      default:
        if (!this.searchableValue && !this.multipleValue && event.key.length === 1 && !event.metaKey && !event.ctrlKey) {
          if (!this.opened) this.open()
          this.appendTypeahead(event.key)
        }
        break
    }
  }

  onPanelKeydown(event) {
    switch (event.key) {
      case "ArrowDown":
        event.preventDefault()
        this.moveHighlight(1)
        break
      case "ArrowUp":
        event.preventDefault()
        this.moveHighlight(-1)
        break
      case "Home":
        event.preventDefault()
        this.highlightIndex = this.firstSelectableIndex()
        this.updateHighlight()
        break
      case "End":
        event.preventDefault()
        this.highlightIndex = this.lastSelectableIndex()
        this.updateHighlight()
        break
      case "Enter":
      case " ":
        event.preventDefault()
        this.activateHighlighted()
        break
      case "Escape":
        event.preventDefault()
        event.stopPropagation()
        this.close()
        break
      case "Tab":
        this.close()
        break
      default:
        if (!this.searchableValue && event.key.length === 1 && !event.metaKey && !event.ctrlKey) {
          this.appendTypeahead(event.key)
        }
        break
    }
  }

  onSearchKeydown(event) {
    if (event.key === "ArrowDown") {
      event.preventDefault()
      this.highlightIndex = this.firstSelectableIndex()
      this.updateHighlight()
      this.panelTarget.focus()
    } else if (event.key === "Escape") {
      event.preventDefault()
      event.stopPropagation()
      this.close()
    }
  }

  onSearchInput(event) {
    const q = event.target.value
    window.clearTimeout(this.searchTimer)
    this.searchTimer = window.setTimeout(() => {
      if (this.urlValue) {
        this.fetchOptions(q)
      } else {
        this.filterOptions(q)
      }
    }, 250)
  }

  appendTypeahead(char) {
    this.typeahead += char.toLowerCase()
    window.clearTimeout(this.typeaheadTimer)
    this.typeaheadTimer = window.setTimeout(() => {
      this.typeahead = ""
    }, 500)

    const options = this.visibleOptions()
    const match = options.findIndex((el) =>
      (el.dataset.label || "").toLowerCase().startsWith(this.typeahead)
    )
    if (match >= 0) {
      this.highlightIndex = match
      this.updateHighlight()
    }
  }

  moveHighlight(delta) {
    const options = this.visibleOptions()
    if (options.length === 0) return
    let idx = this.highlightIndex
    for (let i = 0; i < options.length; i += 1) {
      idx = (idx + delta + options.length) % options.length
      if (options[idx].dataset.disabled !== "true") {
        this.highlightIndex = idx
        break
      }
    }
    this.updateHighlight()
  }

  activateHighlighted() {
    const options = this.visibleOptions()
    const el = options[this.highlightIndex]
    if (!el || el.dataset.disabled === "true") return
    el.click()
  }

  visibleOptions() {
    return this.optionTargets.filter((el) => !el.hidden && el.style.display !== "none")
  }

  firstSelectableIndex() {
    return this.visibleOptions().findIndex((el) => el.dataset.disabled !== "true")
  }

  lastSelectableIndex() {
    const opts = this.visibleOptions()
    for (let i = opts.length - 1; i >= 0; i -= 1) {
      if (opts[i].dataset.disabled !== "true") return i
    }
    return -1
  }

  updateHighlight() {
    const options = this.visibleOptions()
    options.forEach((el, idx) => {
      const on = idx === this.highlightIndex
      el.classList.toggle("is-highlighted", on)
      if (on) {
        this.triggerTarget.setAttribute("aria-activedescendant", el.id)
        el.scrollIntoView({ block: "nearest" })
      }
    })
    if (this.highlightIndex < 0 || !options[this.highlightIndex]) {
      this.triggerTarget.removeAttribute("aria-activedescendant")
    }
  }

  filterOptions(query) {
    const q = query.trim().toLowerCase()
    this.optionTargets.forEach((el) => {
      const label = (el.dataset.label || "").toLowerCase()
      const match = !q || label.includes(q)
      el.hidden = !match
    })
    this.highlightIndex = this.firstSelectableIndex()
    this.updateHighlight()
    this.renderStatus()
  }

  async fetchOptions(query) {
    if (!this.urlValue) return

    const seq = ++this.fetchSeq
    this.abortController?.abort()
    this.abortController = new AbortController()
    this.setStatusMessage("Loading options…")

    try {
      const url = new URL(this.urlValue, window.location.origin)
      if (query) url.searchParams.set("q", query)
      const res = await fetch(url.toString(), {
        signal: this.abortController.signal,
        headers: { Accept: "application/json" },
      })
      if (seq !== this.fetchSeq) return
      if (!res.ok) throw new Error(`HTTP ${res.status}`)
      const data = await res.json()
      if (seq !== this.fetchSeq) return
      this.replaceOptions(data.options || [])
      this.filterOptions(query)
    } catch (err) {
      if (err.name === "AbortError") return
      if (seq !== this.fetchSeq) return
      this.setStatusMessage("Could not load options.", { error: true })
    }
  }

  replaceOptions(options) {
    if (!this.hasListTarget) return
    this.syncNativeOptions(options)
    this.listTarget.innerHTML = options
      .map((opt, idx) => this.buildOptionHtml(opt, idx))
      .join("")

    const current = this.currentValues()
    const valid = new Set(this.optionTargets.map((el) => el.dataset.value))
    const next = current.filter((v) => valid.has(v))
    if (next.length !== current.length) this.setValues(next)
  }

  syncNativeOptions(options) {
    const selected = new Set(this.currentValues())
    this.nativeTarget.innerHTML = ""
    if (!this.multipleValue) {
      const blank = document.createElement("option")
      blank.value = ""
      blank.textContent = this.placeholderValue
      blank.selected = selected.size === 0
      this.nativeTarget.appendChild(blank)
    }
    options.forEach((opt) => {
      const el = document.createElement("option")
      const value = String(opt.value ?? "")
      el.value = value
      el.textContent = String(opt.label ?? value)
      if (opt.disabled) el.disabled = true
      el.selected = selected.has(value)
      this.nativeTarget.appendChild(el)
    })
  }

  buildOptionHtml(opt, idx) {
    const value = String(opt.value ?? "")
    const label = String(opt.label ?? value)
    const disabled = opt.disabled ? ' data-disabled="true" aria-disabled="true"' : ""
    const id = `${this.element.id || "select"}-opt-${idx}-${value.replace(/\W+/g, "-")}`
    const selected = this.currentValues().includes(value) ? ' aria-selected="true"' : ' aria-selected="false"'
    const checkHidden = this.currentValues().includes(value) ? "" : " hidden"
    return `<div class="es-select__option" id="${id}" role="option" tabindex="-1" data-select-target="option" data-value="${this.escapeAttr(
      value
    )}" data-label="${this.escapeAttr(label)}"${disabled}${selected} data-action="click->select#chooseOption"><span class="es-select__option-text"><span class="es-select__option-label">${this.escapeHtml(
      label
    )}</span></span><span class="es-select__option-check"${checkHidden} aria-hidden="true">✓</span></div>`
  }

  escapeAttr(text) {
    return text.replace(/&/g, "&amp;").replace(/"/g, "&quot;")
  }

  escapeHtml(text) {
    return text.replace(/&/g, "&amp;").replace(/</g, "&lt;")
  }

  renderStatus() {
    if (!this.hasStatusTarget) return
    const visible = this.visibleOptions()
    if (visible.length === 0) {
      if (this.urlValue) {
        this.setStatusMessage("No results.")
      } else {
        this.setStatusMessage("No matching options.")
      }
    } else {
      this.setStatusMessage("")
    }
  }

  setStatusMessage(message, { error = false } = {}) {
    if (!this.hasStatusTarget) return
    if (error && message) {
      const retry = document.createElement("button")
      retry.type = "button"
      retry.className = "es-btn es-btn--ghost es-btn--sm"
      retry.textContent = "Retry"
      retry.addEventListener("click", () => this.fetchOptions(this.hasSearchTarget ? this.searchTarget.value : ""))
      this.statusTarget.classList.remove("es-sr-only")
      this.statusTarget.innerHTML = ""
      this.statusTarget.append(message, " ", retry)
      return
    }
    this.statusTarget.classList.add("es-sr-only")
    this.statusTarget.textContent = message
  }

  currentValues() {
    return Array.from(this.nativeTarget.selectedOptions)
      .map((o) => o.value)
      .filter((v) => v !== "")
  }

  setValues(values) {
    const unique = this.multipleValue ? [...new Set(values.map(String))] : values.slice(0, 1).map(String)
    Array.from(this.nativeTarget.options).forEach((opt) => {
      opt.selected = unique.includes(opt.value) && opt.value !== ""
    })
    if (!this.multipleValue && unique.length === 0) {
      const blank = Array.from(this.nativeTarget.options).find((o) => o.value === "")
      if (blank) blank.selected = true
    }
    this.nativeTarget.dispatchEvent(new Event("change", { bubbles: true }))
    this.syncFromNative()
  }

  syncFromNative() {
    const values = this.currentValues()
    this.optionTargets.forEach((el) => {
      const selected = values.includes(el.dataset.value)
      el.setAttribute("aria-selected", selected ? "true" : "false")
      const check = el.querySelector(".es-select__option-check")
      if (check) check.hidden = !selected
    })

    if (this.multipleValue && this.hasTagsTarget) {
      this.renderTags(values)
      if (this.hasValueTarget) {
        const placeholder = values.length === 0
        this.valueTarget.textContent = this.placeholderValue
        this.valueTarget.classList.toggle("is-placeholder", placeholder)
        this.valueTarget.classList.toggle("es-sr-only", values.length > 0)
        this.valueTarget.hidden = false
      }
    } else if (this.hasValueTarget) {
      const label = this.labelForValue(values[0], { trigger: true })
      const empty = !values[0]
      this.valueTarget.textContent = empty ? this.placeholderValue : label
      this.valueTarget.classList.toggle("is-placeholder", empty)
      this.valueTarget.classList.remove("es-sr-only")
    }

    if (this.hasClearTarget) {
      this.clearTarget.hidden = values.length === 0 || !this.clearableValue
    }
  }

  renderTags(values) {
    this.tagsTarget.innerHTML = values
      .map((value) => {
        const label = this.labelForValue(value)
        return `<span class="es-select__tag">${this.escapeHtml(label)}<button type="button" class="es-select__tag-remove" data-value="${this.escapeAttr(
          value
        )}" aria-label="Remove ${this.escapeAttr(label)}">×</button></span>`
      })
      .join("")

    this.tagsTarget.querySelectorAll(".es-select__tag-remove").forEach((btn) => {
      btn.addEventListener("click", (ev) => {
        ev.preventDefault()
        ev.stopPropagation()
        const v = btn.dataset.value
        this.setValues(this.currentValues().filter((x) => x !== v))
        announce(`Removed ${this.labelForValue(v)}`)
      })
    })
  }

  labelForValue(value, { trigger = false } = {}) {
    const el = this.optionTargets.find((o) => o.dataset.value === value)
    if (el) {
      if (trigger && el.dataset.triggerLabel) return el.dataset.triggerLabel
      return el.dataset.label
    }
    const opt = Array.from(this.nativeTarget.options).find((o) => o.value === value)
    return opt?.textContent?.trim() || value
  }

  bindParent() {
    if (!this.hasParentValue || !this.parentValue) return
    this.parentEl = document.querySelector(this.parentValue)
    if (!this.parentEl) return
    this.onParentChange = () => this.handleParentChange()
    this.parentEl.addEventListener("change", this.onParentChange)
  }

  unbindParent() {
    if (this.parentEl && this.onParentChange) {
      this.parentEl.removeEventListener("change", this.onParentChange)
    }
  }

  handleParentChange() {
    const valid = new Set(this.optionTargets.map((el) => el.dataset.value))
    const current = this.currentValues().filter((v) => valid.has(v))
    if (current.length !== this.currentValues().length) {
      this.setValues(current)
    }
    if (this.urlValue) {
      this.fetchOptions(this.hasSearchTarget ? this.searchTarget.value : "")
    }
  }
}
