# frozen_string_literal: true

require "test_helper"

class Ui::CardsTest < ViewComponent::TestCase
  test "card slots render once and untrusted titles remain text" do
    render_inline(Ui::CardComponent.new(title: "<script>bad()</script>", icon: "school")) do |card|
      card.with_actions { "Header action" }
      card.with_footer { "Footer detail" }
      "Card body"
    end
    assert_selector ".es-card__actions", text: "Header action", count: 1
    assert_selector ".es-card__body", text: "Card body", count: 1
    assert_selector ".es-card__footer", text: "Footer detail", count: 1
    assert_selector "h2", text: "<script>bad()</script>"
    assert_no_selector "script"
  end

  test "statistics only become interactive when a destination is supplied" do
    render_inline(Ui::StatCardComponent.new(label: "Students", value: 0, icon: "graduation-cap"))
    assert_selector "article.es-metric-card", text: "0"
    assert_no_selector "a"
    render_inline(Ui::StatCardComponent.new(label: "Students", value: 12, href: "/workspace/students"))
    assert_selector 'a.es-metric-card[href="/workspace/students"]', text: "12"
  end

  test "checklist reports real completion and supports noninteractive items" do
    render_inline(Ui::ChecklistCardComponent.new(title: "Setup", items: [
      { label: "Profile", complete: true, href: "/profile" },
      { label: "Team", complete: false }
    ]))
    assert_selector '[role="progressbar"][aria-label="Setup"][aria-valuenow="1"][aria-valuemax="2"]'
    assert_selector ".es-progress__meta", text: "1 of 2 complete"
    assert_selector 'a.es-checklist__row.is-complete[href="/profile"]'
    assert_selector "div.es-checklist__row", text: "Not complete: Team"
    assert_no_selector '.es-checklist__row[href=""]'
  end

  test "an empty checklist has no misleading progress bar" do
    render_inline(Ui::ChecklistCardComponent.new(title: "Setup", items: []))
    assert_no_selector '[role="progressbar"]'
    assert_selector ".es-empty__title", text: "No steps are available."
    assert_no_selector ".es-badge", text: "Complete"
  end

  test "resource metadata stays inside a single linked card" do
    render_inline(Ui::ResourceCardComponent.new(title: "Finance", description: "Fees and collections", icon: "wallet", href: "/solutions/finance")) do |card|
      card.with_meta { "Interest saved" }
    end
    assert_selector 'a.es-resource-card[href="/solutions/finance"]', text: "Interest saved", count: 1
    assert_selector ".es-resource-card__meta", count: 1
    assert_no_selector "a a, a button"
  end

  test "appearance presets reject arbitrary unregistered values" do
    assert_raises(ArgumentError) { render_inline(Ui::ResourceCardComponent.new(title: "Resource", tone: :unregistered)) }
    assert_raises(ArgumentError) { render_inline(Ui::StatCardComponent.new(label: "Records", value: 1, pattern: :unregistered)) }
    assert_raises(ArgumentError) { Ui::ChecklistCardComponent.new(title: "Setup", items: [], appearance: :unregistered) }
  end

  test "profile details forward independent actions and footer without losing empty values" do
    render_inline(Ui::DetailsCardComponent.new(title: "Contact", appearance: :profile, tone: :blue, items: [
      { label: "Email", value: "Not set", empty: true }
    ])) do |card|
      card.with_actions { "Edit contact" }
      card.with_footer { "Contact your administrator" }
    end
    assert_selector ".es-card__actions", text: "Edit contact", count: 1
    assert_selector ".es-card__footer", text: "Contact your administrator", count: 1
    assert_selector "dd.is-empty", text: "Not set"
  end
end
