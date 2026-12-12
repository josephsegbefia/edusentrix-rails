# frozen_string_literal: true

module Finance
  module Audit
    def self.record!(access, book, action, resource, metadata: {})
      ::Audit::Recorder.new.record!(
        action: "finance.#{action}", resource: resource, actor: access.actor,
        organisation: book.school.organisation, school: book.school, campus: access.membership.campus,
        metadata: metadata.merge(book_id: book.id, entity_id: book.entity_id)
      )
    end
  end
end
