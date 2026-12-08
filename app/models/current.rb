# frozen_string_literal: true

# Request/job execution context. Not a security boundary by itself — Authorization::Gate enforces access.
class Current < ActiveSupport::CurrentAttributes
  attribute :request_id
  attribute :actor
  attribute :membership
  attribute :organisation
  attribute :school
  attribute :campus
  attribute :platform_context

  resets do
    self.platform_context = false
  end

  def self.establish!(
    actor: nil,
    membership: nil,
    organisation: nil,
    school: nil,
    campus: nil,
    platform_context: false,
    request_id: nil
  )
    self.request_id = request_id if request_id.present?
    self.actor = actor
    self.membership = membership
    self.organisation = organisation
    self.school = school
    self.campus = campus
    self.platform_context = platform_context
    validate_consistency!
    self
  end

  def self.clear_institutional_context!
    self.actor = nil
    self.membership = nil
    self.organisation = nil
    self.school = nil
    self.campus = nil
    self.platform_context = false
  end

  def self.tenant_present?
    organisation.present? || platform_context
  end

  def self.validate_consistency!
    # Structural ancestry only. Membership coverage is enforced by Authorization::Gate.
    if membership.present?
      raise Authorization::ContextError, "membership user mismatch" if actor && membership.user_id != actor.id
      if organisation && membership.organisation_id != organisation.id
        raise Authorization::ContextError, "membership organisation mismatch"
      end
    end

    if school && organisation && school.organisation_id != organisation.id
      raise Authorization::ContextError, "school does not belong to organisation"
    end

    if campus
      raise Authorization::ContextError, "campus school mismatch" if school && campus.school_id != school.id
      raise Authorization::ContextError, "campus organisation mismatch" if organisation && campus.organisation_id != organisation.id
    end

    true
  end
end

