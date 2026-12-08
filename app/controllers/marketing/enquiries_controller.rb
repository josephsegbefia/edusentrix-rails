# frozen_string_literal: true

module Marketing
  class EnquiriesController < ApplicationController
    layout "marketing"

    RATE_LIMIT = 8
    RATE_WINDOW = 1.hour
    CONFIRM_KEY = :marketing_enquiry_confirmed

    def create
      # Honeypot: silent soft landing — do not issue a real receipt confirmation.
      if honeypot_filled?
        redirect_to root_path
        return
      end

      unless within_rate_limit?
        @enquiry = MarketingEnquiry.new(enquiry_params)
        flash.now[:alert] = "Too many enquiries from this connection. Please try again later."
        render template_for_kind, status: :too_many_requests
        return
      end

      @enquiry = MarketingEnquiry.new(enquiry_params)
      @enquiry.source_path = request.referer.to_s.truncate(255)
      @enquiry.user_agent = request.user_agent.to_s.truncate(255)
      @enquiry.ip_digest = Digest::SHA256.hexdigest("#{request.remote_ip}:#{Rails.application.secret_key_base}")[0, 32]

      if @enquiry.save
        increment_rate_limit!
        session[CONFIRM_KEY] = {
          "kind" => @enquiry.kind,
          "at" => Time.current.to_i,
          "id" => @enquiry.id
        }
        redirect_to thank_you_path(kind: @enquiry.kind)
      else
        render template_for_kind, status: :unprocessable_entity
      end
    end

    def thank_you
      confirmed = session.delete(CONFIRM_KEY)
      if confirmed.is_a?(Hash) && confirmed["id"].present?
        @confirmed = true
        @kind = MarketingEnquiry::KINDS.include?(confirmed["kind"]) ? confirmed["kind"] : safe_kind
        response.headers["X-Robots-Tag"] = "noindex, nofollow"
      else
        @confirmed = false
        @kind = safe_kind
        flash.now[:alert] = "No enquiry was submitted from this browser session."
      end
    end

    private

    def enquiry_params
      params.require(:marketing_enquiry).permit(
        :kind, :full_name, :organisation_name, :country, :contact,
        :solution_interest, :product_interest
      )
    end

    def honeypot_filled?
      params.dig(:marketing_enquiry, :website).present?
    end

    def safe_kind
      kind = params[:kind].presence || params.dig(:marketing_enquiry, :kind)
      MarketingEnquiry::KINDS.include?(kind) ? kind : "early_access"
    end

    def template_for_kind
      safe_kind == "demo" ? "marketing/pages/request_demo" : "marketing/pages/get_started"
    end

    def rate_key
      "marketing_enquiry:#{Digest::SHA256.hexdigest(request.remote_ip.to_s)[0, 24]}"
    end

    # Cache-based limiter: best-effort for local/dev. Concurrent requests can race.
    # Not a complete production anti-abuse system.
    def within_rate_limit?
      count = Rails.cache.read(rate_key).to_i
      count < RATE_LIMIT
    end

    def increment_rate_limit!
      key = rate_key
      if Rails.cache.respond_to?(:increment)
        begin
          Rails.cache.increment(key, 1, expires_in: RATE_WINDOW, initial: 1)
          return
        rescue NotImplementedError, ArgumentError
          # Fall through to read/write for stores that do not support increment.
        end
      end
      count = Rails.cache.read(key).to_i + 1
      Rails.cache.write(key, count, expires_in: RATE_WINDOW)
    end
  end
end
