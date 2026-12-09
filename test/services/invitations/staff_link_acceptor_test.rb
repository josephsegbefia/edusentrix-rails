# frozen_string_literal: true

require "test_helper"

module Invitations
  class StaffLinkAcceptorTest < ActiveSupport::TestCase
    setup do
      Communications::SmsGateway.reset_adapter!
      ENV["COMMUNICATIONS_SMS_ADAPTER"] = "test"
      Communications::SmsGateway::TestAdapter.clear!
      Rails.cache.clear

      @graph = build_org_graph!
      @org = @graph[:org_a]
      @school = @graph[:school_a1]
      @owner = create_user!(name: "Owner", phone: "+233241000935", phone_verified_at: Time.current)
      @membership = create_membership!(
        user: @owner, organisation: @org, scope_type: "school", school: @school, roles: %w[school_owner]
      )
      Current.establish!(actor: @owner, membership: @membership, organisation: @org, school: @school)
      @staff = StaffMember.create!(
        organisation: @org, school: @school, display_name: "Ama Teacher",
        staff_category: "teacher", employment_status: "active",
        contact_phone_e164: "+233241000936"
      )
    end

    teardown do
      Current.reset
      Communications::SmsGateway::TestAdapter.clear!
    end

    test "accepting staff-targeted invitation links StaffMember.user_id" do
      issued = Invitations::Issuer.new(actor: @owner, membership: @membership).issue!(
        destination: "+233241000936",
        role_key: "teacher",
        organisation: @org,
        school: @school,
        scope_type: "school",
        target_staff_member: @staff
      )
      assert_equal @staff.id, issued.invitation.target_staff_member_id

      start = Invitations::Acceptor.new.start!(raw_token: issued.raw_token)
      assert start.ok
      code = Communications::SmsGateway::TestAdapter.last_code_for("+233241000936")
      result = Invitations::Acceptor.new.complete!(
        raw_token: issued.raw_token,
        challenge_id: start.challenge.id,
        code: code,
        display_name: "Ama Teacher"
      )
      assert result.ok, result.error.inspect
      assert_equal result.user.id, @staff.reload.user_id
    end
  end
end
