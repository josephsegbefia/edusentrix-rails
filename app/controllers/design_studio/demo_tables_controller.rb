# frozen_string_literal: true

module DesignStudio
  class DemoTablesController < BaseController
    STUDENTS = [
      { id: "stu-001", name: "Ama Mensah", grade: "JHS 2", status: "Active", balance: 150.0 },
      { id: "stu-002", name: "Kwame Boateng", grade: "SHS 1", status: "Active", balance: 0.0 },
      { id: "stu-003", name: "Esi Owusu", grade: "JHS 3", status: "Leave", balance: 75.5 },
      { id: "stu-004", name: "Kofi Adjei", grade: "Primary 6", status: "Active", balance: 220.0 },
      { id: "stu-005", name: "Abena Tetteh", grade: "SHS 2", status: "Active", balance: 45.25 },
      { id: "stu-006", name: "Yaw Darko", grade: "JHS 1", status: "Suspended", balance: 300.0 },
      { id: "stu-007", name: "Gifty Asante", grade: "SHS 3", status: "Active", balance: 12.0 },
      { id: "stu-008", name: "Nana Akoto", grade: "JHS 2", status: "Active", balance: 88.0 },
      { id: "stu-009", name: "Maame Safo", grade: "Primary 5", status: "Active", balance: 0.0 },
      { id: "stu-010", name: "Paa Kwesi", grade: "SHS 1", status: "Leave", balance: 19.75 },
      { id: "stu-011", name: "Adwoa Nimoh", grade: "JHS 3", status: "Active", balance: 64.0 },
      { id: "stu-012", name: "Kojo Annan", grade: "SHS 2", status: "Active", balance: 102.5 }
    ].freeze

    PER_PAGE_DEFAULT = 5

    def show
      @columns = table_columns
      @search_query = params[:q].to_s.strip.presence
      @sort_key = params[:sort].present? ? params[:sort].to_sym : nil
      @sort_dir = params[:dir] == "desc" ? :desc : :asc
      @filters = { grade: params[:grade].presence }.compact.stringify_keys
      @url = design_studio_demo_table_path
      @rows, @pagination = paginated_rows
    end

    private

    def table_columns
      [
        { key: :name, label: "Student", sortable: true },
        { key: :grade, label: "Grade", sortable: true },
        { key: :status, label: "Status", sortable: true },
        { key: :balance, label: "Balance (₵)", sortable: true, align: :end, numeric: true }
      ]
    end

    def paginated_rows
      rows = STUDENTS.map(&:dup)
      rows.select! { |row| row[:status] == params[:status] } if params[:status].present?
      rows.select! { |row| row[:grade] == params[:grade] } if params[:grade].present?

      if @search_query.present?
        needle = @search_query.downcase
        rows.select! { |row| row[:name].downcase.include?(needle) || row[:id].downcase.include?(needle) }
      end

      if @sort_key && rows.first&.key?(@sort_key)
        rows.sort_by! { |row| row[@sort_key] }
        rows.reverse! if @sort_dir == :desc
      end

      per_page = (params[:per_page] || PER_PAGE_DEFAULT).to_i.clamp(1, 25)
      page = [params[:page].to_i, 1].max
      total = rows.length
      slice = rows.slice((page - 1) * per_page, per_page) || []

      [slice, { page: page, per_page: per_page, total: total }]
    end
  end
end