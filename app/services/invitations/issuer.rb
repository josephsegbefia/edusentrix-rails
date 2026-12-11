# frozen_string_literal: true

module Invitations
  class Issuer
    TTL = 7.days
    INVITABLE_ROLES = %w[
      school_administrator
      bursar
      teacher
      admissions_officer
      librarian
      general_staff
    ].freeze

    Issue = Data.define(:invitation, :raw_token)
    class IssueError < StandardError; end

    def initialize(actor:, membership:)
      @actor = actor
      @membership = membership
    end

    def issue!(destination:, role_key:, scope_type:, organisation:, school: nil, campus: nil, target_staff_member: nil, request: nil)
      raise IssueError, "inactive actor" unless @actor&.active?
      raise IssueError, "inactive membership" unless @membership&.active?
      raise IssueError, "role not invitable" unless INVITABLE_ROLES.include?(role_key.to_s)
      raise IssueError, "role/scope mismatch" unless Authorization::RoleCatalogue.allowed_for_scope?(role_key, scope_type)

      Authorization::Gate.new(
        actor: @actor,
        membership: @membership,
        organisation: organisation,
        school: school,
        campus: campus
      ).authorize!("invitations.sms.manage")

      normalized = Auth::PhoneNormalizer.normalize!(destination)

      raw_token = SecureRandom.urlsafe_base64(32)
      if target_staff_member.present?
        raise IssueError, "staff record outside invitation school" if school && target_staff_member.school_id != school.id
        raise IssueError, "staff record already linked to another user" if target_staff_member.user_id.present?
      end

      invitation = Invitation.create!(
        organisation: organisation,
        school: school,
        campus: campus,
        invited_by: @actor,
        destination_e164: normalized.e164,
        role_key: role_key,
        token_digest: self.class.token_digest(raw_token),
        status: "pending",
        scope_type: scope_type,
        expires_at: TTL.from_now,
        target_staff_member: target_staff_member
      )

      Communications::Dispatch.sms!(
        destination: invitation.destination_e164,
        template_key: "invitation.issued",
        body: invitation_message_body(raw_token),
        category: Communications::Categories::PLATFORM_ESSENTIAL,
        organisation: organisation,
        school: school,
        source: invitation,
        correlation_id: Current.request_id,
        idempotency_key: "invitation:#{invitation.id}:issued",
        metadata: {
          "invitation_id" => invitation.id,
          "masked_destination" => mask(invitation.destination_e164),
          "inspection_token" => raw_token
        }
      )

      Audit::Recorder.new.record!(
        action: "invitation.issued",
        resource: invitation,
        actor: @actor,
        organisation: organisation,
        school: school,
        campus: campus,
        metadata: {
          "role_key" => role_key,
          "scope_type" => scope_type,
          "destination_masked" => mask(invitation.destination_e164),
          "target_staff_member_id" => target_staff_member&.id
        }
      )

      self.class.last_raw_token_for_tests = raw_token if Rails.env.test?
      Issue.new(invitation: invitation, raw_token: raw_token)
    end

    class << self
      attr_accessor :last_raw_token_for_tests
    end

    def self.token_digest(raw_token)
      OpenSSL::HMAC.hexdigest("SHA256", digest_key, raw_token.to_s)
    end

    def self.find_by_raw_token(raw_token)
      return if raw_token.blank?

      Invitation.find_by(token_digest: token_digest(raw_token))
    end

    def self.digest_key
      ActiveSupport::KeyGenerator.new(Rails.application.secret_key_base).generate_key("invitation_token", 32)
    end

    private

    def invitation_message_body(raw_token)
      url = Rails.application.routes.url_helpers.invitation_url(
        raw_token,
        **Rails.application.config.action_mailer.default_url_options
      )
      "You have been invited to join a school on EduSentrix. Open #{url} to continue."
    end

    def mask(e164)
      return e164 if e164.length < 8

      "#{e164[0, 4]}****#{e164[-3, 3]}"
    end
  end
end

