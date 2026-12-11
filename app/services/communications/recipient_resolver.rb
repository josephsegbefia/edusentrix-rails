# frozen_string_literal: true

module Communications
  # Canonical recipient resolution against Core records.
  # Distinguishes contacts, verified destinations, accounts, and relationship roles.
  class RecipientResolver
    Recipient = Data.define(
      :kind, :reference_type, :reference_id, :destination, :channel,
      :user_id, :display_name, :student_ids, :verified
    )

    class Error < StandardError; end
    class UnauthorizedRecipient < Error; end

    def initialize(organisation:, school:, campus: nil)
      @organisation = organisation
      @school = school
      @campus = campus
    end

    def resolve!(kind:, reference:, channel:, operation_key:)
      operation = Operations.fetch!(operation_key)
      raise UnauthorizedRecipient, "channel mismatch" unless operation.channel == channel.to_s

      case kind.to_s
      when "user"
        resolve_user!(reference, channel)
      when "staff_member"
        resolve_staff!(reference, channel)
      when "guardian"
        resolve_guardian!(reference, channel)
      when "destination"
        resolve_raw_destination!(reference, channel, operation)
      else
        raise UnauthorizedRecipient, "unsupported recipient kind=#{kind}"
      end
    end

    def revalidate!(recipient, operation_key:)
      resolve!(
        kind: recipient.kind,
        reference: load_reference(recipient),
        channel: recipient.channel,
        operation_key: operation_key
      )
    end

    private

    def resolve_user!(user, channel)
      user = User.find(user.id) if user.is_a?(User)
      membership = Membership.active.find_by(user_id: user.id, organisation_id: @organisation.id)
      raise UnauthorizedRecipient, "user has no active institutional membership" unless membership
      raise UnauthorizedRecipient, "user outside school scope" if @school && membership.school_id.present? && membership.school_id != @school.id

      destination = destination_for(user, channel)
      raise UnauthorizedRecipient, "user has no verified #{channel} destination" if destination.blank?

      Recipient.new(
        kind: "user",
        reference_type: "User",
        reference_id: user.id,
        destination: destination,
        channel: channel,
        user_id: user.id,
        display_name: user.display_name,
        student_ids: [],
        verified: true
      )
    end

    def resolve_staff!(staff, channel)
      staff = StaffMember.find(staff.id)
      raise UnauthorizedRecipient, "staff outside organisation" if staff.organisation_id != @organisation.id
      raise UnauthorizedRecipient, "staff outside school" if @school && staff.school_id != @school.id
      raise UnauthorizedRecipient, "staff outside campus" if @campus && staff.campus_id.present? && staff.campus_id != @campus.id

      destination = if channel.to_s == "email"
        staff.contact_email.presence || staff.user&.primary_email
      else
        staff.contact_phone_e164.presence || staff.user&.primary_phone_e164
      end
      raise UnauthorizedRecipient, "staff has no #{channel} destination" if destination.blank?

      Recipient.new(
        kind: "staff_member",
        reference_type: "StaffMember",
        reference_id: staff.id,
        destination: destination,
        channel: channel,
        user_id: staff.user_id,
        display_name: staff.display_name,
        student_ids: [],
        verified: staff.user_id.present?
      )
    end

    def resolve_guardian!(guardian, channel)
      guardian = Guardian.find(guardian.id)
      raise UnauthorizedRecipient, "guardian outside organisation" if guardian.organisation_id != @organisation.id
      raise UnauthorizedRecipient, "guardian outside school" if @school && guardian.school_id != @school.id

      # Contact destination ≠ automatic authorization for every student topic.
      destination = channel.to_s == "email" ? guardian.contact_email : guardian.contact_phone_e164
      raise UnauthorizedRecipient, "guardian has no #{channel} destination" if destination.blank?

      student_ids = guardian.guardian_relationships.active.pluck(:student_id)
      Recipient.new(
        kind: "guardian",
        reference_type: "Guardian",
        reference_id: guardian.id,
        destination: destination,
        channel: channel,
        user_id: guardian.user_id,
        display_name: guardian.display_name,
        student_ids: student_ids,
        verified: guardian.user_id.present?
      )
    end

    def resolve_raw_destination!(destination, channel, operation)
      # Platform auth may address a phone before membership exists.
      raise UnauthorizedRecipient, "raw destination only for platform essential ops" unless operation.category == Categories::PLATFORM_ESSENTIAL

      Recipient.new(
        kind: "destination",
        reference_type: nil,
        reference_id: nil,
        destination: destination.to_s,
        channel: channel,
        user_id: nil,
        display_name: nil,
        student_ids: [],
        verified: false
      )
    end

    def destination_for(user, channel)
      case channel.to_s
      when "sms" then user.primary_phone_e164
      when "email" then user.primary_email
      else nil
      end
    end

    def load_reference(recipient)
      return recipient.destination if recipient.kind == "destination"
      recipient.reference_type.constantize.find(recipient.reference_id)
    end
  end
end
