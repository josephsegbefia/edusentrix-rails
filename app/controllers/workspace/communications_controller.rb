# frozen_string_literal: true

module Workspace
  class CommunicationsController < BaseController
    include Workspace::SchoolScoped

    before_action -> { require_current_school! }

    def index
      return unless authorize_workspace!("communications.history.read")

      set_page!(
        title: "Communications",
        breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "Communications" }
        ]
      )
      @directory = Communications::Directory.new(scope: delivery_scope, params: params)
      @channel_readiness = channel_readiness
    end

    def show
      return unless authorize_workspace!("communications.history.read")

      @delivery = authorize_scoped_record!(delivery_scope.find(params[:id]))
      set_page!(
        title: "Delivery detail",
        breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "Communications", path: workspace_communications_path },
          { label: @delivery.template_key }
        ]
      )
    end

    private

    def delivery_scope
      scoped_relation(
        CommunicationDelivery.where(organisation_id: current_organisation.id, school_id: current_school.id)
      )
    end

    def channel_readiness
      {
        sms: {
          available: true,
          live: Edusentrix::Runtime.external_dispatch_enabled? && Communications::SmsGateway.adapter_name == "arkesel",
          label: Edusentrix::Runtime.external_dispatch_enabled? ? "Provider mode (authorized environments only)" : "Recorded / development adapters"
        },
        email: {
          available: true,
          live: false,
          label: "Recorded Action Mailer (live provider O-05 open)"
        },
        in_app: {
          available: true,
          live: true,
          label: "In-app notifications"
        },
        push: {
          available: false,
          live: false,
          label: "Planned — not implemented"
        },
        whatsapp: {
          available: false,
          live: false,
          label: "Planned official WhatsApp Business — not implemented"
        }
      }
    end
  end
end
