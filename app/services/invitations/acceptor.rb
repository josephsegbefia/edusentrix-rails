# frozen_string_literal: true

module Invitations
  class Acceptor
    Result = Data.define(:ok, :invitation, :user, :membership, :session_issue, :challenge, :error)

    def start!(raw_token:, request: nil)
      invitation = Issuer.find_by_raw_token(raw_token)
      return failure(:not_found) unless invitation
      return failure(:expired, invitation) if invitation.expires_at <= Time.current || invitation.status == "expired"
      return failure(:revoked, invitation) if invitation.status == "revoked"
      return failure(:accepted, invitation) if invitation.status == "accepted"
      return failure(:not_pending, invitation) unless invitation.status == "pending"

      challenge = Auth::OtpIssuer.new.issue!(
        destination: invitation.destination_e164,
        purpose: "invitation_accept",
        country_code: Auth::PhoneNormalizer.normalize!(invitation.destination_e164).country_code,
        request: request,
        correlation_id: invitation.id
      )

      Result.new(ok: true, invitation: invitation, user: nil, membership: nil, session_issue: nil, challenge: challenge, error: nil)
    rescue Auth::OtpIssuer::IssueError => e
      Result.new(ok: false, invitation: invitation, user: nil, membership: nil, session_issue: nil, challenge: nil, error: e.code)
    end

    def complete!(raw_token:, challenge_id:, code:, display_name: nil, request: nil)
      invitation = Issuer.find_by_raw_token(raw_token)
      return failure(:not_found) unless invitation
      return failure(:expired, invitation) if invitation.expires_at <= Time.current || %w[expired revoked accepted].include?(invitation.status)

      verification = Auth::OtpVerifier.new.verify!(
        challenge_id: challenge_id,
        code: code,
        purpose: "invitation_accept"
      )
      unless verification.success?
        return Result.new(ok: false, invitation: invitation, user: nil, membership: nil, session_issue: nil, challenge: verification.challenge, error: verification.error)
      end

      challenge = verification.challenge
      if challenge.destination_e164 != invitation.destination_e164
        return failure(:recipient_mismatch, invitation)
      end
      if challenge.correlation_id.present? && challenge.correlation_id != invitation.id
        return failure(:challenge_mismatch, invitation)
      end

      outcome = provision_membership!(invitation, display_name)
      return outcome unless outcome.ok

      session_issue = Auth::SessionManager.create_session!(
        user: outcome.user,
        membership: outcome.membership,
        request: request
      )
      Result.new(
        ok: true,
        invitation: outcome.invitation,
        user: outcome.user,
        membership: outcome.membership,
        session_issue: session_issue,
        challenge: challenge,
        error: nil
      )
    end

    def revoke!(invitation:, actor:)
      return false unless invitation.status == "pending"

      invitation.update!(status: "revoked", revoked_at: Time.current)
      Audit::Recorder.new.record!(
        action: "invitation.revoked",
        resource: invitation,
        actor: actor,
        organisation: invitation.organisation,
        school: invitation.school,
        campus: invitation.campus
      )
      true
    end

    private

    def provision_membership!(invitation, display_name)
      user = nil
      membership = nil
      error = nil

      ActiveRecord::Base.transaction do
        locked = Invitation.lock.find_by(id: invitation.id, status: "pending")
        unless locked
          error = :not_pending
          raise ActiveRecord::Rollback
        end

        invitation = locked
        if invitation.expires_at <= Time.current
          invitation.update!(status: "expired")
          error = :expired
          raise ActiveRecord::Rollback
        end

        user = User.find_by(primary_phone_e164: invitation.destination_e164)
        if user.nil?
          user = User.create!(
            display_name: display_name.to_s.strip.presence || "Team member",
            primary_phone_e164: invitation.destination_e164,
            phone_verified_at: Time.current,
            status: "active"
          )
        else
          unless user.active?
            error = :inactive
            raise ActiveRecord::Rollback
          end
          user.update!(phone_verified_at: Time.current) unless user.phone_verified?
        end

        membership = Membership.find_or_initialize_by(
          user_id: user.id,
          organisation_id: invitation.organisation_id,
          school_id: invitation.school_id,
          campus_id: invitation.campus_id,
          scope_type: invitation.scope_type
        )
        if membership.persisted? && membership.revoked?
          error = :membership_revoked
          raise ActiveRecord::Rollback
        end

        membership.status = "active"
        membership.activated_at ||= Time.current
        membership.suspended_at = nil
        membership.save!

        unless membership.role_assignments.exists?(role_key: invitation.role_key)
          RoleAssignment.create!(membership: membership, role_key: invitation.role_key)
        end

        staff_link_error = link_staff_member!(invitation, user)
        if staff_link_error
          error = staff_link_error
          raise ActiveRecord::Rollback
        end

        invitation.update!(
          status: "accepted",
          accepted_at: Time.current,
          accepted_by: user
        )

        Audit::Recorder.new.record!(
          action: "invitation.accepted",
          resource: invitation,
          actor: user,
          organisation: invitation.organisation,
          school: invitation.school,
          campus: invitation.campus,
          metadata: {
            "membership_id" => membership.id,
            "role_key" => invitation.role_key,
            "target_staff_member_id" => invitation.target_staff_member_id
          }
        )
      end

      return failure(error || :not_pending, invitation) if error || membership.nil? || user.nil?

      Result.new(ok: true, invitation: invitation.reload, user: user, membership: membership, session_issue: nil, challenge: nil, error: nil)
    end

    # Returns an error symbol on failure, nil on success / no-op.
    def link_staff_member!(invitation, user)
      return if invitation.target_staff_member_id.blank?

      staff = StaffMember.lock.find_by(id: invitation.target_staff_member_id)
      return :staff_missing unless staff
      return :staff_scope_mismatch if invitation.school_id.present? && staff.school_id != invitation.school_id
      return :staff_already_linked if staff.user_id.present? && staff.user_id != user.id

      staff.update!(user_id: user.id) if staff.user_id.blank?
      nil
    end


    def failure(error, invitation = nil)
      Result.new(ok: false, invitation: invitation, user: nil, membership: nil, session_issue: nil, challenge: nil, error: error)
    end
  end
end
