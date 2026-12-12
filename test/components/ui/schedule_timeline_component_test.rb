# frozen_string_literal: true

require "test_helper"

class Ui::ScheduleTimelineComponentTest < ViewComponent::TestCase
  test "renders single-line time ranges with icons and accents" do
    render_inline(
      Ui::ScheduleTimelineComponent.new(
        duration_only: true,
        intervals: [
          {
            classification: "ordinary_teaching",
            label: "Period 1",
            starts_at_local: "08:10",
            ends_at_local: "08:50",
            duration_minutes: 40,
            period_unit: 1
          },
          {
            classification: "break",
            label: "Morning break",
            starts_at_local: "08:50",
            ends_at_local: "09:10",
            duration_minutes: 20
          }
        ]
      )
    )

    assert_selector ".es-schedule-timeline__range", text: "08:10–08:50"
    assert_selector ".es-schedule-timeline__icon", count: 2
    assert_selector ".es-schedule-timeline__accent", count: 2
    assert_selector ".es-schedule-timeline__duration", text: "40 min"
    assert_selector ".es-schedule-timeline__duration", text: "20 min"
    assert_no_selector ".es-schedule-timeline__marker"
    assert_no_selector "input[type='checkbox']"
  end

  test "editable activity rows expose action menu when activity matched" do
    render_inline(
      Ui::ScheduleTimelineComponent.new(
        editable: true,
        duration_only: true,
        activities: [
          {
            "id" => "act-1",
            "classification" => "break",
            "label" => "Morning break",
            "placement_rule" => "relative_after_period",
            "after_period" => 2,
            "duration_minutes" => 20
          }
        ],
        intervals: [
          {
            classification: "break",
            label: "Morning break",
            starts_at_local: "09:30",
            ends_at_local: "09:50",
            duration_minutes: 20
          }
        ]
      )
    )

    assert_selector ".es-schedule-timeline__menu"
    assert_text "Edit"
    assert_text "Remove"
  end

  test "teaching rows have no multi-period selection controls" do
    render_inline(
      Ui::ScheduleTimelineComponent.new(
        editable: true,
        duration_only: true,
        intervals: [
          {
            classification: "ordinary_teaching",
            label: "Period 1",
            starts_at_local: "08:10",
            ends_at_local: "08:50",
            duration_minutes: 40,
            period_unit: 1
          }
        ]
      )
    )

    assert_no_selector "input[data-daily-schedule-editor-target='periodSelect']"
    assert_no_selector ".es-schedule-timeline__select"
    assert_text "Period 1"
    assert_selector ".es-schedule-timeline__trail .es-schedule-timeline__duration", text: "40 min"
  end

  test "unallocated intervals render neutral free tone" do
    render_inline(
      Ui::ScheduleTimelineComponent.new(
        editable: true,
        duration_only: true,
        intervals: [
          {
            classification: "unallocated",
            label: "Unallocated time",
            starts_at_local: "14:10",
            ends_at_local: "14:30",
            duration_minutes: 20
          }
        ]
      )
    )

    assert_selector ".es-schedule-timeline__item--free", text: "Unallocated time"
    assert_selector ".es-schedule-timeline__range", text: "14:10–14:30"
    assert_selector ".es-schedule-timeline__duration", text: "20 min"
    assert_text "Add activity here"
  end
end
