import { Controller } from "@hotwired/stimulus"

const ROSTER = [
  { id: "1", name: "Ama Boateng", status: "present" },
  { id: "2", name: "Kwame Mensah", status: "present" },
  { id: "3", name: "Efua Owusu", status: "late" },
  { id: "4", name: "Kofi Adjei", status: "absent" },
  { id: "5", name: "Abena Boateng", status: "present" },
  { id: "6", name: "Yaw Boateng", status: "present" }
]

export default class extends Controller {
  static targets = ["roster", "present", "absent", "late", "chart"]

  connect() {
    this.rows = ROSTER.map((row) => ({ ...row }))
    this.render()
  }

  cycle(event) {
    const id = event.currentTarget.dataset.id
    const order = ["present", "late", "absent"]
    const row = this.rows.find((item) => item.id === id)
    if (!row) return
    row.status = order[(order.indexOf(row.status) + 1) % order.length]
    this.render()
  }

  render() {
    const counts = { present: 0, absent: 0, late: 0 }
    this.rows.forEach((row) => {
      counts[row.status] += 1
    })
    this.presentTarget.textContent = String(counts.present)
    this.absentTarget.textContent = String(counts.absent)
    this.lateTarget.textContent = String(counts.late)
    this.rosterTarget.innerHTML = this.rows
      .map(
        (row) =>
          `<li><span>${row.name}</span><button type="button" class="es-mkt-att-status is-${row.status}" data-id="${row.id}" data-action="marketing-demo-attendance#cycle">${row.status}</button></li>`
      )
      .join("")
    const trend = [
      { label: "Mon", value: 92 },
      { label: "Tue", value: 88 },
      { label: "Wed", value: 95 },
      { label: "Thu", value: 90 },
      { label: "Fri", value: Math.round((counts.present / this.rows.length) * 100) }
    ]
    this.chartTarget.innerHTML = trend
      .map((bar) => `<div class="es-mkt-dash__bar"><span style="--bar:${bar.value}"></span><em>${bar.label}</em></div>`)
      .join("")
  }
}
