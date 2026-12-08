# frozen_string_literal: true

require "test_helper"

module Invitations
  class AcceptorTest < ActiveSupport::TestCase
    setup do
      Communications::SmsGateway.reset_adapter!
      ENV["COMMUNICATIONS_SMS_ADAPTER"] = "test"
      Communications::SmsGateway::TestAdapter.clear!
      Rails.cache.clear

      @graph = build_org_graph!
      @owner = create_user!(name: "Owner", phone: "+233242000001", phone_verified_at: Time.current)
      @membership = create_membership!(
        user: @owner,
        organisation: @graph[:org_a],
        scope_type: "school",
        school: @graph[:school_a1],
        roles: [ "school_owner" ]
      )
      Current.establish!(actor: @owner, membership: @membership, organisation: @graph[:org_a], school: @graph[:school_a1])
      @issue = Issuer.new(actor: @owner, membership: @membership).issue!(
        destination: "+233242000099",
        role_key: "teacher",
        scope_type: "school",
        organisation: @graph[:org_a],
        school: @graph[:school_a1]
      )
    end

    teardown do
      Current.reset
      Communications::SmsGateway::TestAdapter.clear!
    end

    test "accepts invitation with matching otp once" do
      start = Acceptor.new.start!(raw_token: @issue.raw_token)
      assert start.ok
      code = Communications::SmsGateway::TestAdapter.last_code_for("+233242000099")

      result = Acceptor.new.complete!(
        raw_token: @issue.raw_token,
        challenge_id: start.challenge.id,
        code: code,
        display_name: "New Teacher"
      )
      assert result.ok
      assert_equal "accepted", result.invitation.status
      assert_equal "teacher", result.membership.role_assignments.first.role_key

      replay = Acceptor.new.complete!(
        raw_token: @issue.raw_token,
        challenge_id: start.challenge.id,
        code: code,
        display_name: "New Teacher"
      )
      refute replay.ok
    end

    test "rejects expired invitation" do
      @issue.invitation.update!(expires_at: 1.hour.ago)
      result = Acceptor.new.start!(raw_token: @issue.raw_token)
      refute result.ok
      assert_equal :expired, result.error
    end

    test "rejects privilege escalation roles" do
      assert_raises(Issuer::IssueError) do
        Issuer.new(actor: @owner, membership: @membership).issue!(
          destination: "+233242000088",
          role_key: "organisation_owner",
          scope_type: "organisation",
          organisation: @graph[:org_a]
        )
      end
    end

    test "cannot invite into foreign organisation" do
      assert_raises(Authorization::Denied) do
        Issuer.new(actor: @owner, membership: @membership).issue!(
          destination: "+233242000077",
          role_key: "teacher",
          scope_type: "school",
          organisation: @graph[:org_b],
          school: @graph[:school_b1]
        )
      end
    end
  end
end
