# frozen_string_literal: true

module Ui
  class FileUploaderComponent < ApplicationComponent
    def initialize(
      name: "files",
      id: nil,
      label: nil,
      hint: nil,
      error: nil,
      multiple: true,
      accept: nil,
      max_size_mb: 10,
      max_files: 5,
      disabled: false,
      **html
    )
      @name = name
      @id = id || name.to_s.gsub(/[\[\]]+/, "_").gsub(/_+\z/, "")
      @label = label || "Upload files"
      @hint = hint
      @error = error
      @multiple = multiple
      @accept = accept
      @max_size_mb = max_size_mb.to_i
      @max_files = max_files.to_i
      @disabled = disabled
      @html = html
    end

    def call
      content_tag(:div, class: token_list("es-field", { "is-invalid" => @error.present? }, @html.delete(:class))) do
        safe_join([
          (@label ? content_tag(:span, @label, class: "es-label", id: "#{@id}-label") : nil),
          uploader_root,
          (@hint ? render(Ui::FieldHintComponent.new(text: @hint, id: "#{@id}-hint")) : nil),
          render(Ui::FieldErrorComponent.new(text: @error, id: "#{@id}-error"))
        ].compact)
      end
    end

    private

    def uploader_root
      content_tag(:div, class: "es-uploader", data: uploader_stimulus) do
        safe_join([
          dropzone,
          file_input,
          content_tag(:ul, "", class: "es-uploader__list", role: "list", data: { uploader_target: "list" })
        ])
      end
    end

    def uploader_stimulus
      {
        controller: "uploader",
        uploader_multiple_value: @multiple,
        uploader_max_size_mb_value: @max_size_mb,
        uploader_max_files_value: @max_files,
        action: "dragover->uploader#onDragOver dragleave->uploader#onDragLeave drop->uploader#onDrop"
      }
    end

    def dropzone
      content_tag(
        :div,
        class: token_list("es-uploader__dropzone", { "is-disabled" => @disabled }),
        tabindex: (@disabled ? nil : "0"),
        role: "button",
        "aria-labelledby": "#{@id}-label",
        "aria-disabled": (@disabled || nil),
        data: {
          uploader_target: "dropzone",
          action: "click->uploader#browse keydown->uploader#onKeydown"
        }
      ) do
        safe_join([
          render(Ui::IconComponent.new(name: "upload", size: :lg, decorative: true)),
          content_tag(:p, "Drag files here or click to browse", class: "es-uploader__prompt"),
          content_tag(:p, accept_hint, class: "es-uploader__meta")
        ])
      end
    end

    def file_input
      tag.input(
        type: "file",
        name: (@multiple ? "#{@name}[]" : @name),
        id: @id,
        class: "es-sr-only",
        multiple: (@multiple || nil),
        accept: @accept,
        disabled: @disabled,
        data: { uploader_target: "input", action: "change->uploader#onChange" }
      )
    end

    def accept_hint
      parts = []
      parts << (@multiple ? "Up to #{@max_files} files" : "Single file")
      parts << "max #{@max_size_mb} MB each"
      parts << "(#{@accept})" if @accept.present?
      parts.join(" · ")
    end
  end
end