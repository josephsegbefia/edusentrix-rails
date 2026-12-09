import { Controller } from "@hotwired/stimulus"
import { announce } from "es/announce"
import { uid } from "es/id"

export default class extends Controller {
  static targets = ["input", "dropzone", "list"]

  static values = {
    multiple: { type: Boolean, default: true },
    maxSizeMb: { type: Number, default: 10 },
    maxFiles: { type: Number, default: 5 },
  }

  connect() {
    this.entries = []
    this.timers = new Map()
  }

  disconnect() {
    this.entries.forEach((entry) => {
      if (entry.previewUrl) URL.revokeObjectURL(entry.previewUrl)
    })
    this.timers.forEach((timer) => clearInterval(timer))
    this.timers.clear()
    this.entries = []
  }

  browse(event) {
    if (event) event.preventDefault()
    if (this.dropzoneTarget.getAttribute("aria-disabled") === "true") return
    this.inputTarget.click()
  }

  onKeydown(event) {
    if (event.key !== "Enter" && event.key !== " ") return
    event.preventDefault()
    this.browse()
  }

  onDragOver(event) {
    event.preventDefault()
    this.dropzoneTarget.classList.add("is-dragover")
  }

  onDragLeave() {
    this.dropzoneTarget.classList.remove("is-dragover")
  }

  onDrop(event) {
    event.preventDefault()
    this.dropzoneTarget.classList.remove("is-dragover")
    this.#addFiles(event.dataTransfer.files)
  }

  onChange(event) {
    this.#addFiles(event.target.files)
    event.target.value = ""
  }

  remove(event) {
    event.preventDefault()
    const id = event.params.id
    const entry = this.entries.find((item) => item.id === id)
    if (!entry) return

    if (entry.previewUrl) URL.revokeObjectURL(entry.previewUrl)
    const timer = this.timers.get(id)
    if (timer) clearInterval(timer)
    this.timers.delete(id)

    this.entries = this.entries.filter((item) => item.id !== id)
    const row = this.listTarget.querySelector(`[data-file-id="${id}"]`)
    row?.remove()
    announce(`${entry.name} removed`)
  }

  #addFiles(fileList) {
    const files = Array.from(fileList || [])
    if (files.length === 0) return

    const limit = this.multipleValue ? this.maxFilesValue : 1
    const remaining = Math.max(0, limit - this.entries.length)

    files.slice(0, remaining).forEach((file) => {
      if (file.size > this.maxSizeMbValue * 1024 * 1024) {
        announce(`${file.name} exceeds ${this.maxSizeMbValue} MB limit`, { assertive: true })
        return
      }
      this.#enqueue(file)
    })
  }

  #enqueue(file) {
    const id = uid("upload")
    const previewUrl = file.type.startsWith("image/") ? URL.createObjectURL(file) : null
    const entry = { id, name: file.name, size: file.size, progress: 0, previewUrl }
    this.entries.push(entry)
    this.listTarget.appendChild(this.#renderItem(entry))
    announce(`Uploading ${file.name}`)

    const timer = setInterval(() => {
      entry.progress = Math.min(100, entry.progress + 12 + Math.random() * 18)
      const bar = this.listTarget.querySelector(`[data-file-id="${id}"] [data-progress]`)
      if (bar) bar.style.width = `${entry.progress}%`

      if (entry.progress >= 100) {
        clearInterval(timer)
        this.timers.delete(id)
        const row = this.listTarget.querySelector(`[data-file-id="${id}"]`)
        row?.classList.add("is-complete")
        announce(`${file.name} uploaded`)
      }
    }, 180)

    this.timers.set(id, timer)
  }

  #renderItem(entry) {
    const li = document.createElement("li")
    li.className = "es-uploader__item"
    li.dataset.fileId = entry.id

    const name = document.createElement("span")
    name.className = "es-uploader__name"
    name.textContent = entry.name

    const progress = document.createElement("div")
    progress.className = "es-uploader__progress"
    progress.setAttribute("aria-hidden", "true")
    const bar = document.createElement("span")
    bar.dataset.progress = ""
    bar.style.width = "0%"
    progress.appendChild(bar)

    const remove = document.createElement("button")
    remove.type = "button"
    remove.className = "es-btn es-btn--ghost es-btn--sm"
    remove.textContent = "Remove"
    remove.dataset.action = "uploader#remove"
    remove.dataset.uploaderIdParam = entry.id

    li.append(name, progress, remove)
    return li
  }
}