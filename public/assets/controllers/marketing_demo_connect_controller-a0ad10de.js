import { Controller } from "@hotwired/stimulus"

const DATA = {
  announcements: [
    {
      id: "a1",
      title: "Sports day this Saturday",
      meta: "Whole school · Today",
      body: "Families are invited to the school field from 9:00. Learners should wear sports kits and bring water."
    },
    {
      id: "a2",
      title: "Fee reminder · Term balance",
      meta: "Finance office · Yesterday",
      body: "A gentle reminder that term balances can be reviewed with the bursar’s office this week."
    }
  ],
  conversations: [
    {
      id: "c1",
      title: "Parent · Ama Boateng",
      meta: "JHS 2A · Open",
      body: "Teacher: Ama did well in today’s science practical. Parent: Thank you — we will review the worksheet tonight."
    },
    {
      id: "c2",
      title: "Parent · Kwame Mensah",
      meta: "Primary 5 · Assigned to office",
      body: "Parent asked about pickup changes on Friday. Office confirmed the updated guardian details."
    }
  ]
}

export default class extends Controller {
  static targets = ["tab", "list", "detail"]

  connect() {
    this.category = "announcements"
    this.selectedId = DATA.announcements[0].id
    this.render()
  }

  select(event) {
    this.category = event.currentTarget.dataset.category
    this.selectedId = DATA[this.category][0].id
    this.render()
  }

  choose(event) {
    this.selectedId = event.currentTarget.dataset.id
    this.render()
  }

  render() {
    this.tabTargets.forEach((tab) => {
      tab.classList.toggle("is-active", tab.dataset.category === this.category)
    })
    const rows = DATA[this.category] || []
    this.listTarget.innerHTML = rows
      .map((row) => {
        const active = row.id === this.selectedId ? " is-active" : ""
        return `<li><button type="button" class="es-mkt-demo__list-btn${active}" data-id="${row.id}" data-action="marketing-demo-connect#choose"><strong>${row.title}</strong><span>${row.meta}</span></button></li>`
      })
      .join("")
    const selected = rows.find((row) => row.id === this.selectedId) || rows[0]
    this.detailTarget.innerHTML = selected
      ? `<h3>${selected.title}</h3><p class="es-mkt-demo__hint">${selected.meta}</p><p>${selected.body}</p>`
      : ""
  }
}
