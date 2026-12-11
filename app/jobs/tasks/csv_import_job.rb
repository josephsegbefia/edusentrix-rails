# frozen_string_literal: true

module Tasks
  class CsvImportJob < ApplicationJob
    queue_as :tasks

    def perform(task_id)
      ctx = ExecutionContext.establish!(task_id: task_id)
      task = ctx.task
      review = ImportReview.find(task.input_payload.fetch("import_review_id"))

      Authorization::Gate.new(
        actor: ctx.actor,
        membership: Current.membership,
        organisation: ctx.organisation,
        school: ctx.school
      ).authorize!("imports.run")

      review.with_lock do
        review.reload
        return finish_existing!(task, review) if review.status == "completed"

        review.update!(status: "processing") unless review.status == "processing"
      end

      task.mark_running!
      io = StringIO.new(review.source_file.download)
      result = run_import(review, io)

      review.update!(
        status: "completed",
        completed_at: Time.current,
        row_summary: review.row_summary.merge(
          "created" => result.created,
          "skipped" => result.skipped,
          "failed" => 0
        ),
        error_messages: result.errors
      )

      task.mark_completed!(
        result: {
          "import_review_id" => review.id,
          "created" => result.created,
          "skipped" => result.skipped,
          "errors" => result.errors
        }
      )
    rescue StandardError => e
      review_id = BackgroundTask.find_by(id: task_id)&.input_payload&.fetch("import_review_id", nil)
      review = ImportReview.find_by(id: review_id)
      review&.update!(status: "failed", completed_at: Time.current, error_messages: [ e.message ])
      BackgroundTask.find_by(id: task_id)&.mark_failed!(e.message)
      raise
    end

    private

    def finish_existing!(task, review)
      task.mark_completed!(
        result: {
          "import_review_id" => review.id,
          "created" => review.row_summary.fetch("created", 0),
          "skipped" => review.row_summary.fetch("skipped", 0),
          "errors" => review.error_messages
        }
      )
    end

    def run_import(review, io)
      case review.import_type
      when "students"
        People::StudentCsvImporter.new(
          organisation: review.organisation,
          school: review.school,
          actor: review.actor,
          io: io
        ).call(all_or_nothing: true)
      when "staff"
        People::StaffCsvImporter.new(
          organisation: review.organisation,
          school: review.school,
          io: io
        ).call(all_or_nothing: true)
      else
        raise Imports::ReviewCoordinator::Error, "Unsupported import type"
      end
    end
  end
end