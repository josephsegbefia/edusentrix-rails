# frozen_string_literal: true

module Marketing
  class ProductsController < ApplicationController
    layout "marketing"

    def index
      @products = ProductCatalogue.all
    end

    def show
      @product = ProductCatalogue.find(params[:slug])
      raise ActionController::RoutingError, "Product not found" unless @product
    end
  end
end
