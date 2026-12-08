# frozen_string_literal: true

module DevLab
  class PersonaSessionsController < ApplicationController
    layout "dev_lab"

    before_action :ensure_dev_lab_enabled!
    before_action :ensure_local_dev_lab_request!

    def create
      membership = Membership.where.not(demo_key: nil).find_by(id: params.require(:membership_id))
      unless membership&.active?
        redirect_to dev_lab_section_path("personas"), alert: "Unknown or inactive demo membership." and return
      end

      user = membership.user
      unless user&.active? && user.demo_key.present?
        redirect_to dev_lab_section_path("personas"), alert: "Demo persona is not allowlisted." and return
      end

      issue = Auth::SessionManager.create_session!(user: user, membership: membership, request: request)
      Auth::SessionManager.set_session_cookie(cookies, issue.raw_token, request: request)

      Audit::Recorder.new.record!(
        action: "dev_lab.persona_session.created",
        resource: membership,
        actor: user,
        organisation: membership.organisation,
        school: membership.school,
        campus: membership.campus,
        metadata: { "demo_key" => membership.demo_key }
      )

      redirect_to workspace_path, notice: "Dev Lab persona session established for #{user.display_name}."
    end

    def destroy
      if (session_record = Auth::SessionManager.find_from_request(request))
        Auth::SessionManager.revoke!(session_record)
      end
      Auth::SessionManager.clear_session_cookie(cookies)
      redirect_to dev_lab_section_path("personas"), notice: "Persona session cleared."
    end

    private

    def ensure_dev_lab_enabled!
      return if DevLab.enabled?

      head :not_found
    end

    def ensure_local_dev_lab_request!
      return if local_request?

      head :forbidden
    end

    def local_request?
      return true if Rails.env.test?

      ip = request.remote_ip
      %w[127.0.0.1 ::1].include?(ip) || ip.to_s.start_with?("127.")
    end
  end
end
