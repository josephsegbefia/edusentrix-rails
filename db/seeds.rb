# frozen_string_literal: true

# Optional, idempotent development seeds. Safe to re-run. No production credentials.

CountryConfiguration.find_or_create_by!(country_code: "GH") do |country|
  country.display_name = "Ghana"
  country.default_currency = "GHS"
  country.default_locale = "en-GH"
  country.default_timezone = "Africa/Accra"
  country.phone_country_code = "+233"
  country.education_system_metadata = Localization::EducationPacks.metadata_for("GH").merge(
    "notes" => "Ghana country pack — configuration only, not a commercial claim"
  )
  country.commercially_supported = false
  country.status = "active"
end
CountryConfiguration.find_by(country_code: "GH")&.update!(
  education_system_metadata: Localization::EducationPacks.metadata_for("GH").merge(
    "notes" => "Ghana country pack — configuration only, not a commercial claim"
  )
)

CountryConfiguration.find_or_create_by!(country_code: "NG") do |country|
  country.display_name = "Nigeria"
  country.default_currency = "NGN"
  country.default_locale = "en-NG"
  country.default_timezone = "Africa/Lagos"
  country.phone_country_code = "+234"
  country.education_system_metadata = Localization::EducationPacks.metadata_for("NG")
  country.commercially_supported = false
  country.status = "active"
end
CountryConfiguration.find_by(country_code: "NG")&.update!(
  education_system_metadata: Localization::EducationPacks.metadata_for("NG")
)

puts "Seeded country configurations: #{CountryConfiguration.order(:country_code).pluck(:country_code).join(', ')}"

# Optional demo institutions/personas (idempotent). Prefer: bin/rails demo:seed
if ENV["SEED_DEMO"] == "true"
  require Rails.root.join("lib/demo/scenario_catalogue")
  require Rails.root.join("lib/demo/seeder")
  require Rails.root.join("lib/demo/validator")
  Demo::Seeder.seed!
end

