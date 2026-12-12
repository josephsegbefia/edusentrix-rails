# frozen_string_literal: true

module Finance
  class Line < ApplicationRecord
    belongs_to :book
    belongs_to :journal
    belongs_to :account
  end
end
