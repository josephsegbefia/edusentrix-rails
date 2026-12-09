# frozen_string_literal: true

module Workspace
  # Turbo-frame modal wizard responses for academic setup flows.
  module ModalRespondable
    extend ActiveSupport::Concern

    private

    def modal_flow?
      ActiveModel::Type::Boolean.new.cast(params[:modal]) || turbo_frame_request?
    end

    def render_wizard_frame(frame_id:, partial:, locals: {})
      render html: helpers.turbo_frame_tag(frame_id) {
        helpers.render(partial, **locals.merge(modal: true))
      }, layout: false
    end

    def redirect_wizard(path, **options)
      if modal_flow?
        redirect_to path, **options.merge(allow_other_host: false)
      else
        redirect_to path, **options
      end
    end
  end
end
