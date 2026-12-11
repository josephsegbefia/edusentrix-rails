# frozen_string_literal: true

module Communications
  # Email adapter port. Live provider selection remains O-05 / ExternalDispatch.
  class MailGateway
    class AdapterError < StandardError; end

    def self.transmit_for_delivery!(delivery, body:)
      new.transmit_for_delivery!(delivery, body: body)
    end

    def transmit_for_delivery!(delivery, body:)
      if Edusentrix::Runtime.external_dispatch_enabled?
        Edusentrix::ExternalDispatch.ensure_enabled!("email")
        raise AdapterError, "No live email provider configured — O-05 still open"
      end

      OutboundMailer.with(
        to: delivery.destination,
        subject: delivery.metadata["subject"].presence || "EduSentrix notification",
        body: body
      ).notice_email.deliver_now

      {
        status: "simulated",
        provider: "recorded_mailer",
        provider_message_id: nil,
        metadata: {
          "adapter" => "recorded_mailer",
          "external_dispatch" => false,
          "note" => "recorded_not_external_success"
        }
      }
    end
  end
end
