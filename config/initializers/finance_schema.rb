# frozen_string_literal: true

# The Rails Ruby dumper omits PostgreSQL functions and triggers.
module FinanceSchemaDumper
  private

  def trailer(stream)
    if @connection.table_exists?("finance_journals") &&
        @connection.select_value("SELECT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'finance_finalized' AND tgrelid = 'finance_journals'::regclass)")
      stream.puts '  require_relative "finance_integrity"'
      stream.puts '  FinanceIntegrity.install(connection)'
    end
    super
  end
end

ActiveSupport.on_load(:active_record) do
  require "active_record/connection_adapters/postgresql/schema_dumper"
  ActiveRecord::ConnectionAdapters::PostgreSQL::SchemaDumper.prepend(FinanceSchemaDumper)
end
