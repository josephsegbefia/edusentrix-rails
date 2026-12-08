import { Controller } from "@hotwired/stimulus"

const DATA = {
  week: {
    collected: 84200,
    outstanding: 12450,
    reconciled: 97,
    chart: [
      { label: "Mon", value: 62 },
      { label: "Tue", value: 74 },
      { label: "Wed", value: 58 },
      { label: "Thu", value: 81 },
      { label: "Fri", value: 88 }
    ],
    payments: [
      { name: "Ama Boateng · JHS 2A", amount: 450, meta: "Mobile money · Today" },
      { name: "Kwame Mensah · Primary 5", amount: 320, meta: "Cash · Today" },
      { name: "Efua Owusu · JHS 1B", amount: 450, meta: "Bank transfer · Yesterday" }
    ]
  },
  month: {
    collected: 318600,
    outstanding: 41200,
    reconciled: 95,
    chart: [
      { label: "W1", value: 70 },
      { label: "W2", value: 78 },
      { label: "W3", value: 66 },
      { label: "W4", value: 84 }
    ],
    payments: [
      { name: "Term invoices · Ridge campus", amount: 18400, meta: "Batch · This week" },
      { name: "Installment plan · 12 families", amount: 9600, meta: "Scheduled · This month" },
      { name: "Application fees · Admissions", amount: 2400, meta: "Linked preview · Demo" }
    ]
  },
  term: {
    collected: 912400,
    outstanding: 68500,
    reconciled: 94,
    chart: [
      { label: "Sep", value: 72 },
      { label: "Oct", value: 80 },
      { label: "Nov", value: 76 },
      { label: "Dec", value: 88 }
    ],
    payments: [
      { name: "Opening balances imported", amount: 120000, meta: "Demo import · Term start" },
      { name: "Fee collections · All campuses", amount: 640000, meta: "Summary · Term to date" },
      { name: "Outstanding follow-up queue", amount: 68500, meta: "Watchlist · Demo" }
    ]
  }
}

function money(value) {
  return `GHS ${Number(value).toLocaleString("en-GH")}`
}

export default class extends Controller {
  static targets = ["period", "collected", "outstanding", "reconciled", "chart", "payments"]

  connect() {
    this.render()
  }

  changePeriod() {
    this.render()
  }

  render() {
    const key = this.periodTarget.value
    const data = DATA[key] || DATA.week
    this.collectedTarget.textContent = money(data.collected)
    this.outstandingTarget.textContent = money(data.outstanding)
    this.reconciledTarget.textContent = `${data.reconciled}%`
    this.chartTarget.innerHTML = data.chart
      .map((bar) => `<div class="es-mkt-dash__bar"><span style="--bar:${bar.value}"></span><em>${bar.label}</em></div>`)
      .join("")
    this.paymentsTarget.innerHTML = data.payments
      .map((row) => {
        const label = row.name || row.title
        return `<li><strong>${label}</strong><span>${money(row.amount)} · ${row.meta}</span></li>`
      })
      .join("")
  }
}
