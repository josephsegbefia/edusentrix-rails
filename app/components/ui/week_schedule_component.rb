# frozen_string_literal: true

module Ui
  # Clock-aligned weekly overview of named routines.
  class WeekScheduleComponent < ApplicationComponent
    def initialize(routines:, include_drafts: false, **html)
      @routines = Array(routines)
      @include_drafts = include_drafts
      @html = html
    end

    def call
      content_tag(:div, class: token_list("es-week-schedule", @html.delete(:class)), **@html) do
        safe_join([
          content_tag(:div, class: "es-week-schedule__grid", role: "table", "aria-label": "Weekly school routines") do
            safe_join([
              content_tag(:div, class: "es-week-schedule__head", role: "row") do
                safe_join([1, 2, 3, 4, 5, 6, 0].map { |d| content_tag(:div, Date::DAYNAMES[d][0, 3], role: "columnheader", class: "es-week-schedule__day-label") })
              end,
              content_tag(:div, class: "es-week-schedule__body", role: "row") do
                safe_join([1, 2, 3, 4, 5, 6, 0].map { |d| day_cell(d) })
              end
            ])
          end,
          content_tag(:ul, class: "es-week-schedule__sr-list") do
            safe_join(assignments_by_day.flat_map do |day, rows|
              rows.map { |r| content_tag(:li, "#{Date::DAYNAMES[day]}: #{r[:name]} (#{r[:approach]}) #{r[:hours]}") }
            end)
          end
        ])
      end
    end

    private

    def assignments_by_day
      @by_day ||= begin
        map = Hash.new { |h, k| h[k] = [] }
        @routines.each do |routine|
          next unless routine.status == "active" || (@include_drafts && routine.status.in?(%w[draft ready]))
          routine.assignments.select { |a| a.status == "active" }.each do |assignment|
            Array(assignment.weekdays).map(&:to_i).each do |day|
              map[day] << {
                name: routine.name,
                approach: routine.approach,
                hours: [ routine.opens_at_local, routine.closes_at_local ].compact.join("–"),
                status: routine.status,
                routine: routine
              }
            end
          end
        end
        map.each_value { |rows| rows.uniq! { |row| row[:routine].id } }
      end
    end

    def day_cell(day)
      rows = assignments_by_day[day]
      content_tag(:div, class: token_list("es-week-schedule__cell", { "is-off" => rows.empty? }), role: "cell") do
        if rows.empty?
          content_tag(:p, "Non-operating day", class: "es-week-schedule__empty")
        else
          safe_join(rows.map do |row|
            content_tag(:article, class: "es-week-schedule__chip es-week-schedule__chip--#{row[:approach]}") do
              safe_join([
                content_tag(:strong, row[:name], title: row[:name]),
                content_tag(:div, class: "es-week-schedule__hours") do
                  safe_join([
                    content_tag(:span, "Starts"),
                    content_tag(:time, teaching_or_open(row[:routine], :start)),
                    content_tag(:span, "Ends"),
                    content_tag(:time, teaching_or_open(row[:routine], :end))
                  ])
                end,
                content_tag(:span, row[:status].humanize, class: "es-week-schedule__status")
              ])
            end
          end)
        end
      end
    end

    def teaching_or_open(routine, edge)
      if edge == :start
        routine.teaching_starts_at_local.presence || routine.opens_at_local.presence || "—"
      else
        routine.teaching_ends_at_local.presence || routine.closes_at_local.presence || "—"
      end
    end
  end
end
