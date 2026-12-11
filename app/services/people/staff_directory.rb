# frozen_string_literal: true

require "set"

module People
  # School-scoped teachers & staff directory — V1 Teachers UX on V2 StaffMember.
  # Employment statuses are active/inactive/archived only. Homeroom is a filter, not a status.
  class StaffDirectory
    TABS = [
      { key: "all", label: "All", icon: "users" },
      { key: "active", label: "Active", icon: "user-check" },
      { key: "inactive", label: "Inactive", icon: "user-x" },
      { key: "archived", label: "Archived", icon: "ban" },
      { key: "homeroom", label: "Homeroom", icon: "school" }
    ].freeze

    VIEWS = %w[cards table].freeze
    PER_PAGE = 24

    Row = Data.define(
      :staff,
      :subject_names,
      :homeroom_names,
      :invite_state,
      :subject_count
    )

    Stat = Data.define(:key, :label, :value, :hint, :icon, :accent)

    def initialize(school:, organisation:, params: {}, relation: nil)
      @school = school
      @organisation = organisation
      @params = normalize_params(params)
      @relation = relation
      @subject_map = nil
      @homeroom_map = nil
      @pending_phones = nil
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

    def category
      value = @params[:category].to_s
      StaffMember::CATEGORIES.include?(value) ? value : nil
    end

    def campus_id
      @params[:campus_id].presence
    end

    def stats
      base = base_scope
      total = base.where.not(employment_status: "archived").count
      active = base.where(employment_status: "active").count
      inactive = base.where(employment_status: "inactive").count
      homeroom = base.joins(:class_sections_as_teacher).distinct.count
      [
        Stat.new("total", "Total Staff", total, "Non-archived records", "users", "violet"),
        Stat.new("active", "Active", active, percent_hint(active, total), "user-check", "teal"),
        Stat.new("inactive", "Inactive", inactive, percent_hint(inactive, total), "user-x", "amber"),
        Stat.new("homeroom", "Homeroom", homeroom, percent_hint(homeroom, total), "school", "blue")
      ]
    end

    def total_count
      @total_count ||= filtered_scope.count
    end

    def total_pages
      [ (total_count + PER_PAGE - 1) / PER_PAGE, 1 ].max
    end

    def rows
      @rows ||= page_scope.map { |staff| present_row(staff) }
    end

    def active_filter_chips
      chips = []
      chips << { label: "Search: #{q}", clear: { q: nil } } if q.present?
      chips << { label: "Category: #{category.humanize}", clear: { category: nil } } if category.present?
      if campus_id.present?
        name = @school.campuses.find_by(id: campus_id)&.display_name || "Campus"
        chips << { label: "Campus: #{name}", clear: { campus_id: nil } }
      end
      chips
    end

    def export_relation
      filtered_scope.includes(:campus).order(:display_name)
    end

    def query_params(overrides = {})
      {
        tab: tab,
        view: view,
        q: q,
        category: category,
        campus_id: campus_id,
        filters: filters_open? ? "1" : nil,
        page: page
      }.merge(overrides).compact_blank
    end

    def row_for(staff)
      present_row(staff)
    end

    private

    def base_scope
      @relation || StaffMember.where(organisation_id: @organisation.id, school_id: @school.id)
    end

    def filtered_scope
      scope = base_scope
      scope = apply_tab(scope)
      scope = apply_search(scope) if q.present?
      scope = scope.where(staff_category: category) if category.present?
      scope = scope.where(campus_id: campus_id) if campus_id.present?
      scope
    end

    def apply_tab(scope)
      case tab
      when "active"
        scope.where(employment_status: "active")
      when "inactive"
        scope.where(employment_status: "inactive")
      when "archived"
        scope.where(employment_status: "archived")
      when "homeroom"
        scope.joins(:class_sections_as_teacher).distinct
      else
        scope.where.not(employment_status: "archived")
      end
    end

    def apply_search(scope)
      term = "%#{q.downcase}%"
      scope.where(
        "LOWER(staff_members.display_name) LIKE :q OR LOWER(COALESCE(staff_members.given_name, '')) LIKE :q OR LOWER(COALESCE(staff_members.family_name, '')) LIKE :q OR LOWER(COALESCE(staff_members.employee_code, '')) LIKE :q OR LOWER(COALESCE(staff_members.contact_email, '')) LIKE :q OR COALESCE(staff_members.contact_phone_e164, '') LIKE :q",
        q: term
      )
    end

    def page_scope
      filtered_scope.includes(:campus).order(:display_name, :id).offset((page - 1) * PER_PAGE).limit(PER_PAGE)
    end

    def present_row(staff)
      subjects = subject_map[staff.id] || []
      Row.new(
        staff,
        subjects,
        homeroom_map[staff.id] || [],
        invite_state_for(staff),
        subjects.size
      )
    end

    def subject_map
      @subject_map ||= begin
        TeachingAssignment.active
          .where(school_id: @school.id)
          .where.not(subject_id: nil)
          .includes(:subject)
          .group_by(&:staff_member_id)
          .transform_values { |rows| rows.map { |row| row.subject&.name }.compact.uniq.sort }
      end
    end

    def homeroom_map
      @homeroom_map ||= ClassSection.active
        .where(school_id: @school.id)
        .where.not(class_teacher_staff_member_id: nil)
        .group_by(&:class_teacher_staff_member_id)
        .transform_values { |rows| rows.map(&:name).uniq.sort }
    end

    def invite_state_for(staff)
      return "linked" if staff.user_id.present?
      return "invite_pending" if staff.contact_phone_e164.present? && pending_phones.include?(staff.contact_phone_e164)
      return "no_login" if staff.contact_phone_e164.blank?

      "not_invited"
    end

    def pending_phones
      @pending_phones ||= Invitation.pending
        .where(organisation_id: @organisation.id, school_id: @school.id)
        .where("expires_at > ?", Time.current)
        .pluck(:destination_e164)
        .to_set
    end

    def percent_hint(part, total)
      return "0% of total" if total.zero?

      "#{(part * 100.0 / total).round}% of total"
    end

    def advanced_filters_active?
      category.present? || campus_id.present?
    end

    def normalize_params(params)
      raw =
        if params.respond_to?(:permit)
          params.permit(:tab, :view, :q, :category, :campus_id, :filters, :page).to_h
        else
          params.to_h
        end
      raw.with_indifferent_access
    end
  end
end
