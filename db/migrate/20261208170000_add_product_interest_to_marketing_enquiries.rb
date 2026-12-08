# frozen_string_literal: true

class AddProductInterestToMarketingEnquiries < ActiveRecord::Migration[8.1]
  def change
    add_column :marketing_enquiries, :product_interest, :string
  end
end
