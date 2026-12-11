# frozen_string_literal: true

module Imports
  class ReviewCoordinator
    class Error < StandardError; end

    def initialize(actor:, membership:, organisation:, school:)
      @actor = actor
      @membership = membership
      @organisation = organisation
      @school = school
      @gate = Authorization::Gate.new(
        actor: actor,
        membership: membership,
        organisation: organisation,
        school: school
      )
    end

    def stage!(import_type:, file:)
      @gate.authorize!("imports.run")

      io = file.tempfile
      digest = CsvSupport.digest_io(io)
      table = CsvSupport.read_table(io)
      mapping = CsvSupport.mapping_for(table)
      unsupported = unsupported_headers_for(import_type, table)

      preview = build_preview(import_type, io)
      review = nil

      ActiveRecord::Base.transaction do
        expire_stale_reviews!(import_type: import_type)

        review = ImportReview.create!(
          actor: @actor,
          membership: @membership,
          organisation: @organisation,
          school: @school,
          import_type: import_type,
          file_digest: digest,
          status: "staged",
          revision: 0,
          mapping: mapping,
          row_summary: {
            "valid" => preview.valid_rows,
            "invalid" => preview.invalid_rows,
            "duplicates" => preview.duplicates,
            "total" => preview.valid_rows + preview.invalid_rows
          },
          error_messages: preview.errors,
          sample_rows: preview.sample,
          unsupported_columns: unsupported.map(&:to_s),
          expires_at: ImportReview::DEFAULT_TTL.from_now
        )

        file.tempfile.rewind
        review.source_file.attach(
          io: file.tempfile,
          filename: sanitized_filename(file),
          content_type: file.content_type.presence || "text/csv",
          identify: false
        )
      end

      attach_review_id!(preview, review.id)
    end

    def confirm!(import_review_id:, uploaded_file: nil)
      @gate.authorize!("imports.run")

      review = ImportReview.find(import_review_id)
      assert_review_context!(review)

      if uploaded_file.present?
        digest = CsvSupport.digest_io(uploaded_file.tempfile)
        raise Error, "Uploaded file does not match the reviewed import" if digest != review.file_digest
      elsif !review.source_file.attached?
        raise Error, "Reviewed file is no longer available"
      end

      raise Error, "This import preview has expired" if review.expired?
      raise Error, "This import preview is no longer available" unless review.status == "staged"
      unless review.all_or_nothing_ready?
        raise Error, "Resolve rejected rows before confirming this import"
      end

      review.with_lock do
        review.reload
        raise Error, "This import preview is no longer available" unless review.status == "staged"

        review.update!(status: "confirmed", confirmed_at: Time.current, revision: review.revision + 1)
      end

      task = Tasks::Tracker.new.enqueue!(
        task_type: task_type_for(review.import_type),
        queue_name: "tasks",
        organisation: @organisation,
        school: @school,
        actor: @actor,
        input_payload: { "import_review_id" => review.id },
        job_class: Tasks::CsvImportJob
      )
      review.update!(background_task_id: task.id, status: "processing")
      # Browser/system tests use the :test adapter without a worker process.
      Tasks::CsvImportJob.perform_now(task.id) if Rails.env.test?
      task.reload
      task
    end

    private

    def build_preview(import_type, io)
      case import_type
      when "students"
        People::StudentCsvImporter.new(organisation: @organisation, school: @school, actor: @actor, io: io).preview
      when "staff"
        People::StaffCsvImporter.new(organisation: @organisation, school: @school, io: io).preview
      else
        raise Error, "Unsupported import type"
      end
    end

    def unsupported_headers_for(import_type, table)
      allowed = case import_type
                when "students" then People::StudentCsvImporter::KNOWN_HEADERS
                when "staff" then People::StaffCsvImporter::KNOWN_HEADERS
                else []
                end
      CsvSupport.unsupported_headers(table, allowed: allowed)
    end

    def assert_review_context!(review)
      raise Error, "Import review not found in this school" if review.school_id != @school.id
      raise Error, "Import review organisation mismatch" if review.organisation_id != @organisation.id
      raise Error, "Import review actor mismatch" if review.actor_id != @actor.id
      raise Error, "Import review membership mismatch" if review.membership_id != @membership.id
    end

    def expire_stale_reviews!(import_type:)
      ImportReview.staged_for(actor: @actor, school: @school, import_type: import_type)
                  .find_each do |review|
        review.update!(status: "expired")
      end
    end

    def sanitized_filename(file)
      name = file.original_filename.to_s
      name = "import.csv" if name.blank?
      name.gsub(/[^\w.\-]+/, "_")
    end

    def task_type_for(import_type)
      case import_type
      when "students" then "imports.csv.students"
      when "staff" then "imports.csv.staff"
      else
        raise Error, "Unsupported import type"
      end
    end

    def attach_review_id!(preview, review_id)
      case preview
      when People::StudentCsvImporter::Preview
        People::StudentCsvImporter::Preview.new(
          preview.valid_rows, preview.invalid_rows, preview.duplicates, preview.errors, preview.sample, review_id
        )
      when People::StaffCsvImporter::Preview
        People::StaffCsvImporter::Preview.new(
          preview.valid_rows, preview.invalid_rows, preview.duplicates, preview.ignored_columns,
          preview.errors, preview.sample, review_id
        )
      else
        preview
      end
    end
  end
end