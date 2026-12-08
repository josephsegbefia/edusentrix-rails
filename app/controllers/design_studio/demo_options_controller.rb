# frozen_string_literal: true

module DesignStudio
  class DemoOptionsController < BaseController
    GRADES = ["Primary 5", "Primary 6", "JHS 1", "JHS 2", "JHS 3", "SHS 1", "SHS 2", "SHS 3"].freeze

    def index
      @options = GRADES.map { |grade| { value: grade, label: grade } }
      respond_to do |format|
        format.html { render partial: "design_studio/demo_options/options", locals: { options: @options } }
        format.json { render json: { options: @options } }
      end
    end
  end
end