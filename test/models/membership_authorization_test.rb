# frozen_string_literal: true

require "test_helper"

class MembershipAuthorizationTest < ActiveSupport::TestCase
  setup do
    @graph = build_org_graph!
    @admin_a = create_user!(name: "Admin A", email: "admin-a@example.com", phone: "+233201000001")
    @teacher_a = create_user!(name: "Teacher A", email: "teacher-a@example.com", phone: "+233201000002")
    @admin_b = create_user!(name: "Admin B", email: "admin-b@example.com", phone: "+234801000001")
    @multi = create_user!(name: "Multi Role", email: "multi@example.com", phone: "+233201000003")
    @independent = create_user!(name: "No Membership", email: "solo@example.com")
    @platform = create_user!(name: "Platform Ops", email: "platform@example.com", platform_operator: true)

    @membership_admin_a = create_membership!(
      user: @admin_a, organisation: @graph[:org_a], scope_type: "school",
      school: @graph[:school_a1], roles: %w[school_administrator]
    )
    @membership_teacher_a = create_membership!(
      user: @teacher_a, organisation: @graph[:org_a], scope_type: "school",
      school: @graph[:school_a1], roles: %w[teacher]
    )
    @membership_admin_b = create_membership!(
      user: @admin_b, organisation: @graph[:org_b], scope_type: "school",
      school: @graph[:school_b1], roles: %w[school_administrator]
    )
    create_membership!(
      user: @multi, organisation: @graph[:org_a], scope_type: "school",
      school: @graph[:school_a1], roles: %w[teacher]
    )
    create_membership!(
      user: @multi, organisation: @graph[:org_b], scope_type: "school",
      school: @graph[:school_b1], roles: %w[parent_guardian]
    )

    entitle!(organisation: @graph[:org_a], solution_key: "timetable", school: @graph[:school_a1])
    entitle!(organisation: @graph[:org_a], solution_key: "attendance", school: @graph[:school_a1])
    entitle!(organisation: @graph[:org_a], solution_key: "finance", school: @graph[:school_a1])
  end

  test "identity can exist without school membership" do
    assert_equal 0, @independent.memberships.count
    assert @independent.persisted?
  end

  test "verified flag requires contact value" do
    user = User.new(display_name: "X", email_verified_at: Time.current)
    assert_not user.valid?
  end

  test "rejects invalid membership scope combinations at database" do
    assert_raises(ActiveRecord::StatementInvalid) do
      Membership.insert({
        id: SecureRandom.uuid,
        user_id: @admin_a.id,
        organisation_id: @graph[:org_a].id,
        school_id: nil,
        campus_id: @graph[:campus_a1_main].id,
        scope_type: "campus",
        status: "active",
        created_at: Time.current,
        updated_at: Time.current
      })
    end
  end

  test "rejects cross-organisation school membership ancestry" do
    outsider = create_user!(name: "Outsider", email: "outsider@example.com", phone: "+233201000077")
    error = assert_raises(ActiveRecord::InvalidForeignKey) do
      ActiveRecord::Base.connection.execute(<<~SQL)
        INSERT INTO memberships (id, user_id, organisation_id, school_id, campus_id, scope_type, status, created_at, updated_at)
        VALUES (
          '#{SecureRandom.uuid}',
          '#{outsider.id}',
          '#{@graph[:org_b].id}',
          '#{@graph[:school_a1].id}',
          NULL,
          'school',
          'active',
          NOW(),
          NOW()
        )
      SQL
    end
    assert_match(/fk_memberships_school_organisation_ancestry/, error.message)
  end




  test "duplicate school membership is rejected" do
    assert_raises(ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid) do
      create_membership!(
        user: @admin_a, organisation: @graph[:org_a], scope_type: "school",
        school: @graph[:school_a1], roles: %w[teacher]
      )
    end
  end

  test "campus membership cannot use school scoped campuses manage permission" do
    campus_admin = create_user!(name: "Campus Admin", phone: "+233241000941", phone_verified_at: Time.current)
    campus_membership = create_membership!(
      user: campus_admin,
      organisation: @graph[:org_a],
      scope_type: "campus",
      school: @graph[:school_a1],
      campus: @graph[:campus_a1_main],
      roles: %w[school_administrator]
    )
    gate = Authorization::Gate.new(
      actor: campus_admin,
      membership: campus_membership,
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      campus: @graph[:campus_a1_main]
    )
    assert gate.allow?("people.students.manage")
    assert_not gate.allow?("campuses.manage")
    assert_equal "permission not applicable to membership scope", gate.decide("campuses.manage").reason
  end

  test "administrator is allowed core manage permission" do
    Current.establish!(
      actor: @admin_a,
      membership: @membership_admin_a,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    assert Authorization::Gate.new.allow?("people.students.manage")
  end

  test "teacher cannot manage school settings" do
    Current.establish!(
      actor: @teacher_a,
      membership: @membership_teacher_a,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    assert_not Authorization::Gate.new.allow?("school.settings.manage")
  end

  test "unknown permission fails closed" do
    Current.establish!(
      actor: @admin_a,
      membership: @membership_admin_a,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    assert_raises(Authorization::UnknownPermission) do
      Authorization::Gate.new.authorize!("not.a.real.permission")
    end
  end

  test "cross organisation access is denied" do
    assert_raises(Authorization::ContextError) do
      Current.establish!(
        actor: @admin_a,
        membership: @membership_admin_a,
        organisation: @graph[:org_b],
        school: @graph[:school_b1]
      )
    end

    gate = Authorization::Gate.new(
      actor: @admin_a,
      membership: @membership_admin_a,
      organisation: @graph[:org_b],
      school: @graph[:school_b1]
    )
    assert_not gate.allow?("people.students.manage")
  end

  test "sibling school access is denied for school-scoped membership" do
    gate = Authorization::Gate.new(
      actor: @admin_a,
      membership: @membership_admin_a,
      organisation: @graph[:org_a],
      school: @graph[:school_a2]
    )
    assert_not gate.allow?("people.students.manage")
  end


  test "multi-role user permissions are independent per membership" do
    teacher_membership = @multi.memberships.find_by!(school_id: @graph[:school_a1].id)
    parent_membership = @multi.memberships.find_by!(school_id: @graph[:school_b1].id)

    Current.establish!(actor: @multi, membership: teacher_membership, organisation: @graph[:org_a], school: @graph[:school_a1])
    assert Authorization::Gate.new.allow?("attendance.mark")
    assert_not Authorization::Gate.new.allow?("school.settings.manage")

    Current.establish!(actor: @multi, membership: parent_membership, organisation: @graph[:org_b], school: @graph[:school_b1])
    assert_not Authorization::Gate.new.allow?("attendance.mark")
  end

  test "suspended membership is denied" do
    @membership_admin_a.suspend!
    Current.establish!(
      actor: @admin_a,
      membership: @membership_admin_a,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    assert_not Authorization::Gate.new.allow?("people.students.manage")
  end

  test "inactive school context is denied" do
    Current.establish!(
      actor: @admin_a,
      membership: create_membership!(
        user: @admin_a, organisation: @graph[:org_a], scope_type: "school",
        school: @graph[:suspended_school], roles: %w[school_administrator]
      ),
      organisation: @graph[:org_a],
      school: @graph[:suspended_school]
    )
    assert_not Authorization::Gate.new.allow?("people.students.manage")
  end

  test "explicit revoke removes role permission" do
    PermissionOverride.create!(membership: @membership_admin_a, permission_key: "people.students.manage", effect: "revoke")
    Current.establish!(
      actor: @admin_a,
      membership: @membership_admin_a.reload,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    assert_not Authorization::Gate.new.allow?("people.students.manage")
  end

  test "finance permission fails closed without entitlement" do
    school_a2_membership = create_membership!(
      user: @admin_a, organisation: @graph[:org_a], scope_type: "school",
      school: @graph[:school_a2], roles: %w[bursar]
    )
    gate = Authorization::Gate.new(
      actor: @admin_a,
      membership: school_a2_membership,
      organisation: @graph[:org_a],
      school: @graph[:school_a2]
    )
    assert_not gate.allow?("finance.invoices.manage")
  end


  test "finance permission allowed with entitlement" do
    bursar = create_user!(name: "Bursar", email: "bursar@example.com", phone: "+233201000099")
    membership = create_membership!(
      user: bursar, organisation: @graph[:org_a], scope_type: "school",
      school: @graph[:school_a1], roles: %w[bursar]
    )
    Current.establish!(actor: bursar, membership: membership, organisation: @graph[:org_a], school: @graph[:school_a1])
    assert Authorization::Gate.new.allow?("finance.invoices.manage")
  end

  test "platform operator permissions require platform context" do
    Current.establish!(actor: @platform, platform_context: true)
    assert Authorization::Gate.new.allow?("platform.institutions.manage")

    gate = Authorization::Gate.new(
      actor: @platform,
      platform_context: false,
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      membership: @membership_admin_a
    )
    assert_not gate.allow?("platform.institutions.manage")
  end


  test "missing tenant context denies institutional permission" do
    Current.establish!(actor: @admin_a)
    assert_not Authorization::Gate.new.allow?("people.students.manage")
  end

  test "current resets between requests" do
    Current.establish!(actor: @admin_a, organisation: @graph[:org_a])
    Current.reset
    assert_nil Current.actor
    assert_nil Current.organisation
  end

  test "phone e164 constraint enforced" do
    assert_raises(ActiveRecord::RecordInvalid, ActiveRecord::StatementInvalid) do
      create_user!(name: "Bad Phone", phone: "0201000001")
    end
  end
end
