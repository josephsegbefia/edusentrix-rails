# frozen_string_literal: true

module People
  # Canonical guardian ↔ student relationships. Removes archive status instead of silent delete.
  class GuardianRelationshipManager
    class Error < StandardError; end

    def initialize(organisation:, school:, actor: nil)
      @organisation = organisation
      @school = school
      @actor = actor
    end

    def link_existing!(student:, guardian:, relationship_type: "parent", legal_guardian: false, emergency_contact: false,
                       financial_responsibility: false, portal_access_authorized: false)
      pupil = @school.students.find(student.id)
      contact = @school.guardians.find(guardian.id)
      boolean = ActiveModel::Type::Boolean.new

      relationship = GuardianRelationship.find_by(guardian_id: contact.id, student_id: pupil.id)
      if relationship
        relationship.update!(
          relationship_type: relationship_type,
          legal_guardian: boolean.cast(legal_guardian),
          emergency_contact: boolean.cast(emergency_contact),
          financial_responsibility: boolean.cast(financial_responsibility),
          portal_access_authorized: boolean.cast(portal_access_authorized),
          status: "active"
        )
        return relationship
      end

      GuardianRelationship.create!(
        organisation: @organisation,
        school: @school,
        guardian: contact,
        student: pupil,
        relationship_type: relationship_type,
        legal_guardian: boolean.cast(legal_guardian),
        emergency_contact: boolean.cast(emergency_contact),
        financial_responsibility: boolean.cast(financial_responsibility),
        portal_access_authorized: boolean.cast(portal_access_authorized),
        status: "active"
      )
    rescue ActiveRecord::RecordInvalid => error
      raise Error, error.record.errors.full_messages.to_sentence
    end

    def create_and_link!(student:, display_name:, given_name: nil, family_name: nil, contact_phone_e164: nil,
                         contact_email: nil, relationship_type: "parent", legal_guardian: false, emergency_contact: false,
                         financial_responsibility: false)
      raise Error, "Guardian name is required" if display_name.blank?

      pupil = @school.students.find(student.id)
      guardian = Guardian.create!(
        organisation: @organisation,
        school: @school,
        display_name: display_name,
        given_name: given_name.presence,
        family_name: family_name.presence,
        contact_phone_e164: contact_phone_e164.presence,
        contact_email: contact_email.presence,
        status: "active"
      )

      link_existing!(
        student: pupil,
        guardian: guardian,
        relationship_type: relationship_type,
        legal_guardian: legal_guardian,
        emergency_contact: emergency_contact,
        financial_responsibility: financial_responsibility
      )
    rescue ActiveRecord::RecordInvalid => error
      raise Error, error.record.errors.full_messages.to_sentence
    end

    def update_relationship!(relationship:, attrs:)
      record = @school.guardian_relationships.find(relationship.id)
      raise Error, "Archived relationships cannot be edited" unless record.status == "active"

      safe = attrs.to_h.stringify_keys.slice(
        "relationship_type", "legal_guardian", "emergency_contact", "financial_responsibility", "portal_access_authorized"
      )
      boolean = ActiveModel::Type::Boolean.new
      %w[legal_guardian emergency_contact financial_responsibility portal_access_authorized].each do |key|
        safe[key] = boolean.cast(safe[key]) if safe.key?(key)
      end
      record.update!(safe)
      record
    rescue ActiveRecord::RecordInvalid => error
      raise Error, error.record.errors.full_messages.to_sentence
    end

    def remove_relationship!(relationship:)
      record = @school.guardian_relationships.find(relationship.id)
      record.update!(status: "archived")
      record
    rescue ActiveRecord::RecordInvalid => error
      raise Error, error.record.errors.full_messages.to_sentence
    end
  end
end