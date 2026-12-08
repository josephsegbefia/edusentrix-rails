import { Controller } from "@hotwired/stimulus"

const APPLICANTS = [
  { name: "Abena Darko", stage: "applied", meta: "Primary 1 · Docs pending" },
  { name: "Kojo Asante", stage: "review", meta: "JHS 1 · Interview Friday" },
  { name: "Maame Serwaa", stage: "offered", meta: "Primary 4 · Offer sent" },
  { name: "Yaw Oppong", stage: "enrolled", meta: "Nursery · Welcome pack" },
  { name: "Akosua Fremah", stage: "review", meta: "JHS 2 · References in" },
  { name: "Fiifi Mensah", stage: "applied", meta: "Primary 2 · New enquiry" }
]

const STAGES = ["applied", "review", "offered", "enrolled"]

export default class extends Controller {
  static targets = ["status", "pipeline", "list"]

  connect() {
    this.render()
  }

  filter() {
    this.render()
  }

  render() {
    const filter = this.statusTarget.value
    const rows = APPLICANTS.filter((row) => filter === "all" || row.stage === filter)
    this.pipelineTarget.innerHTML = STAGES.map((stage) => {
      const count = APPLICANTS.filter((row) => row.stage === stage).length
      return `<div class="es-mkt-demo__pipe"><strong>${count}</strong><span>${stage}</span></div>`
    }).join("")
    this.listTarget.innerHTML = rows
      .map((row) => `<li><strong>${row.name}</strong><span>${row.stage} · ${row.meta}</span></li>`)
      .join("")
  }
}
