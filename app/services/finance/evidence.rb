# frozen_string_literal: true

module Finance
  module Evidence
    def self.store!(upload, access)
      raise ArgumentError, "Choose a PDF or image up to 10 MB." unless upload.size.between?(1, InstitutionalFile::MAX_BYTES)

      io = upload.tempfile
      detected = Marcel::MimeType.for(io)
      io.rewind
      unless detected.in?(%w[application/pdf image/png image/jpeg image/webp])
        raise ArgumentError, "Choose a PDF, PNG, JPEG or WebP document."
      end

      filename = ActiveStorage::Filename.new(upload.original_filename).sanitized
      file = InstitutionalFile.create!(school: access.school, organisation: access.school.organisation,
        uploaded_by: access.actor, purpose: "finance_evidence", original_filename: filename,
        content_type: detected, byte_size: upload.size, status: "available")
      file.document.attach(io: StringIO.new(io.read), filename: filename, content_type: detected, identify: false)
      file
    end
  end
end
