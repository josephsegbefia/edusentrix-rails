# frozen_string_literal: true

class Ed204H4AcademicTeachingConstraints < ActiveRecord::Migration[8.1]
  def up
    add_index :teaching_assignments, :class_section_id,
              unique: true,
              where: "assignment_role = 'class_teacher' AND status = 'active' AND class_section_id IS NOT NULL",
              name: "index_teaching_assignments_one_active_class_teacher",
              if_not_exists: true

    return unless composite_period_fk_safe?

    add_foreign_key :academic_periods, :academic_years,
                    column: %i[academic_year_id school_id],
                    primary_key: %i[id school_id],
                    name: "fk_academic_periods_year_school_ancestry",
                    validate: false
    validate_foreign_key :academic_periods, name: "fk_academic_periods_year_school_ancestry"
  end

  def down
    remove_foreign_key :academic_periods, name: "fk_academic_periods_year_school_ancestry", if_exists: true
    remove_index :teaching_assignments, name: "index_teaching_assignments_one_active_class_teacher", if_exists: true
  end

  private

  def composite_period_fk_safe?
    return false unless connection.column_exists?(:academic_periods, :academic_year_id)
    return false unless connection.column_exists?(:academic_periods, :school_id)
    return false unless connection.index_exists?(:academic_years, %i[id school_id])

    AcademicPeriod.joins(:academic_year)
      .where("academic_periods.school_id <> academic_years.school_id")
      .none?
  end
end