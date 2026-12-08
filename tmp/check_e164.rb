# frozen_string_literal: true

conn = ActiveRecord::Base.connection
phone = "+233241234567"

puts "constraint:"
puts conn.select_value("SELECT pg_get_constraintdef(oid) FROM pg_constraint WHERE conname = 'otp_challenges_destination_e164_format'")

queries = {
  "std double backslash" => "SELECT '#{phone}' ~ '^\\\\+[1-9][0-9]{7,14}$'",
  "std single backslash" => "SELECT '#{phone}' ~ '^\\+[1-9][0-9]{7,14}$'",
  "E double" => "SELECT '#{phone}' ~ E'^\\\\+[1-9][0-9]{7,14}$'",
  "E single" => "SELECT '#{phone}' ~ E'^\\+[1-9][0-9]{7,14}$'",
  "no escape" => "SELECT '#{phone}' ~ '^[+][1-9][0-9]{7,14}$'"
}

queries.each do |label, sql|
  puts "#{label}: #{conn.select_value(sql)}"
end
