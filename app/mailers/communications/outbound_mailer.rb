# frozen_string_literal: true

module Communications
  class OutboundMailer < ApplicationMailer
    def notice_email
      @body = params[:body]
      mail(to: params[:to], subject: params[:subject]) do |format|
        format.text { render plain: @body.to_s }
        format.html { render html: helpers.simple_format(@body.to_s).html_safe }
      end
    end
  end
end
