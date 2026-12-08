# frozen_string_literal: true

require "test_helper"

class Ui::FileUploaderComponentTest < ViewComponent::TestCase
  test "renders uploader dropzone and file input" do
    render_inline(
      Ui::FileUploaderComponent.new(
        name: "attachments",
        multiple: true,
        accept: "image/*",
        max_size_mb: 5,
        max_files: 3
      )
    )

    assert_selector "[data-controller='uploader']"
    assert_selector ".es-uploader__dropzone[data-uploader-target='dropzone']"
    assert_selector "input[type='file'][name='attachments[]'][accept='image/*'][multiple]"
    assert_selector "[data-uploader-max-size-mb-value='5']"
    assert_selector "[data-uploader-max-files-value='3']"
  end
end