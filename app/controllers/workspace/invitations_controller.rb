# frozen_string_literal: true

module Workspace
  class InvitationsController < BaseController
    include PhoneParams
    include Workspace::ModalRespondable

    def index
      return unless authorize_workspace!("invitations.sms.manage")

      set_page!(title: "Invitations", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Invitations" }
      ])
      load_directory!
    end

    def new
      return unless authorize_workspace!("invitations.sms.manage")

      set_page!(title: "Invite teammate", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Invitations", path: workspace_invitations_path },
        { label: "Invite" }
      ])
      load_roles!
    end

    def create
      return unless authorize_workspace!("invitations.sms.manage")

      phone = resolved_phone_param
      raise Auth::PhoneNormalizer::InvalidPhoneError, "blank" if phone.blank?

      issue = Invitations::Issuer.new(actor: current_user, membership: current_membership).issue!(
        destination: Auth::PhoneNormalizer.normalize!(phone, country_code: resolved_country_code_param).e164,
        role_key: params.require(:role_key),
        scope_type: current_membership.scope_type,
        organisation: current_organisation,
        school: current_school,
        campus: current_membership.scope_type == "campus" ? current_campus : nil,
        request: request
      )
      @invitation = issue.invitation
      @masked_destination = mask_destination(@invitation.destination_e164)
      @role_label = Authorization::RoleCatalogue.label_for(@invitation.role_key)
      flash.now[:notice] = if DevLab.enabled?
        "Invitation prepared. Copy the full link from Dev Lab deliveries."
      else
        "Invitation prepared for #{@masked_destination}."
      end
      set_page!(title: "Invitation created", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Invitations", path: workspace_invitations_path },
        { label: "Created" }
      ])
      render :created
    rescue Invitations::Issuer::IssueError, Authorization::Denied, Auth::PhoneNormalizer::InvalidPhoneError, ActionController::ParameterMissing => e
      @invitation_error = e.is_a?(Auth::PhoneNormalizer::InvalidPhoneError) ? "Enter a valid mobile number for the selected country." : e.message
      load_roles!
      if modal_flow?
        load_directory!
        @invitation_modal_open = true
        set_page!(title: "Invitations", breadcrumbs: [ { label: "Home", path: workspace_path }, { label: "Invitations" } ])
        render :index, status: :unprocessable_entity
      else
        render :new, status: :unprocessable_entity
      end
    end

    def revoke
      return unless authorize_workspace!("invitations.sms.manage")

      invitation = scoped_invitations.find(params[:id])
      Invitations::Acceptor.new.revoke!(invitation: invitation, actor: current_user)
      redirect_to workspace_invitations_path, notice: "Invitation revoked."
    rescue Authorization::Denied, ActiveRecord::RecordNotFound, StandardError => error
      redirect_to workspace_invitations_path, alert: error.message
    end

    def resend
      return unless authorize_workspace!("invitations.sms.manage")

      invitation = scoped_invitations.find(params[:id])
      raise Invitations::Issuer::IssueError, "only pending invitations can be resent" unless invitation.pending?

      # Reminder only — raw token is not stored, so the original link cannot be reconstructed.
      Communications::Dispatch.sms!(
        destination: invitation.destination_e164,
        template_key: "invitation.resent",
        body: "Your EduSentrix invitation is still waiting. Open the original invitation link to continue.",
        category: Communications::Categories::PLATFORM_ESSENTIAL,
        organisation: invitation.organisation,
        school: invitation.school,
        source: invitation,
        correlation_id: Current.request_id,
        idempotency_key: "invitation:#{invitation.id}:resent:#{Time.current.to_i / 60}",
        metadata: {
          "invitation_id" => invitation.id,
          "masked_destination" => mask_destination(invitation.destination_e164)
        }
      )
      Audit::Recorder.new.record!(
        action: "invitation.resent",
        resource: invitation,
        actor: current_user,
        organisation: invitation.organisation,
        school: invitation.school,
        campus: invitation.campus,
        metadata: { "invitation_id" => invitation.id }
      )
      redirect_to workspace_invitations_path, notice: "Invitation reminder prepared."
    rescue Invitations::Issuer::IssueError, Authorization::Denied, ActiveRecord::RecordNotFound => error
      redirect_to workspace_invitations_path, alert: error.message
    end

    private

    def load_roles!
      @roles = Invitations::Issuer::INVITABLE_ROLES.select { |role| Authorization::RoleCatalogue.allowed_for_scope?(role, current_membership.scope_type) }
    end

    def load_directory!
      @directory = Invitations::Directory.new(scope: scoped_invitations, params: params)
      load_roles!
    end

    def scoped_invitations
      Invitation.where(organisation_id: current_organisation.id, school_id: [ nil, current_school&.id ])
    end

    def mask_destination(e164)
      return e164 if e164.to_s.length < 8

      "#{e164[0, 4]}****#{e164[-3, 3]}"
    end
  end
end
