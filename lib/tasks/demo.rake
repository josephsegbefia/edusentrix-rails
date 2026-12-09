# frozen_string_literal: true

namespace :demo do
  desc "Create or update deterministic EduSentrix demo institutions and personas (idempotent)"
  task seed: :environment do
    require_relative "../demo/scenario_catalogue"
    require_relative "../demo/seeder"
    require_relative "../demo/validator"
    Demo::Seeder.seed!
  end

  desc "Validate that required demo scenario records exist"
  task validate: :environment do
    require_relative "../demo/scenario_catalogue"
    require_relative "../demo/validator"
    result = Demo::Validator.new.validate
    if result.ok?
      puts "Demo scenario validation OK"
    else
      abort "Demo validation failed:\n#{result.errors.join("\n")}"
    end
  end

  desc "Destroy only demo_key records and reseed (requires CONFIRM=yes). Never touches marketing enquiries."
  task restore: :environment do
    require_relative "../demo/scenario_catalogue"
    require_relative "../demo/seeder"
    require_relative "../demo/validator"
    require_relative "../demo/restorer"
    Demo::Restorer.restore!(confirm: ENV["CONFIRM"])
  end

  desc "Purge fabricated operational academic/people records (requires CONFIRM=yes). Preserves institutions/identity."
  task purge_operational: :environment do
    require_relative "../demo/operational_records_cleaner"
    result = Demo::OperationalRecordsCleaner.purge!(confirm: ENV["CONFIRM"])
    puts "Before: #{result[:before].inspect}"
    puts "After:  #{result[:after].inspect}"
    puts "Operational academic/people fabrications purged. Institutions and identities preserved."
  end
end

