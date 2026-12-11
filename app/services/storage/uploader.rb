# frozen_string_literal: true

module Storage
  class Uploader
    def upload!(
      io:,
      filename:,
      content_type:,
      organisation:,
      school: nil,
      purpose: "general",
      uploaded_by: Current.actor
    )
      raise Authorization::Denied, "upload not authorized" unless AccessGate.new.allow_upload?

      byte_size = io.respond_to?(:size) ? io.size : io.string.bytesize
      raise ArgumentError, "file too large" if byte_size > InstitutionalFile::MAX_BYTES
      raise ArgumentError, "content type not allowed" unless InstitutionalFile::ALLOWED_CONTENT_TYPES.include?(content_type)

      # Materialize bytes once so Active Storage attach cannot see a spent IO.
      payload = if io.respond_to?(:read)
        io.rewind if io.respond_to?(:rewind)
        io.read
      else
        io.to_s
      end

      # Attach outside the metadata transaction so Active Storage blobs remain
      # visible under transactional tests and nested after_commit semantics.
      record = InstitutionalFile.create!(
        organisation: organisation,
        school: school,
        uploaded_by: uploaded_by,
        purpose: purpose,
        original_filename: filename,
        content_type: content_type,
        byte_size: byte_size,
        status: "available"
      )
      record.document.attach(
        io: StringIO.new(payload),
        filename: filename,
        content_type: content_type
      )
      raise ArgumentError, "upload did not attach" unless record.document.attached?

      Events::OutboxPublisher.new.publish!(
        event_type: "platform.file.available",
        organisation: organisation,
        school: school,
        actor: uploaded_by,
        resource: record,
        payload: {
          "institutional_file_id" => record.id,
          "purpose" => purpose,
          "content_type" => content_type,
          "byte_size" => byte_size
        }
      )

      Audit::Recorder.new.record!(
        action: "files.upload",
        resource: record,
        organisation: organisation,
        school: school,
        actor: uploaded_by,
        metadata: { purpose: purpose, content_type: content_type, byte_size: byte_size }
      )

      record.reload
      record
    end
  end
end
