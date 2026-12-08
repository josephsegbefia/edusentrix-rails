# frozen_string_literal: true

module Tenancy
  # Explicit tenant-scoped query helpers. Prefer these over default_scope.
  module ScopedQuery
    module_function

    def schools_for(organisation)
      raise Authorization::ContextError, "organisation required" if organisation.blank?

      School.for_organisation(organisation.id)
    end

    def campuses_for(school)
      raise Authorization::ContextError, "school required" if school.blank?

      Campus.for_school(school.id)
    end

    def memberships_for_actor(actor, organisation: nil)
      raise Authorization::ContextError, "actor required" if actor.blank?

      scope = Membership.where(user_id: actor.id)
      organisation ? scope.where(organisation_id: organisation.id) : scope
    end
  end
end
