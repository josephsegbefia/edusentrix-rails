# frozen_string_literal: true

require "test_helper"

class Workspace::PersonaTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
  end

  test "owner takes priority over administrator and teacher" do
    user = create_user!(name: "Owner", email: "owner-persona@example.com")
    membership = create_membership!(user: user, organisation: @graph[:org_a], scope_type: "school", school: @school, roles: %w[school_owner school_administrator teacher])
    persona = Workspace::Persona.new(membership: membership)
    assert persona.owner?
    assert_not persona.administrator?
    assert_not persona.teacher_primary?
    assert_equal :owner, persona.presentation
  end

  test "teacher primary hides management presentation" do
    user = create_user!(name: "Teacher", email: "teacher-persona@example.com")
    membership = create_membership!(user: user, organisation: @graph[:org_a], scope_type: "school", school: @school, roles: %w[teacher])
    persona = Workspace::Persona.new(membership: membership)
    assert persona.teacher_primary?
    assert_equal :teacher, persona.presentation
  end

  test "administrator does not receive ownership presentation" do
    user = create_user!(name: "Admin", email: "admin-persona@example.com")
    membership = create_membership!(user: user, organisation: @graph[:org_a], scope_type: "school", school: @school, roles: %w[school_administrator])
    persona = Workspace::Persona.new(membership: membership)
    assert persona.administrator?
    assert_not persona.owner?
  end
end
