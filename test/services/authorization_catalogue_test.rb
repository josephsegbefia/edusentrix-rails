# frozen_string_literal: true

require "test_helper"

class AuthorizationCatalogueTest < ActiveSupport::TestCase
  test "permission catalogue contains stable keys" do
    assert Authorization::PermissionCatalogue.known?("people.students.manage")
    assert_includes Authorization::PermissionCatalogue.keys, "platform.support.access"
  end

  test "role catalogue excludes platform_admin membership role" do
    assert_not_includes Authorization::RoleCatalogue.keys, "platform_admin"
    assert_includes Authorization::RoleCatalogue.keys, "school_owner"
  end

  test "school owner is distinct from bursar permissions" do
    owner = Authorization::RoleCatalogue.fetch("school_owner").permissions
    bursar = Authorization::RoleCatalogue.fetch("bursar").permissions
    assert_includes owner, "billing.entitlements.manage"
    assert_not_includes bursar, "billing.entitlements.manage"
  end
end
