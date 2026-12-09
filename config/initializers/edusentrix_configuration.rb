# frozen_string_literal: true

module Edusentrix
  module Configuration
    module_function

    def validate_production!
      return unless Rails.env.production?
      # Asset precompile / image build uses SECRET_KEY_BASE_DUMMY without a live DB.
      return if ENV["SECRET_KEY_BASE_DUMMY"].present?

      missing = []
      missing << "SECRET_KEY_BASE" if Rails.application.secret_key_base.blank?
      missing << "EDUSENTRIX_RAILS_DATABASE_PASSWORD or DATABASE_URL" if production_db_unconfigured?

      return if missing.empty?

      raise "Missing required production configuration: #{missing.join(', ')}"
    end

    def production_db_unconfigured?
      return false if ENV["DATABASE_URL"].present? || ENV["EDUSENTRIX_RAILS_DATABASE_PASSWORD"].present?

      cfg = ActiveRecord::Base.configurations.configs_for(env_name: "production", name: "primary")
      cfg&.configuration_hash&.fetch(:password, nil).blank?
    rescue StandardError
      true
    end
  end
end

Rails.application.config.after_initialize do
  Edusentrix::Configuration.validate_production! if Rails.env.production?
end
