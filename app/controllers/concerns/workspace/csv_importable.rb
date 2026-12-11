# frozen_string_literal: true

module Workspace
  module CsvImportable
    extend ActiveSupport::Concern

    private

    def csv_import_coordinator
      Imports::ReviewCoordinator.new(
        actor: current_user,
        membership: current_membership,
        organisation: current_organisation,
        school: current_school
      )
    end

    def import_review_session_key(import_type)
      :"#{import_type.to_s.singularize}_import_review_id"
    end

    def remember_import_review!(import_type, review_id)
      session[import_review_session_key(import_type)] = review_id
    end
  end
end