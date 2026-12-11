# frozen_string_literal: true

class AddRevisionToStudentRegistrationDrafts < ActiveRecord::Migration[8.0]
  def change
    unless column_exists?(:student_registration_drafts, :revision)
      add_column :student_registration_drafts, :revision, :integer, default: 0, null: false
    end
  end
end