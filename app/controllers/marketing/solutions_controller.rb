# frozen_string_literal: true

module Marketing
  class SolutionsController < ApplicationController
    layout "marketing"

    def index
      @solutions = SolutionCatalogue.all
    end

    def show
      @solution = SolutionCatalogue.find(params[:slug])
      unless @solution
        raise ActionController::RoutingError, "Solution not found"
      end
    end
  end
end
