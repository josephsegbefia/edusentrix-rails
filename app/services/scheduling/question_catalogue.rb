# frozen_string_literal: true

module Scheduling
  # Adaptive School week question definitions (customer-facing plain English).
  module QuestionCatalogue
    Question = Data.define(
      :key, :title, :help, :kind, :options, :fields, :skip_when, :group
    )

    # Monday-first presentation; weekday numbers remain Sunday=0 … Saturday=6.
    DAY_OPTIONS = [
      { value: "1", label: "Monday" },
      { value: "2", label: "Tuesday" },
      { value: "3", label: "Wednesday" },
      { value: "4", label: "Thursday" },
      { value: "5", label: "Friday" },
      { value: "6", label: "Saturday" },
      { value: "0", label: "Sunday" }
    ].freeze

    DURATION_OPTIONS = [
      { value: 20, label: "20 minutes" },
      { value: 30, label: "30 minutes" },
      { value: 35, label: "35 minutes" },
      { value: 40, label: "40 minutes" },
      { value: 45, label: "45 minutes" },
      { value: 60, label: "60 minutes" },
      { value: "custom", label: "Another duration" }
    ].freeze

    module_function

    def all
      QUESTIONS
    end

    def fetch(key)
      INDEX.fetch(key.to_s)
    end

    def known?(key)
      INDEX.key?(key.to_s)
    end

    QUESTIONS = [
      Question.new(
        key: "q.approach",
        title: "How does your school organize lessons?",
        help: "You can use different arrangements for different groups later.",
        kind: :selection_cards,
        options: [
          { value: "structured", label: "We use regular teaching periods", description: "Lessons follow a numbered period timetable.", icon: "calendar", accent: :violet },
          { value: "flexible", label: "Our lesson times vary", description: "Teachers book time within available teaching hours.", icon: "clock", accent: :teal },
          { value: "mixed", label: "We use a combination of both", description: "Some groups use periods; others use flexible times.", icon: "layers", accent: :indigo },
          { value: "unsure", label: "I'm not sure — help me decide", description: "Answer a few short questions and we'll recommend an approach.", icon: "info", accent: :sky }
        ],
        fields: [],
        skip_when: nil,
        group: "start"
      ),
      Question.new(
        key: "q.help_same_times",
        title: "Do lessons normally begin and end at the same times each day?",
        help: "Think about a typical school day for one group of students.",
        kind: :selection_cards,
        options: [
          { value: "yes", label: "Yes — start and finish times are usually fixed", description: "Lessons sit in a predictable daily timetable.", icon: "clock", accent: :violet },
          { value: "no", label: "No — lesson times often change", description: "Teachers or groups use different start and finish times.", icon: "layers", accent: :teal }
        ],
        fields: [],
        skip_when: :not_unsure_approach,
        group: "guidance"
      ),
      Question.new(
        key: "q.help_same_duration",
        title: "Do most lessons have the same duration?",
        help: "A few longer or shorter lessons are fine — this is about the usual pattern.",
        kind: :selection_cards,
        options: [
          { value: "yes", label: "Yes — most lessons last about the same time", description: "For example, most periods are 40 minutes.", icon: "calendar", accent: :violet },
          { value: "no", label: "No — lesson lengths vary a lot", description: "Durations change by subject, teacher or day.", icon: "clock", accent: :teal }
        ],
        fields: [],
        skip_when: :not_unsure_approach,
        group: "guidance"
      ),
      Question.new(
        key: "q.help_different_groups",
        title: "Do different classes or groups follow different arrangements?",
        help: "For example, primary uses numbered periods while senior classes book flexible times.",
        kind: :selection_cards,
        options: [
          { value: "yes", label: "Yes — groups work differently", description: "You may need more than one school-day routine.", icon: "layers", accent: :indigo },
          { value: "no", label: "No — one arrangement covers everyone", description: "The same pattern can apply across the school.", icon: "school", accent: :violet }
        ],
        fields: [],
        skip_when: :not_unsure_approach,
        group: "guidance"
      ),
      Question.new(
        key: "q.approach_recommend",
        title: "Here's what we recommend",
        help: "You can accept this recommendation or choose a different approach.",
        kind: :approach_recommend,
        options: [
          { value: "structured", label: "We use regular teaching periods", description: "Lessons follow a numbered period timetable.", icon: "calendar", accent: :violet },
          { value: "flexible", label: "Our lesson times vary", description: "Teachers book time within available teaching hours.", icon: "clock", accent: :teal },
          { value: "mixed", label: "We use a combination of both", description: "Some groups use periods; others use flexible times.", icon: "layers", accent: :indigo }
        ],
        fields: [],
        skip_when: :not_unsure_approach,
        group: "guidance"
      ),
      Question.new(
        key: "q.scope",
        title: "Who follows this routine?",
        help: "Choose the campus, levels or classes this school day applies to.",
        kind: :scope,
        options: [],
        fields: %w[campus_id education_level_ids class_section_ids shift_key],
        skip_when: :single_scope,
        group: "start"
      ),
      Question.new(
        key: "q.operating_days",
        title: "Which days does your school normally operate?",
        help: "You can set different routines for different days afterwards.",
        kind: :weekday_multi,
        options: DAY_OPTIONS,
        fields: [],
        skip_when: nil,
        group: "week"
      ),
      Question.new(
        key: "q.group_weekdays",
        title: "Do these days share the same school day?",
        help: "Group days that follow the same routine, for example Monday–Thursday.",
        kind: :day_grouping,
        options: [],
        fields: [],
        skip_when: :single_operating_day,
        group: "week"
      ),
      Question.new(
        key: "q.routine_name",
        title: "What would you like to call this school day?",
        help: "Choose a name your team will recognise.",
        kind: :text_with_suggestions,
        options: [],
        fields: %w[name],
        skip_when: nil,
        group: "week"
      ),
      Question.new(
        key: "q.reuse_or_new",
        title: "How should we set up this school day?",
        help: "Reuse a previous routine when only a few things change.",
        kind: :selection_cards,
        options: [
          { value: "exact", label: "Use exactly the same routine", description: "Copy the previous school day as-is.", icon: "copy", accent: :violet },
          { value: "with_changes", label: "Use the previous routine with a few changes", description: "We'll ask only what differs.", icon: "pencil", accent: :teal },
          { value: "new", label: "Create a different routine", description: "Start fresh for these days.", icon: "plus", accent: :indigo }
        ],
        fields: [],
        skip_when: :no_prior_routine,
        group: "week"
      ),
      Question.new(
        key: "q.opens_closes",
        title: "When is your school open?",
        help: "Opening and closing times for the school day.",
        kind: :time_pair,
        options: [],
        fields: %w[opens_at closes_at],
        skip_when: nil,
        group: "hours"
      ),
      Question.new(
        key: "q.arrival_dismissal",
        title: "When do students arrive and leave?",
        help: "Skip details you do not need yet.",
        kind: :arrival_dismissal,
        options: [],
        fields: %w[arrival_starts_at arrival_ends_at dismissal_starts_at dismissal_ends_at same_as_open],
        skip_when: nil,
        group: "hours"
      ),
      Question.new(
        key: "q.morning_activities",
        title: "Are there any activities before lessons begin?",
        help: "Assembly, registration, worship, breakfast and more.",
        kind: :activity_list,
        options: [
          { value: "assembly", label: "Assembly" },
          { value: "registration", label: "Registration" },
          { value: "worship", label: "Worship or prayer" },
          { value: "breakfast", label: "Breakfast" },
          { value: "reading", label: "Reading" },
          { value: "exercise", label: "Exercise" },
          { value: "other", label: "Other activity" },
          { value: "none", label: "No morning activities" }
        ],
        fields: [],
        skip_when: :flexible_only_skip_optional,
        group: "morning"
      ),
      Question.new(
        key: "q.teaching_bounds",
        title: "When do lessons begin and finish?",
        help: "Use the end of morning activities as a starting suggestion when helpful.",
        kind: :teaching_bounds,
        options: [],
        fields: %w[starts_at ends_at period_count],
        skip_when: nil,
        group: "lessons"
      ),
      Question.new(
        key: "q.ordinary_duration",
        title: "How long does a normal lesson last?",
        help: "You can still adjust individual periods later.",
        kind: :duration_cards,
        options: DURATION_OPTIONS,
        fields: %w[minutes],
        skip_when: :flexible_approach,
        group: "lessons"
      ),
      Question.new(
        key: "q.transition",
        title: "Do you need extra time between lessons?",
        help: "Changeover time is reserved — it is not free time.",
        kind: :transition,
        options: [
          { value: 0, label: "No extra time" },
          { value: 5, label: "5 minutes" },
          { value: 10, label: "10 minutes" },
          { value: "custom", label: "Another duration" }
        ],
        fields: [],
        skip_when: :flexible_approach,
        group: "lessons"
      ),
      Question.new(
        key: "q.breaks_meals",
        title: "When do students take breaks and meals?",
        help: "Add as many as you need. Set a clock time or place them after a period.",
        kind: :breaks_meals,
        options: [],
        fields: [],
        skip_when: nil,
        group: "breaks"
      ),
      Question.new(
        key: "q.flexible_windows",
        title: "When is teaching available?",
        help: "Show the hours teachers may use for lessons. Protected activities stay blocked.",
        kind: :flexible_windows,
        options: [],
        fields: [],
        skip_when: :structured_only,
        group: "flexible"
      ),
      Question.new(
        key: "q.double_periods",
        title: "Double lessons are arranged in Timetable",
        help: "Daily Schedules keeps ordinary periods separate. Single, double and triple subject lessons are arranged later in Timetable for each class.",
        kind: :double_periods,
        options: [
          { value: "keep", label: "Keep ordinary periods separate in Daily Schedules" },
          { value: "later", label: "Arrange double lessons in Timetable" }
        ],
        fields: [],
        skip_when: :flexible_approach,
        group: "lessons"
      ),
      Question.new(
        key: "q.free_time",
        title: "How would you like to use remaining free time?",
        help: "Only feasible options are offered. Keeping free time is fine.",
        kind: :free_time,
        options: [],
        fields: [],
        skip_when: :no_meaningful_free_time,
        group: "closing"
      ),
      Question.new(
        key: "q.closing_activities",
        title: "Are there activities after lessons?",
        help: "Clubs, assembly, devotion or other closing activities.",
        kind: :activity_list,
        options: [
          { value: "assembly", label: "Closing assembly" },
          { value: "devotion", label: "Devotion" },
          { value: "club", label: "Clubs or activities" },
          { value: "other", label: "Other activity" },
          { value: "none", label: "No closing activities" }
        ],
        fields: [],
        skip_when: nil,
        group: "closing"
      ),
      Question.new(
        key: "q.review",
        title: "Review your school week",
        help: "Check each section, then confirm when everything looks right.",
        kind: :review,
        options: [],
        fields: [],
        skip_when: nil,
        group: "finish"
      ),
      Question.new(
        key: "q.confirm",
        title: "Confirm this school week",
        help: "Confirmation saves the routines your school will use.",
        kind: :confirm,
        options: [],
        fields: [],
        skip_when: nil,
        group: "finish"
      )
    ].freeze

    INDEX = QUESTIONS.index_by(&:key).freeze
  end
end
