# frozen_string_literal: true

module Ui
  class ComboboxComponent < SelectComponent
    def initialize(**kwargs)
      super(searchable: true, multiple: false, **kwargs)
    end
  end
end