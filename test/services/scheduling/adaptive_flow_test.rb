# frozen_string_literal: true

require "test_helper"

class Scheduling::AdaptiveFlowTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @actor = create_user!(name: "Week Admin", email: "week-#{SecureRandom.hex(4)}@example.com")
    create_membership!(user: @actor, organisation: @graph[:org_a], scope_type: "school", school: @school, roles: %w[school_administrator])
    @flow = Scheduling::AdaptiveFlow.new(school: @school, actor: @actor)
  end

  test "structured scenario A produces seven periods and free time before lunch" do
    session = @flow.resume_or_start!
    @flow.answer!(session, question: "q.approach", value: "structured")
    session.reload
    @flow.answer!(session, question: "q.operating_days", value: [ 1, 2, 3, 4, 5 ])
    session.reload
    @flow.answer!(session, question: "q.group_weekdays", value: [ 1, 2, 3, 4 ])
    session.reload
    @flow.answer!(session, question: "q.routine_name", value: "Regular school day")
    session.reload
    @flow.answer!(session, question: "q.opens_closes", value: { "opens_at" => "06:30", "closes_at" => "16:00" })
    session.reload
    @flow.answer!(session, question: "q.arrival_dismissal", value: {
      "arrival_starts_at" => "07:00", "arrival_ends_at" => "07:30",
      "dismissal_starts_at" => "14:30", "dismissal_ends_at" => "15:00"
    })
    session.reload
    @flow.answer!(session, question: "q.morning_activities", value: {
      "items" => [
        { "classification" => "assembly", "label" => "Assembly", "starts_at" => "07:30", "ends_at" => "07:50", "duration_minutes" => 20 },
        { "classification" => "registration", "label" => "Registration", "starts_at" => "07:50", "ends_at" => "08:00", "duration_minutes" => 10 }
      ]
    })
    session.reload
    @flow.answer!(session, question: "q.teaching_bounds", value: { "starts_at" => "08:00", "ends_at" => "14:30", "period_count" => 7 })
    session.reload
    @flow.answer!(session, question: "q.ordinary_duration", value: { "minutes" => 40 })
    session.reload
    @flow.answer!(session, question: "q.transition", value: { "minutes" => 0 })
    session.reload
    @flow.answer!(session, question: "q.breaks_meals", value: {
      "items" => [
        { "classification" => "break", "label" => "Morning break", "placement" => "fixed", "starts_at" => "10:00", "ends_at" => "10:20", "duration_minutes" => 20 },
        { "classification" => "meal", "label" => "Lunch", "placement" => "fixed", "starts_at" => "12:00", "ends_at" => "12:40", "duration_minutes" => 40 }
      ]
    })
    session.reload

    preview = @flow.preview(session)
    teaching = preview[:composition].teaching_blocks
    assert_equal 7, teaching.size, teaching.map { |t| "#{t[:starts_at_local]}-#{t[:ends_at_local]}" }.inspect
    assert_equal 280, preview[:allocation]["teaching"]
    assert preview[:findings].none?(&:error?), preview[:findings].map(&:message).inspect
    free_before_lunch = preview[:free_time].free_intervals.find { |g| g[:ends_at_local] == "12:00" || (g[:starts_at_local] < "12:00" && g[:ends_at_local] <= "12:00") }
    gap_minutes = preview[:allocation]["free"].to_i + preview[:allocation]["unconfigured"].to_i
    assert free_before_lunch || gap_minutes >= 20
    window = preview[:allocation]["window_minutes"].to_i
    accounted = preview[:allocation].values_at("teaching", "activities", "breaks", "meals", "transitions", "free", "unconfigured").sum
    assert_equal window, accounted if window.positive?
  end

  test "fresh setup preview stays empty then shows progressive context" do
    session = @flow.resume_or_start!
    preview = @flow.preview(session)
    assert_equal "empty", preview[:preview_state]
    assert_empty preview[:composition].intervals
    assert_empty preview[:allocation]

    @flow.answer!(session, question: "q.approach", value: "structured")
    session.reload
    preview = @flow.preview(session)
    assert_equal "context", preview[:preview_state]
    assert_empty preview[:composition].intervals
    assert preview[:context][:items].any? { |item| item[:label] == "Approach" }
  end

  test "invalid opens closes is rejected before persistence and preview stays safe" do
    session = seed_through_name!
    error = assert_raises(Scheduling::AdaptiveFlow::AnswerInvalid) do
      @flow.answer!(session, question: "q.opens_closes", value: { "opens_at" => "06:30", "closes_at" => "06:00" })
    end
    assert_match(/end time must be later|close after it opens/i, error.message)
    session.reload
    assert_nil @flow.answer_value(session, "q.opens_closes")
    assert_equal "q.opens_closes", session.current_question

    preview = @flow.preview(session, overrides: {
      "q.opens_closes" => { "opens_at" => "06:30", "closes_at" => "06:00" }
    })
    assert_equal "invalid", preview[:preview_state]
    assert preview[:findings].any?(&:error?)
    assert_match(/end time must be later|close after it opens/i, preview[:findings].first.message)
  end

  test "equal opens closes produces zero duration finding" do
    session = seed_through_name!
    error = assert_raises(Scheduling::AdaptiveFlow::AnswerInvalid) do
      @flow.answer!(session, question: "q.opens_closes", value: { "opens_at" => "06:30", "closes_at" => "06:30" })
    end
    assert_match(/different start and end|cannot be the same/i, error.message)
  end

  test "valid opens closes preview shows duration before continue" do
    session = seed_through_name!
    preview = @flow.preview(session, overrides: {
      "q.opens_closes" => { "opens_at" => "06:30", "closes_at" => "16:00" }
    })
    assert_includes %w[live context], preview[:preview_state]
    opens_row = preview[:context][:items].find { |item| item[:label] == "School opens" }
    assert_equal "06:30", opens_row[:value]
    duration_row = preview[:context][:items].find { |item| item[:label] == "Open for" }
    assert_equal "9 hours 30 minutes", duration_row[:value]
    assert_equal 570, preview[:guidance].first.details[:minutes]
  end

  test "ensure_draft_integrity returns to invalid opens closes without wiping answers" do
    session = seed_through_name!
    session.write_answer!("q.opens_closes", { "opens_at" => "06:30", "closes_at" => "06:00" }, provenance: "confirmed")
    session.update!(current_question: "q.arrival_dismissal")
    result = @flow.ensure_draft_integrity!(session.reload)
    assert result[:repaired]
    assert_equal "q.opens_closes", session.reload.current_question
    assert_equal({ "opens_at" => "06:30", "closes_at" => "06:00" }, @flow.answer_value(session, "q.opens_closes"))
    assert_equal "Primary — Regular school day", @flow.answer_value(session, "q.routine_name")
  end

  test "help me decide recommends without silently selecting structured" do
    session = @flow.resume_or_start!
    @flow.answer!(session, question: "q.approach", value: "unsure")
    session.reload
    assert_equal "q.help_same_times", session.current_question
    assert_equal "pending", @flow.approach_for(session)

    @flow.answer!(session, question: "q.help_same_times", value: "yes")
    session.reload
    @flow.answer!(session, question: "q.help_same_duration", value: "yes")
    session.reload
    @flow.answer!(session, question: "q.help_different_groups", value: "no")
    session.reload

    recommendation = @flow.recommend_approach(session)
    assert_equal "structured", recommendation[:value]
    assert_equal "q.approach_recommend", session.current_question

    @flow.answer!(session, question: "q.approach_recommend", value: "flexible")
    session.reload
    assert_equal "flexible", @flow.approach_for(session)
  end

  test "allocation window reconciles with teaching span and does not invent free time" do
    session = @flow.resume_or_start!
    @flow.answer!(session, question: "q.approach", value: "structured")
    session.reload
    @flow.answer!(session, question: "q.operating_days", value: [ 1, 2, 3, 4, 5 ])
    session.reload
    @flow.answer!(session, question: "q.group_weekdays", value: [ 1, 2, 3, 4, 5 ])
    session.reload
    @flow.answer!(session, question: "q.routine_name", value: "Day")
    session.reload
    @flow.answer!(session, question: "q.opens_closes", value: { "opens_at" => "08:00", "closes_at" => "12:40" })
    session.reload
    @flow.answer!(session, question: "q.teaching_bounds", value: { "starts_at" => "08:00", "ends_at" => "12:40" })
    session.reload
    @flow.answer!(session, question: "q.ordinary_duration", value: { "minutes" => 40 })
    session.reload
    @flow.answer!(session, question: "q.transition", value: { "minutes" => 0 })
    session.reload

    preview = @flow.preview(session)
    assert_equal 280, preview[:allocation]["teaching"]
    assert_equal 280, preview[:allocation]["window_minutes"]
    assert_equal 0, preview[:allocation]["free"].to_i
    accounted = preview[:allocation].values_at("teaching", "activities", "breaks", "meals", "transitions", "free", "unconfigured").sum
    assert_equal 280, accounted
  end

  test "relative break moves when lesson duration changes; fixed break stays" do
    relative = Scheduling::DayComposer.new(
      approach: "structured",
      teaching_starts_at: "08:00",
      ordinary_lesson_minutes: 40,
      desired_period_count: 5,
      relative_activities: [ { after_period: 3, duration_minutes: 20, classification: "break", label: "Relative" } ],
      fixed_activities: [ { starts_at: "10:00", ends_at: "10:20", classification: "break", label: "Fixed" } ]
    ).call
    assert_equal "10:00", relative.intervals.find { |i| i[:label] == "Relative" }[:starts_at_local]
    assert_equal "10:00", relative.intervals.find { |i| i[:label] == "Fixed" }[:starts_at_local]

    shorter = Scheduling::DayComposer.new(
      approach: "structured",
      teaching_starts_at: "08:00",
      ordinary_lesson_minutes: 35,
      desired_period_count: 5,
      relative_activities: [ { after_period: 3, duration_minutes: 20, classification: "break", label: "Relative" } ],
      fixed_activities: [ { starts_at: "10:00", ends_at: "10:20", classification: "break", label: "Fixed" } ]
    ).call
    assert_equal "09:45", shorter.intervals.find { |i| i[:label] == "Relative" }[:starts_at_local]
    assert_equal "10:00", shorter.intervals.find { |i| i[:label] == "Fixed" }[:starts_at_local]
  end

  test "confirm creates operational routine and progresses outstanding friday" do
    session = seed_mon_thu_session!
    result = @flow.confirm_current_group!(session)
    assert_equal "continue", result[:status]
    assert_includes result[:outstanding], 5
    assert_equal "active", result[:routine].status
    assert result[:routine].intervals.any?
    session.reload
    assert_equal [ 5 ], Array(@flow.answer_value(session, "q.group_weekdays")).map(&:to_i)
  end

  test "flexible preview has windows without fabricated ordinary periods" do
    session = @flow.resume_or_start!
    @flow.answer!(session, question: "q.approach", value: "flexible")
    session.reload
    preview = @flow.preview(session, overrides: {
      "q.opens_closes" => { "opens_at" => "08:00", "closes_at" => "15:00" },
      "q.teaching_bounds" => { "starts_at" => "09:00", "ends_at" => "15:00" },
      "q.flexible_windows" => [ { "starts_at" => "09:00", "ends_at" => "12:00", "label" => "Morning" } ],
      "q.breaks_meals" => { "items" => [ { "classification" => "meal", "label" => "Lunch", "placement" => "fixed", "starts_at" => "12:00", "ends_at" => "13:00", "duration_minutes" => 60 } ] }
    })
    assert preview[:composition].intervals.any? { |i| i[:classification] == "flexible_teaching" }
    assert preview[:composition].intervals.none? { |i| i[:classification] == "ordinary_teaching" }
  end

  private

  def seed_through_name!
    session = @flow.resume_or_start!
    {
      "q.approach" => "structured",
      "q.scope" => { "all_levels" => true, "education_level_ids" => [] },
      "q.operating_days" => [ 1, 2, 3, 4, 5 ],
      "q.group_weekdays" => [ 1, 2, 3, 4 ],
      "q.routine_name" => "Primary — Regular school day"
    }.each do |question, value|
      session.reload
      next if @flow.skip?(session, question)
      @flow.answer!(session, question: question, value: value)
    end
    session.reload
    session.update!(current_question: "q.opens_closes")
    session.reload
  end

  def seed_mon_thu_session!
    session = @flow.resume_or_start!
    {
      "q.approach" => "structured",
      "q.operating_days" => [ 1, 2, 3, 4, 5 ],
      "q.group_weekdays" => [ 1, 2, 3, 4 ],
      "q.routine_name" => "Regular school day",
      "q.opens_closes" => { "opens_at" => "06:30", "closes_at" => "16:00" },
      "q.arrival_dismissal" => { "arrival_starts_at" => "07:00", "arrival_ends_at" => "07:30", "dismissal_starts_at" => "14:30", "dismissal_ends_at" => "15:00" },
      "q.morning_activities" => { "items" => [
        { "classification" => "assembly", "label" => "Assembly", "starts_at" => "07:30", "ends_at" => "07:50", "duration_minutes" => 20 },
        { "classification" => "registration", "label" => "Registration", "starts_at" => "07:50", "ends_at" => "08:00", "duration_minutes" => 10 }
      ] },
      "q.teaching_bounds" => { "starts_at" => "08:00", "ends_at" => "14:30", "period_count" => 7 },
      "q.ordinary_duration" => { "minutes" => 40 },
      "q.transition" => { "minutes" => 0 },
      "q.breaks_meals" => { "items" => [
        { "classification" => "break", "label" => "Morning break", "placement" => "fixed", "starts_at" => "10:00", "ends_at" => "10:20", "duration_minutes" => 20 },
        { "classification" => "meal", "label" => "Lunch", "placement" => "fixed", "starts_at" => "12:00", "ends_at" => "12:40", "duration_minutes" => 40 }
      ] },
      "q.double_periods" => { "mode" => "keep" },
      "q.free_time" => { "choice" => "keep" },
      "q.closing_activities" => { "items" => [] }
    }.each do |question, value|
      session.reload
      next if @flow.skip?(session, question)
      @flow.answer!(session, question: question, value: value)
    end
    session.update!(current_question: "q.review")
    session.reload
  end
end
