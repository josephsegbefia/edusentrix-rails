# frozen_string_literal: true

module Ui
  class DataTableComponent < ApplicationComponent
    def initialize(
      columns:,
      rows:,
      row_id_key: :id,
      selectable: false,
      selection_scope: :page,
      sort_key: nil,
      sort_dir: nil,
      search_query: nil,
      filters: {},
      pagination: nil,
      bulk_actions: [],
      empty_title: "No results",
      loading: false,
      error: nil,
      sticky_header: true,
      url: nil,
      id: nil,
      search_param: :q,
      **html
    )
      @columns = normalize_columns(columns)
      @rows = rows.map { |row| row.is_a?(Hash) ? row.with_indifferent_access : row }
      @row_id_key = row_id_key.to_sym
      @selectable = selectable
      @selection_scope = selection_scope.to_sym
      @sort_key = sort_key&.to_sym
      @sort_dir = sort_dir&.to_sym
      @search_query = search_query
      @filters = filters.is_a?(Hash) ? filters.stringify_keys : {}
      @pagination = pagination.is_a?(Hash) ? pagination.with_indifferent_access : nil
      @bulk_actions = Array(bulk_actions)
      @empty_title = empty_title
      @loading = loading
      @error = error
      @sticky_header = sticky_header
      @url = url
      @id = id || "datatable-#{object_id.abs}"
      @search_param = search_param
      @html = html
    end

    def call
      content_tag(
        :div,
        class: token_list("es-datatable-root", @html.delete(:class)),
        id: @id,
        data: {
          controller: "data-table",
          data_table_selection_scope_value: (@selectable ? @selection_scope : :none),
          data_table_turbo_frame_value: (@url.present? ? frame_id : nil)
        }.compact,
        **@html
      ) do
        safe_join([toolbar, bulk_bar, body_section, pagination_bar].compact)
      end
    end

    private

    def frame_id
      "#{@id}-frame"
    end

    def toolbar
      content_tag(:div, class: "es-datatable__toolbar", role: "toolbar", "aria-label": "Table controls") do
        safe_join([
          search_form,
          column_visibility_menu,
          (page_selection_note if @selectable && @selection_scope == :page)
        ].compact)
      end
    end

    def search_form
      return nil unless @url.present?

      form_with(url: @url, method: :get, class: "es-datatable__search-form", data: { turbo_frame: frame_id }) do
        safe_join([
          render(
            Ui::SearchFieldComponent.new(
              name: @search_param,
              value: @search_query,
              placeholder: "Search table…"
            )
          ),
          *@filters.map { |key, value| tag.input(type: "hidden", name: key, value: value) },
          (@sort_key ? tag.input(type: "hidden", name: "sort", value: @sort_key) : nil),
          (@sort_dir ? tag.input(type: "hidden", name: "dir", value: @sort_dir) : nil),
          (@pagination ? tag.input(type: "hidden", name: "per_page", value: @pagination[:per_page]) : nil),
          tag.button("Search", type: "submit", class: "es-btn es-btn--secondary es-btn--sm es-sr-only")
        ].compact)
      end
    end

    def column_visibility_menu
      content_tag(:details, class: "es-datatable__columns-menu") do
        safe_join([
          content_tag(:summary, "Columns", class: "es-btn es-btn--ghost es-btn--sm"),
          content_tag(:div, class: "es-datatable__columns-panel", data: { action: "click->data-table#stopPropagation" }) do
            safe_join(
              @columns.map do |col|
                tag.label(class: "es-check") do
                  safe_join([
                    tag.input(
                      type: "checkbox",
                      checked: col[:visible] != false,
                      data: {
                        data_table_target: "columnToggle",
                        column_key: col[:key],
                        action: "change->data-table#toggleColumn"
                      }
                    ),
                    content_tag(:span, col[:label], class: "es-check__label")
                  ])
                end
              end
            )
          end
        ])
      end
    end

    def page_selection_note
      content_tag(
        :p,
        "Selecting rows applies to this page only — not the entire dataset.",
        class: "es-datatable__selection-note",
        id: "#{@id}-selection-note"
      )
    end

    def bulk_bar
      return nil unless @selectable && @bulk_actions.any?

      content_tag(:div, class: "es-datatable__bulk", hidden: true, data: { data_table_target: "bulkBar" }) do
        safe_join([
          content_tag(:span, class: "es-datatable__bulk-count") do
            safe_join([
              content_tag(:span, "0", data: { data_table_target: "selectedCount" }),
              " selected on this page"
            ])
          end,
          content_tag(:div, class: "es-datatable__bulk-actions") do
            safe_join(
              @bulk_actions.map do |action|
                tag.button(
                  action[:label] || action["label"],
                  type: "button",
                  class: token_list("es-btn es-btn--secondary es-btn--sm", action[:class]),
                  data: { action: "data-table#runBulkAction", bulk_action: action[:key] || action["key"] },
                  disabled: action[:disabled]
                )
              end
            )
          end
        ])
      end
    end

    def body_section
      inner = safe_join([error_banner, loading_state, table_content].compact)

      if @url.present?
        helpers.turbo_frame_tag(frame_id) { inner }
      else
        inner
      end
    end

    def error_banner
      return nil if @error.blank?

      render(Ui::AlertComponent.new(tone: :danger, title: "Could not load table")) { @error }
    end

    def loading_state
      return nil unless @loading

      content_tag(:div, class: "es-datatable__loading", "aria-busy": "true") do
        render(Ui::SpinnerComponent.new(label: "Loading table"))
      end
    end

    def table_content
      return empty_state if @rows.empty? && !@loading

      content_tag(:div, class: "es-datatable-wrap") do
        content_tag(:table, class: token_list("es-datatable", { "es-datatable--sticky" => @sticky_header })) do
          safe_join([table_head, table_body])
        end
      end
    end

    def empty_state
      render(Ui::EmptyStateComponent.new(title: @empty_title, icon: "box"))
    end

    def table_head
      content_tag(:thead) do
        content_tag(:tr) do
          safe_join([
            (selection_header if @selectable),
            *@columns.map { |col| column_header(col) }
          ].compact)
        end
      end
    end

    def selection_header
      content_tag(:th, scope: "col", class: "es-datatable__select-col") do
        tag.input(
          type: "checkbox",
          "aria-label": "Select all rows on this page",
          "aria-describedby": (@selection_scope == :page ? "#{@id}-selection-note" : nil),
          data: {
            data_table_target: "selectAll",
            action: "change->data-table#toggleSelectAll"
          }
        )
      end
    end

    def column_header(col)
      align = col[:align] || :start
      content_tag(
        :th,
        scope: "col",
        class: token_list(cell_align_class(align), "es-datatable__col", { "es-datatable__col--hidden" => col[:visible] == false }),
        hidden: col[:visible] == false,
        data: { data_table_target: "column", column_key: col[:key] }
      ) do
        if col[:sortable] && @url.present?
          sort_link(col)
        else
          col[:label]
        end
      end
    end

    def sort_link(col)
      next_dir = (@sort_key == col[:key] && @sort_dir == :asc) ? :desc : :asc
      active = @sort_key == col[:key]
      label = safe_join([
        col[:label],
        content_tag(:span, sort_icon(active, @sort_dir), class: "es-datatable__sort-icon", "aria-hidden": true)
      ])

      link_to(
        label,
        sort_url(col[:key], next_dir),
        class: token_list("es-datatable__sort", { "is-active" => active }),
        data: { turbo_frame: (@url.present? ? frame_id : nil) },
        "aria-sort": (active ? (@sort_dir == :asc ? "ascending" : "descending") : "none")
      )
    end

    def sort_icon(active, dir)
      return "↕" unless active

      dir == :asc ? "↑" : "↓"
    end

    def sort_url(key, dir)
      params = request_query_params.merge(
        "sort" => key,
        "dir" => dir,
        @search_param.to_s => @search_query,
        **@filters
      )
      params["page"] = 1 if @pagination
      query = params.compact_blank.to_query
      query.present? ? "#{@url}?#{query}" : @url
    end

    def request_query_params
      return {} unless helpers.respond_to?(:request) && helpers.request.present?

      helpers.request.query_parameters.except("sort", "dir", "page", @search_param.to_s)
    end

    def table_body
      content_tag(:tbody) do
        safe_join(@rows.map { |row| table_row(row) })
      end
    end

    def table_row(row)
      row_id = row_value(row, @row_id_key)
      content_tag(:tr, data: { row_id: row_id }) do
        safe_join([
          (selection_cell(row_id) if @selectable),
          *@columns.map { |col| table_cell(row, col) }
        ].compact)
      end
    end

    def selection_cell(row_id)
      content_tag(:td, class: "es-datatable__select-col") do
        tag.input(
          type: "checkbox",
          name: "row_ids[]",
          value: row_id,
          "aria-label": "Select row #{row_id}",
          data: {
            data_table_target: "rowSelect",
            action: "change->data-table#toggleRow"
          }
        )
      end
    end

    def table_cell(row, col)
      value = row_value(row, col[:key])
      display = format_cell(value, col)
      align = col[:align] || :start
      content_tag(
        :td,
        display,
        class: token_list(cell_align_class(align), { "es-datatable__numeric" => col[:numeric] }),
        hidden: col[:visible] == false,
        data: { data_table_target: "column", column_key: col[:key] }
      )
    end

    def format_cell(value, col)
      return "—" if value.nil?

      if col[:numeric]
        helpers.number_with_delimiter(value)
      else
        value.to_s
      end
    end

    def row_value(row, key)
      row[key] || row[key.to_s]
    end

    def cell_align_class(align)
      case align.to_sym
      when :end then "es-datatable__cell--end"
      when :center then "es-datatable__cell--center"
      else "es-datatable__cell--start"
      end
    end

    def pagination_bar
      return nil unless @pagination && @url.present?

      page = @pagination[:page].to_i
      per_page = @pagination[:per_page].to_i
      total = @pagination[:total].to_i
      return nil if per_page <= 0 || total <= 0

      total_pages = (total.to_f / per_page).ceil
      from = [(page - 1) * per_page + 1, total].min
      to = [page * per_page, total].min

      content_tag(:nav, class: "es-datatable__pagination", "aria-label": "Table pagination") do
        safe_join([
          content_tag(:span, class: "es-datatable__pagination-summary") do
            "Showing #{from}–#{to} of #{total}"
          end,
          content_tag(:div, class: "es-datatable__pagination-links") do
            safe_join([
              pagination_link("Previous", page - 1, disabled: page <= 1),
              content_tag(:span, "Page #{page} of #{total_pages}", class: "es-datatable__pagination-current"),
              pagination_link("Next", page + 1, disabled: page >= total_pages)
            ])
          end
        ])
      end
    end

    def pagination_link(label, target_page, disabled:)
      if disabled
        tag.span(label, class: "es-datatable__pagination-link is-disabled", "aria-disabled": "true")
      else
        link_to(
          label,
          page_url(target_page),
          class: "es-datatable__pagination-link",
          data: { turbo_frame: frame_id }
        )
      end
    end

    def page_url(page)
      params = request_query_params.merge(
        "page" => page,
        "sort" => @sort_key,
        "dir" => @sort_dir,
        @search_param.to_s => @search_query,
        **@filters
      )
      params["per_page"] = @pagination[:per_page] if @pagination
      "#{@url}?#{params.compact_blank.to_query}"
    end

    def normalize_columns(columns)
      Array(columns).map do |col|
        c = col.is_a?(Hash) ? col.with_indifferent_access : {}
        {
          key: (c[:key] || c["key"]).to_sym,
          label: (c[:label] || c["key"]).to_s,
          sortable: c[:sortable] == true || c["sortable"] == true,
          align: (c[:align] || c["align"] || :start).to_sym,
          numeric: c[:numeric] == true || c["numeric"] == true,
          visible: c.fetch(:visible, c.fetch("visible", true))
        }
      end
    end
  end
end