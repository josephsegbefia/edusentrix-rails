import { Controller } from "@hotwired/stimulus"

const PANELS = {
  quest: `
    <h3>Daily Quest</h3>
    <p class="es-mkt-demo__hint">Fictional learner · Day 12 streak</p>
    <ul class="es-mkt-demo__list">
      <li><strong>Warm-up puzzle</strong><span>Complete · +10 curiosity points</span></li>
      <li><strong>Science spark</strong><span>Why do shadows change size?</span></li>
      <li><strong>Reflection</strong><span>Write one new question you discovered</span></li>
    </ul>
  `,
  subjects: `
    <h3>Subject exploration</h3>
    <div class="es-mkt-sol-challenge-grid">
      <article class="es-mkt-sol-challenge"><h3>Mathematics</h3><p>Patterns, puzzles and confident problem solving.</p></article>
      <article class="es-mkt-sol-challenge"><h3>Science</h3><p>Curious experiments and everyday explanations.</p></article>
      <article class="es-mkt-sol-challenge"><h3>Reading</h3><p>Stories that stretch imagination and vocabulary.</p></article>
    </div>
  `,
  progress: `
    <h3>Progress update</h3>
    <div class="es-mkt-demo__metrics">
      <article><p>Quests</p><strong>12</strong></article>
      <article><p>Streak</p><strong>5 days</strong></article>
      <article><p>Badge</p><strong>Curious Fox</strong></article>
    </div>
    <p class="es-mkt-demo__hint">Achievement example is fictional and does not imply academic guarantees.</p>
  `,
  leo: `
    <h3>Leo Tutor · demo dialogue</h3>
    <div class="es-mkt-leo">
      <p><strong>Learner:</strong> Why do we see lightning before we hear thunder?</p>
      <p><strong>Leo:</strong> Light travels faster than sound. The flash reaches us first, then the rumble follows — like a friend waving from far away before their voice arrives.</p>
      <p class="es-mkt-demo__hint">Prerecorded fictional educational content. Not a live tutoring session. No AI API is called.</p>
    </div>
  `
}

export default class extends Controller {
  static targets = ["tab", "panel"]

  connect() {
    this.panel = "quest"
    this.render()
  }

  select(event) {
    this.panel = event.currentTarget.dataset.panel
    this.render()
  }

  render() {
    this.tabTargets.forEach((tab) => tab.classList.toggle("is-active", tab.dataset.panel === this.panel))
    this.panelTarget.innerHTML = PANELS[this.panel] || PANELS.quest
  }
}
