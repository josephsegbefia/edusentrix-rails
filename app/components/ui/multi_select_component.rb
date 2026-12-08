# frozen_string_literal: true

module Ui
  class MultiSelectComponent < SelectComponent
    def initialize(**kwargs)
      super(multiple: true, **kwargs)
    end
  end
end