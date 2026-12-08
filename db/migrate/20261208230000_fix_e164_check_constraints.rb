# frozen_string_literal: true

class FixE164CheckConstraints < ActiveRecord::Migration[8.1]
  # Use a character class for '+' so Postgres ERE does not treat it as a quantifier
  # and so Ruby/SQL escaping cannot accidentally require a literal backslash.
  E164_SQL = "destination_e164 ~ '^[+][1-9][0-9]{7,14}$'"

  def up
    remove_check_constraint :otp_challenges, name: "otp_challenges_destination_e164_format"
    add_check_constraint :otp_challenges, E164_SQL, name: "otp_challenges_destination_e164_format"

    remove_check_constraint :invitations, name: "invitations_destination_e164_format"
    add_check_constraint :invitations, E164_SQL, name: "invitations_destination_e164_format"
  end

  def down
    remove_check_constraint :otp_challenges, name: "otp_challenges_destination_e164_format"
    add_check_constraint :otp_challenges,
      "destination_e164 ~ '^\\\\+[1-9][0-9]{7,14}$'",
      name: "otp_challenges_destination_e164_format"

    remove_check_constraint :invitations, name: "invitations_destination_e164_format"
    add_check_constraint :invitations,
      "destination_e164 ~ '^\\\\+[1-9][0-9]{7,14}$'",
      name: "invitations_destination_e164_format"
  end
end
