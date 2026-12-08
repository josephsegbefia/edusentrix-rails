# frozen_string_literal: true

require "test_helper"

class AccountRecoveryGateTest < ActionDispatch::IntegrationTest
  test "recovery page explains disabled O-02 capabilities" do
    get account_recovery_path
    assert_response :success
    assert_match(/not enabled yet/i, response.body)
    assert_match(/O-02/, response.body)
  end

  test "step up blocks contact changes until O-02" do
    user = create_user!(name: "U", phone: "+233245000001", phone_verified_at: Time.current)
    assert_raises(Auth::StepUp::Disabled) do
      Auth::StepUp.ensure!(action: "contact.phone.change", user: user, challenge_id: "x", code: "123456")
    end
  end
end
