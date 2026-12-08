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

      record = nil
      ActiveRecord::Base.transaction do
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
          io: io,
          filename: filename,
          content_type: content_type
        )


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
      end

      record
    end
  end
end
