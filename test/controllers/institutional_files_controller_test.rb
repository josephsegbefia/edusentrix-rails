# frozen_string_literal: true

require "test_helper"

class InstitutionalFilesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @user = create_user!(name: "File User", email: "files@example.test")
    @other = create_user!(name: "Other File", email: "other-files@example.test")
    @membership = create_membership!(
      user: @user,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: %w[school_administrator]
    )
    @other_membership = create_membership!(
      user: @other,
      organisation: @graph[:org_b],
      scope_type: "school",
      school: @graph[:school_b1],
      roles: %w[school_administrator]
    )

    Current.establish!(
      actor: @user,
      membership: @membership,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    @file = Storage::Uploader.new.upload!(
      io: StringIO.new("protected-content"),
      filename: "protected.txt",
      content_type: "text/plain",
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    Current.reset
  end

  test "authorized download with valid token succeeds" do
    @file.reload
    assert @file.document.attached?, "upload must attach before download"

    token = Storage::DownloadToken.issue(
      file: @file,
      user: @user,
      membership: @membership,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )

    get institutional_file_path(@file, token: token)
    assert_response :success
    assert_equal "protected-content", response.body
  end

  test "missing token is unauthorized" do
    get institutional_file_path(@file)
    assert_response :unauthorized
  end

  test "cross-tenant token holder cannot download other tenant file" do
    token = Storage::DownloadToken.issue(
      file: @file,
      user: @other,
      membership: @other_membership,
      organisation: @graph[:org_b],
      school: @graph[:school_b1]
    )

    get institutional_file_path(@file, token: token)
    assert_response :forbidden
  end
end
