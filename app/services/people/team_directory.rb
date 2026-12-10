# frozen_string_literal: true

module People
  # Login memberships directory for Team & permissions (not StaffMember records).
  class TeamDirectory
    TABS = [
      { key: "all", label: "All", icon: "users" },
      { key: "active", label: "Active", icon: "user-check" },
      { key: "invited", label: "Invited", icon: "mail" },
      { key: "suspended", label: "Suspended", icon: "ban" },
      { key: "revoked", label: "Revoked", icon: "user-x" }
    ].freeze

    VIEWS = %w[cards table].freeze
    PER_PAGE = 24

    Row = Data.define(:membership, :role_labels, :scope_label)

    Stat = Data.define(:key, :label, :value, :hint, :icon, :accent)

    def initialize(scope:, organisation:, school: nil, params: {})
      @base = scope
      @organisation = organisation
      @school = school
      @params = normalize_params(params)
    end

    def tab
      key = @params[:tab].to_s
      TABS.any? { |tab| tab[:key] == key } ? key : "all"
    end

    def view
      VIEWS.include?(@params[:view].to_s) ? @params[:view].to_s : "cards"
    end

    def filters_open?
      ActiveModel::Type::Boolean.new.cast(@params[:filters]) || advanced_filters_active?
    end

    def page
      @params[:page].to_i.clamp(1, total_pages)
    end

    def q
      @params[:q].to_s.strip.presence
    end

    def scope_type
      value = @params[:scope_type].to_s
      Membership::SCOPE_TYPES.include?(value) ? value : nil
    end

    def pending_invitations_count
      pending_invitations_scope.count
    end

    def pending_invitations
      pending_invitations_scope.order(created_at: :desc).limit(8)
    end

    def stats
      [
        Stat.new("total", "Total Members", @base.count, "In your authorized context", "users", "violet"),
        Stat.new("active", "Active", @base.where(status: "active").count, "Operational access", "user-check", "teal"),
        Stat.new("invited", "Invited", @base.where(status: "invited").count, "Awaiting acceptance", "mail", "amber"),
        Stat.new("pending_invites", "Pending Invites", pending_invitations_count, "SMS invitations not yet accepted", "bell", "blue")
      ]
    end

    def total_count
      @total_count ||= filtered_scope.count
    end

    def total_pages
      [ (total_count + PER_PAGE - 1) / PER_PAGE, 1 ].max
    end

    def rows
      @rows ||= page_scope.map { |membership| present_row(membership) }
    end

    def active_filter_chips
      chips = []
      chips << { label: "Search: #{q}", clear: { q: nil } } if q.present?
      chips << { label: "Scope: #{scope_type.humanize}", clear: { scope_type: nil } } if scope_type.present?
      chips
    end

    def query_params(overrides = {})
      {
        tab: tab,
        view: view,
        q: q,
        scope_type: scope_type,
        filters: filters_open? ? "1" : nil,
        page: page
      }.merge(overrides).compact_blank
    end

    private

    def filtered_scope
      scope = @base
      scope = apply_tab(scope)
      scope = apply_search(scope) if q.present?
      scope = scope.where(scope_type: scope_type) if scope_type.present?
      scope
    end

    def apply_tab(scope)
      case tab
      when "active", "invited", "suspended", "revoked"
        scope.where(status: tab)
      else
        scope
      end
    end

    def apply_search(scope)
      term = "%#{q}%"
      scope.joins(:user).where(
        "users.display_name ILIKE :q OR users.primary_phone_e164 ILIKE :q OR users.primary_email ILIKE :q",
        q: term
      )
    end

    def page_scope
      filtered_scope.includes(:user, :role_assignments, :school, :campus)
        .order("users.display_name", "memberships.id")
        .offset((page - 1) * PER_PAGE)
        .limit(PER_PAGE)
    end

    def present_row(membership)
      labels = membership.role_assignments.map { |ra| Authorization::RoleCatalogue.label_for(ra.role_key) }
      scope_bits = [ membership.scope_type.humanize ]
      scope_bits << membership.school&.display_name if membership.school
      scope_bits << membership.campus&.display_name if membership.campus
      Row.new(membership, labels, scope_bits.compact_blank.join(" · "))
    end

    def pending_invitations_scope
      scope = Invitation.pending.where(organisation_id: @organisation.id).where("expires_at > ?", Time.current)
      scope = scope.where(school_id: [ nil, @school.id ]) if @school
      scope
    end

    def advanced_filters_active?
      scope_type.present?
    end

    def normalize_params(params)
      raw =
        if params.respond_to?(:permit)
          params.permit(:tab, :view, :q, :scope_type, :filters, :page).to_h
        else
          params.to_h
        end
      raw.with_indifferent_access
    end
  end
end
