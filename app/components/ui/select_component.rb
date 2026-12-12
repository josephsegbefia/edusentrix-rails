# frozen_string_literal: true

module Ui
  class SelectComponent < ApplicationComponent
    def initialize(
      name:,
      id: nil,
      label: nil,
      hint: nil,
      error: nil,
      placeholder: "Select…",
      options: [],
      value: nil,
      multiple: false,
      searchable: false,
      clearable: true,
      disabled: false,
      required: false,
      readonly: false,
      max_selected: nil,
      async_url: nil,
      dependent_of: nil,
      variant: :default,
      bare: false,
      match_width: nil,
      native_html: {},
      **html
    )
      @name = field_name(name, multiple: multiple)
      @id = id || name.to_s.gsub(/[\[\]]+/, "_").gsub(/_+\z/, "")
      @label = label
      @hint = hint
      @error = error
      @placeholder = placeholder
      @options = normalize_options(options)
      @value = normalize_value(value, multiple: multiple)
      @multiple = multiple
      @searchable = searchable
      @clearable = clearable && !readonly
      @disabled = disabled
      @required = required
      @readonly = readonly
      @max_selected = max_selected
      @async_url = async_url
      @dependent_of = dependent_of
      @variant = variant.to_sym
      @bare = bare
      @match_width = match_width.nil? ? (@variant != :compact) : match_width
      @native_html = native_html.to_h.deep_symbolize_keys
      @html = html
    end

    def call
      body = safe_join([
        (@label ? render(Ui::LabelComponent.new(text: @label, for_id: trigger_id, required: @required)) : nil),
        select_root,
        (@hint ? render(Ui::FieldHintComponent.new(text: @hint, id: "#{@id}-hint")) : nil),
        (@error.present? || !@bare ? render(Ui::FieldErrorComponent.new(text: @error, id: "#{@id}-error")) : nil)
      ].compact)

      return body if @bare

      content_tag(:div, class: token_list("es-field", { "is-invalid" => @error.present? }, @html.delete(:class))) { body }
    end

    private

    def select_root
      content_tag(
        :div,
        class: token_list("es-select", "es-select--#{@variant}", (@html.delete(:class) if @bare)),
        data: stimulus_data
      ) do
        safe_join([
          native_select,
          trigger_button,
          dropdown_panel
        ])
      end
    end

    def stimulus_data
      data = {
        controller: "select",
        select_multiple_value: @multiple,
        select_searchable_value: @searchable,
        select_clearable_value: @clearable,
        select_readonly_value: @readonly,
        select_placeholder_value: @placeholder,
        select_match_width_value: @match_width
      }
      data[:select_url_value] = @async_url if @async_url.present?
      data[:select_parent_value] = @dependent_of if @dependent_of.present?
      data[:select_max_selected_value] = @max_selected if @max_selected.present?
      data
    end

    def native_select
      native_data = { select_target: "native" }.merge(@native_html[:data] || {})
      attrs = @native_html.except(:data, :class)
      tag.select(
        safe_join(native_options),
        name: @name,
        id: "#{@id}-native",
        multiple: (@multiple || nil),
        disabled: @disabled,
        required: (@required && !@multiple || nil),
        class: token_list("es-sr-only", @native_html[:class]),
        tabindex: "-1",
        "aria-hidden": "true",
        data: native_data,
        **attrs
      )
    end

    def native_options
      if @multiple
        @options.map { |opt| native_option_tag(opt) }
      else
        opts = [tag.option(@placeholder, value: "", disabled: @required)]
        opts.concat(@options.map { |opt| native_option_tag(opt) })
      end
    end

    def native_option_tag(opt)
      tag.option(
        opt[:label],
        value: opt[:value],
        selected: selected?(opt[:value]),
        disabled: opt[:disabled]
      )
    end

    # Trigger is a DIV (not a <button>) so clear/tag-remove buttons stay valid nested controls.
    def trigger_button
      content_tag(
        :div,
        id: trigger_id,
        class: token_list("es-select__trigger", { "is-disabled" => @disabled }),
        role: (@searchable ? "combobox" : "button"),
        tabindex: (@disabled ? "-1" : "0"),
        "aria-disabled": (@disabled || nil),
        "aria-haspopup": "listbox",
        "aria-expanded": "false",
        "aria-controls": panel_id,
        "aria-invalid": (@error.present? || nil),
        "aria-describedby": described_by,
        "aria-autocomplete": (@searchable ? "list" : nil),
        "aria-readonly": (@readonly || nil),
        data: {
          select_target: "trigger",
          action: "click->select#toggle keydown->select#onTriggerKeydown"
        }
      ) do
        safe_join([
          content_tag(:div, class: "es-select__main") do
            safe_join([
              (@multiple ? content_tag(:div, "", class: "es-select__tags", data: { select_target: "tags" }) : nil),
              content_tag(
                :span,
                display_label,
                class: token_list("es-select__value", { "is-placeholder" => display_placeholder?, "es-sr-only" => (@multiple && @value.any?) }),
                data: { select_target: "value" }
              )
            ].compact)
          end,
          content_tag(:div, class: "es-select__actions") do
            safe_join([
              (@clearable && !@disabled ? clear_button : nil),
              content_tag(
                :span,
                render(Ui::IconComponent.new(name: "chevron-down", size: :sm)),
                class: "es-select__chevron",
                "aria-hidden": true
              )
            ].compact)
          end
        ])
      end
    end

    def clear_button
      tag.button(
        type: "button",
        class: "es-select__clear",
        tabindex: "-1",
        hidden: @value.blank?,
        "aria-label": "Clear selection",
        data: { select_target: "clear", action: "click->select#clear:stop" }
      ) do
        render(Ui::IconComponent.new(name: "x", size: :sm))
      end
    end

    def dropdown_panel
      content_tag(
        :div,
        id: panel_id,
        class: "es-select__panel",
        role: "listbox",
        hidden: true,
        tabindex: "-1",
        "aria-multiselectable": (@multiple ? "true" : nil),
        "aria-labelledby": trigger_id,
        data: {
          select_target: "panel",
          action: "keydown->select#onPanelKeydown"
        }
      ) do
        safe_join([
          (@searchable ? search_shell : nil),
          status_region,
          content_tag(:div, listbox_options, class: "es-select__list", data: { select_target: "list" })
        ].compact)
      end
    end

    def search_shell
      content_tag(:div, class: "es-select__search-shell") do
        search_field
      end
    end

    def search_field
      tag.input(
        type: "search",
        class: token_list("es-input", "es-select__search"),
        placeholder: "Search…",
        "aria-label": "Search options",
        autocomplete: "off",
        "aria-controls": panel_id,
        data: {
          select_target: "search",
          action: "input->select#onSearchInput keydown->select#onSearchKeydown"
        }
      )
    end

    def status_region
      content_tag(
        :div,
        "",
        class: "es-select__status es-sr-only",
        role: "status",
        aria_live: "polite",
        data: { select_target: "status" }
      )
    end

    def listbox_options
      safe_join(grouped_options.flat_map { |group, opts| option_group_markup(group, opts) })
    end

    def grouped_options
      @options.group_by { |opt| opt[:group] }
    end

    def option_group_markup(group, opts)
      parts = []
      parts << content_tag(:div, group, class: "es-select__group-label", role: "presentation") if group.present?
      opts.each_with_index do |opt, idx|
        parts << option_row(opt, idx)
      end
      parts
    end

    def option_row(opt, idx)
      option_id = "#{@id}-opt-#{idx}-#{opt[:value].to_s.parameterize.presence || idx}"
      content_tag(
        :div,
        class: "es-select__option",
        id: option_id,
        role: "option",
        tabindex: "-1",
        "aria-selected": (selected?(opt[:value]) ? "true" : "false"),
        "aria-disabled": (opt[:disabled] ? "true" : nil),
        data: option_data(opt)
      ) do
        safe_join([
          (opt[:icon] ? content_tag(:span, render(Ui::IconComponent.new(name: opt[:icon], size: :sm)), class: "es-select__option-icon", "aria-hidden": true) : nil),
          content_tag(:span, class: "es-select__option-text") do
            safe_join([
              content_tag(:span, opt[:label], class: "es-select__option-label"),
              option_description(opt[:description])
            ].compact)
          end,
          content_tag(
            :span,
            render(Ui::IconComponent.new(name: "check", size: :sm)),
            class: "es-select__option-check",
            "aria-hidden": true,
            hidden: !selected?(opt[:value])
          )
        ].compact)
      end
    end

    def option_data(opt)
      data = {
        select_target: "option",
        value: opt[:value],
        label: opt[:label],
        action: "click->select#chooseOption"
      }
      data[:trigger_label] = opt[:trigger_label] if opt[:trigger_label].present?
      data[:disabled] = true if opt[:disabled]
      data
    end

    def option_description(text)
      return nil if text.blank?

      content_tag(:span, text, class: "es-select__option-desc")
    end

    def trigger_id
      "#{@id}-trigger"
    end

    def panel_id
      "#{@id}-panel"
    end

    def described_by
      ids = []
      ids << "#{@id}-hint" if @hint
      ids << "#{@id}-error" if @error.present?
      ids.join(" ").presence
    end

    def selected?(val)
      @value.include?(val.to_s)
    end

    def display_placeholder?
      @value.empty?
    end

    def display_label
      return @placeholder if @value.empty?

      if @multiple
        @placeholder
      else
        opt = selected_option
        opt&.dig(:trigger_label).presence || opt&.dig(:label) || @value.first || @placeholder
      end
    end

    def selected_option
      @options.find { |opt| opt[:value].to_s == @value.first }
    end

    def field_name(name, multiple:)
      return name unless multiple

      name.to_s.end_with?("[]") ? name : "#{name}[]"
    end

    def normalize_value(value, multiple:)
      vals =
        case value
        when nil then []
        when Array then value
        else [value]
        end
      vals.map(&:to_s).reject(&:blank?).then { |v| multiple ? v : v.take(1) }
    end

    def normalize_options(options)
      options.map do |opt|
        if opt.is_a?(Hash)
          {
            value: opt[:value] || opt["value"],
            label: (opt[:label] || opt["label"] || opt[:value] || opt["value"]).to_s,
            trigger_label: opt[:trigger_label] || opt["trigger_label"],
            description: opt[:description] || opt["description"],
            icon: opt[:icon] || opt["icon"],
            disabled: opt[:disabled] || opt["disabled"],
            group: opt[:group] || opt["group"]
          }
        else
          { value: opt, label: opt.to_s, trigger_label: nil, description: nil, icon: nil, disabled: false, group: nil }
        end
      end
    end
  end
end
