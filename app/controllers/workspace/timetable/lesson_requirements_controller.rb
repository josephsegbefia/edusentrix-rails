# frozen_string_literal: true

module Workspace
  module Timetable
    class LessonRequirementsController < BaseController
      before_action :set_calendar!
      before_action :set_requirement!, only: %i[edit update destroy]

      def index
        return unless require_read!

        set_page!(title: "Lesson requirements", breadcrumbs: crumbs("Lesson requirements"))
        @requirements = @calendar.lesson_requirements.includes(:class_section, :subject, :preferred_staff_member).order(:created_at)
        @can_configure = workspace_gate.allow?("timetable.configure")
      end

      def new
        return unless require_configure!

        set_page!(title: "Add lesson requirement", breadcrumbs: crumbs("Add requirement"))
        @requirement = @calendar.lesson_requirements.new(lessons_per_week: 1)
        load_form_options
      end

      def create
        return unless require_configure!

        @requirement = @calendar.lesson_requirements.new(requirement_params)
        if @requirement.save
          redirect_to workspace_timetable_calendar_lesson_requirements_path(@calendar), notice: "Lesson requirement saved."
        else
          load_form_options
          set_page!(title: "Add lesson requirement", breadcrumbs: crumbs("Add requirement"))
          render :new, status: :unprocessable_entity
        end
      end

      def edit
        return unless require_configure!

        set_page!(title: "Edit lesson requirement", breadcrumbs: crumbs("Edit requirement"))
        load_form_options
      end

      def update
        return unless require_configure!

        if @requirement.update(requirement_params)
          redirect_to workspace_timetable_calendar_lesson_requirements_path(@calendar), notice: "Lesson requirement updated."
        else
          load_form_options
          set_page!(title: "Edit lesson requirement", breadcrumbs: crumbs("Edit requirement"))
          render :edit, status: :unprocessable_entity
        end
      end

      def destroy
        return unless require_configure!

        @requirement.destroy!
        redirect_to workspace_timetable_calendar_lesson_requirements_path(@calendar), notice: "Lesson requirement removed."
      end

      def bulk
        return unless require_configure!

        set_page!(title: "Bulk lesson requirements", breadcrumbs: crumbs("Bulk configure"))
        load_form_options
        @preview = nil
      end

      def bulk_preview
        return unless require_configure!

        set_page!(title: "Review bulk changes", breadcrumbs: crumbs("Bulk preview"))
        load_form_options
        @preview = build_bulk_rows
        render :bulk
      end

      def bulk_confirm
        return unless require_configure!

        rows = build_bulk_rows
        created = 0
        ActiveRecord::Base.transaction do
          rows.each do |row|
            next if row[:skip]

            record = @calendar.lesson_requirements.find_or_initialize_by(
              class_section_id: row[:class_section_id],
              subject_id: row[:subject_id]
            )
            record.lessons_per_week = row[:lessons_per_week]
            record.lesson_duration_minutes = row[:lesson_duration_minutes]
            record.save!
            created += 1
          end
        end
        redirect_to workspace_timetable_calendar_lesson_requirements_path(@calendar), notice: "Applied #{created} lesson requirement updates."
      rescue ActiveRecord::RecordInvalid => e
        redirect_to bulk_workspace_timetable_calendar_lesson_requirements_path(@calendar), alert: e.record.errors.full_messages.to_sentence
      end

      private

      def set_requirement!
        @requirement = @calendar.lesson_requirements.find_by(id: params[:id])
        redirect_to workspace_timetable_calendar_lesson_requirements_path(@calendar), alert: "Requirement not found." unless @requirement
      end

      def requirement_params
        params.require(:timetable_lesson_requirement).permit(
          :class_section_id, :subject_id, :lessons_per_week, :lesson_duration_minutes, :preferred_staff_member_id
        )
      end

      def load_form_options
        @classes = ClassSection.active.where(school_id: current_school.id, academic_year_id: @calendar.academic_year_id).order(:name)
        @subjects = Subject.active.where(school_id: current_school.id).order(:name)
        @staff = StaffMember.active.where(school_id: current_school.id).order(:display_name)
      end

      def build_bulk_rows
        class_ids = Array(params[:class_section_ids]).reject(&:blank?)
        subject_id = params[:subject_id]
        lessons = params[:lessons_per_week].to_i
        duration = params[:lesson_duration_minutes].presence&.to_i
        return [] if class_ids.empty? || subject_id.blank? || lessons <= 0

        class_ids.map do |class_id|
          klass = ClassSection.find_by(id: class_id, school_id: current_school.id, academic_year_id: @calendar.academic_year_id)
          next { skip: true } unless klass

          effective = Academics::EffectiveSubjectOfferings.new(
            school: current_school,
            academic_year: @calendar.academic_year,
            class_section: klass
          )
          unless effective.include_subject?(subject_id)
            next { skip: true, reason: "Subject not effectively offered for #{klass.name}" }
          end

          {
            skip: false,
            class_section_id: klass.id,
            class_name: klass.name,
            subject_id: subject_id,
            lessons_per_week: lessons,
            lesson_duration_minutes: duration
          }
        end.compact
      end

      def crumbs(label)
        [
          { label: "Home", path: workspace_path },
          { label: "Timetable", path: workspace_timetable_root_path },
          { label: @calendar.name, path: workspace_timetable_calendar_path(@calendar) },
          { label: label }
        ]
      end
    end
  end
end
