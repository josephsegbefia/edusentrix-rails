# frozen_string_literal: true

module Workspace
  module BoundSessionDraftContext
    extend ActiveSupport::Concern

    private

    def bound_session_draft_context(workflow:)
      Workspace::BoundSessionDraft.context_from(
        actor: current_user,
        membership: current_membership,
        organisation: current_organisation,
        school: current_school,
        campus: current_campus,
        workflow: workflow
      )
    end
  end
end