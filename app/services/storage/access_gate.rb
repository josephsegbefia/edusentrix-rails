# frozen_string_literal: true

module Storage
  # Possession of an Active Storage signed id is NOT sufficient authorization.
  class AccessGate
    def initialize(
      actor: Current.actor,
      membership: Current.membership,
      organisation: Current.organisation,
      school: Current.school
    )
      @actor = actor
      @membership = membership
      @organisation = organisation
      @school = school
    end

    def allow_download?(institutional_file)
      return false if institutional_file.blank?
      return false if institutional_file.purpose == "finance_evidence"
      return false unless institutional_file.status == "available"
      return false if @actor.blank? || !@actor.active?
      return false if @membership.blank? || !@membership.active?
      return false if @organisation.blank? || @organisation.id != institutional_file.organisation_id
      return false if @membership.organisation_id != institutional_file.organisation_id

      if institutional_file.school_id.present?
        return false if @school.blank? || @school.id != institutional_file.school_id
        return false unless membership_covers_school?
      end

      Authorization::Gate.new(
        actor: @actor,
        membership: @membership,
        organisation: @organisation,
        school: @school
      ).allow?("files.read")
    end

    def allow_upload?
      return false if @actor.blank? || @membership.blank? || @organisation.blank?

      Authorization::Gate.new(
        actor: @actor,
        membership: @membership,
        organisation: @organisation,
        school: @school
      ).allow?("files.upload")
    end

    private

    def membership_covers_school?
      return true if @membership.scope_type == "organisation"
      @membership.school_id == @school.id
    end
  end
end
