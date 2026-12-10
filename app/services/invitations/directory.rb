# frozen_string_literal: true

module Invitations
  class Directory
    PER_PAGE = 24
    TABS = %w[all pending accepted expired revoked].freeze

    def initialize(scope:, params: {})
      @base = scope
      @params = (params.respond_to?(:permit) ? params.permit(:tab, :q, :page).to_h : params.to_h).with_indifferent_access
      @now = Time.current
    end

    def tab
      TABS.include?(@params[:tab]) ? @params[:tab] : "all"
    end

    def q
      @params[:q].to_s.strip.presence
    end

    def page
      @params[:page].to_i.clamp(1, total_pages)
    end

    def total_count
      @total_count ||= filtered_scope.count
    end

    def total_pages
      [ (total_count + PER_PAGE - 1) / PER_PAGE, 1 ].max
    end

    def rows
      @rows ||= filtered_scope.includes(:school, :campus).order(created_at: :desc, id: :desc).offset((page - 1) * PER_PAGE).limit(PER_PAGE).to_a
    end

    def stats
      [
        { label: "All invitations", value: @base.count, hint: "In your institutional context", icon: "mail", tone: :violet },
        { label: "Pending", value: status_scope(@base, "pending").count, hint: "Waiting to be accepted", icon: "clock", tone: :amber },
        { label: "Accepted", value: @base.where(status: "accepted").count, hint: "Teammates who have joined", icon: "user-check", tone: :cyan },
        { label: "Expired", value: status_scope(@base, "expired").count, hint: "Past their acceptance date", icon: "calendar-range", tone: :slate }
      ]
    end

    def query_params(overrides = {})
      { tab: tab, q: q, page: page }.merge(overrides).compact_blank
    end

    private

    def filtered_scope
      scope = status_scope(@base, tab)
      return scope unless q

      role_keys = Authorization::RoleCatalogue.all.select { |role| role.name.downcase.include?(q.downcase) }.map(&:key)
      term = "%#{Invitation.sanitize_sql_like(q)}%"
      scope.where("destination_e164 ILIKE :term OR role_key ILIKE :term OR role_key IN (:roles)", term: term, roles: role_keys.presence || [ "" ])
    end

    def status_scope(scope, status)
      case status
      when "pending" then scope.where(status: "pending").where("expires_at > ?", @now)
      when "expired" then scope.where("status = 'expired' OR (status = 'pending' AND expires_at <= ?)", @now)
      when "accepted", "revoked" then scope.where(status: status)
      else scope
      end
    end
  end
end
