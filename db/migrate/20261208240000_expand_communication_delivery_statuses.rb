# frozen_string_literal: true

class ExpandCommunicationDeliveryStatuses < ActiveRecord::Migration[8.1]
  def up
    remove_check_constraint :communication_deliveries, name: "communication_deliveries_status_allowed"
    add_check_constraint :communication_deliveries,
      "status::text = ANY (ARRAY[" \
      "'simulated'::character varying, " \
      "'suppressed'::character varying, " \
      "'sandbox_accepted'::character varying, " \
      "'accepted'::character varying, " \
      "'failed'::character varying" \
      "])",
      name: "communication_deliveries_status_allowed"
  end

  def down
    remove_check_constraint :communication_deliveries, name: "communication_deliveries_status_allowed"
    add_check_constraint :communication_deliveries,
      "status::text = ANY (ARRAY['simulated'::character varying, 'suppressed'::character varying]::text[])",
      name: "communication_deliveries_status_allowed"
  end
end
