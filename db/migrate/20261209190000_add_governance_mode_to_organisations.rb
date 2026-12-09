# frozen_string_literal: true

class AddGovernanceModeToOrganisations < ActiveRecord::Migration[8.1]
  def up
    add_column :organisations, :governance_mode, :string, null: false, default: "independent_school"

    execute <<~SQL.squish
      UPDATE organisations
      SET governance_mode = 'educational_organisation'
      WHERE id IN (
        SELECT DISTINCT organisation_id
        FROM memberships
        WHERE scope_type = 'organisation'
          AND status = 'active'
      )
    SQL

    execute <<~SQL.squish
      UPDATE organisations
      SET governance_mode = 'educational_organisation'
      WHERE id IN (
        SELECT DISTINCT (payload #>> '{provisioned,organisation_id}')::uuid
        FROM onboarding_drafts
        WHERE payload #>> '{provisioned,structure}' = 'multi_school'
          AND payload #>> '{provisioned,organisation_id}' IS NOT NULL
      )
    SQL

    add_check_constraint :organisations,
      "governance_mode::text = ANY (ARRAY['independent_school'::character varying::text, 'educational_organisation'::character varying::text])",
      name: "organisations_governance_mode_allowed"
  end

  def down
    remove_check_constraint :organisations, name: "organisations_governance_mode_allowed"
    remove_column :organisations, :governance_mode
  end
end
