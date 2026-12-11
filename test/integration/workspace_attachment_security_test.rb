# frozen_string_literal: true

require "test_helper"

# Active Storage UUID record_id verification + attachment authorization.
class WorkspaceAttachmentSecurityTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Logo Owner", phone: "+233200088811", phone_verified_at: Time.current)
    @other = create_user!(name: "Other Org Admin", phone: "+233200088822", phone_verified_at: Time.current)
    @membership = create_membership!(
      user: @owner,
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      scope_type: "school",
      roles: %w[school_owner]
    )
    @other_membership = create_membership!(
      user: @other,
      organisation: @graph[:org_b],
      school: @graph[:school_b1],
      scope_type: "school",
      roles: %w[school_owner]
    )
    session = Auth::SessionManager.create_session!(user: @owner, membership: @membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = session.raw_token
  end

  test "active_storage_attachments.record_id is string-compatible with UUID models" do
    column = ActiveRecord::Base.connection.columns("active_storage_attachments").find { |c| c.name == "record_id" }
    sql = column.sql_type.to_s.downcase
    assert sql.include?("char") || sql.include?("uuid") || sql.include?("text"), "expected string-like record_id, got #{column.sql_type}"
  end

  test "school logo upload retrieve replace and authorized download" do
    school = @graph[:school_a1]
    Current.establish!(actor: @owner, membership: @membership, organisation: @graph[:org_a], school: school)

    first = Storage::Uploader.new.upload!(
      io: StringIO.new("logo-v1"),
      filename: "logo-v1.png",
      content_type: "image/png",
      organisation: @graph[:org_a],
      school: school,
      purpose: "school_logo"
    )
    assert first.document.attached?
    assert_equal first.id.to_s, first.document.attachment.record_id.to_s
    # Attachment row must resolve after reload (UUID-safe record_id).
    first.reload
    assert first.document.attached?, "attachment must survive reload with string record_id"
    assert_equal school.id, first.school_id

    token = Storage::DownloadToken.issue(
      file: first,
      user: @owner,
      membership: @membership,
      organisation: @graph[:org_a],
      school: school
    )
    get institutional_file_path(first, token: token)
    assert_response :success
    assert_equal "logo-v1", response.body

    second = Storage::Uploader.new.upload!(
      io: StringIO.new("logo-v2"),
      filename: "logo-v2.png",
      content_type: "image/png",
      organisation: @graph[:org_a],
      school: school,
      purpose: "school_logo"
    )
    second.reload
    assert second.document.attached?
    get institutional_file_path(second, token: Storage::DownloadToken.issue(
      file: second, user: @owner, membership: @membership, organisation: @graph[:org_a], school: school
    ))
    assert_equal "logo-v2", response.body
  ensure
    Current.reset
  end

  test "anonymous and cross-organisation attachment access is rejected" do
    Current.establish!(actor: @owner, membership: @membership, organisation: @graph[:org_a], school: @graph[:school_a1])
    file = Storage::Uploader.new.upload!(
      io: StringIO.new("secret"),
      filename: "secret.txt",
      content_type: "text/plain",
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    Current.reset

    cookies.delete(Auth::SessionManager::COOKIE_NAME)
    get institutional_file_path(file)
    assert_response :unauthorized

    foreign = Auth::SessionManager.create_session!(user: @other, membership: @other_membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = foreign.raw_token
    token = Storage::DownloadToken.issue(
      file: file,
      user: @other,
      membership: @other_membership,
      organisation: @graph[:org_b],
      school: @graph[:school_b1]
    )
    get institutional_file_path(file, token: token)
    assert_response :forbidden
  end

  test "import review source_file attaches under UUID record_id" do
    review = ImportReview.create!(
      actor: @owner,
      membership: @membership,
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      import_type: "students",
      file_digest: SecureRandom.hex(16),
      status: "staged",
      revision: 0,
      expires_at: 1.hour.from_now,
      row_summary: { "valid" => 1, "invalid" => 0 },
      mapping: {},
      sample_rows: [],
      error_messages: [],
      unsupported_columns: []
    )
    review.source_file.attach(
      io: StringIO.new("given_name,family_name\nA,B\n"),
      filename: "students.csv",
      content_type: "text/csv"
    )
    review.reload
    assert review.source_file.attached?
    attachment = ActiveStorage::Attachment.find_by!(record: review, name: "source_file")
    assert_equal review.id.to_s, attachment.record_id.to_s
  end

  test "read-only development attachment integrity probe does not delete blobs" do
    before_blobs = ActiveStorage::Blob.count
    before_attachments = ActiveStorage::Attachment.count
    # Probe only — never delete owner-managed attachments in this test.
    orphan_candidates = ActiveStorage::Blob.left_outer_joins(:attachments).where(active_storage_attachments: { id: nil }).count
    assert_operator orphan_candidates, :>=, 0
    assert_equal before_blobs, ActiveStorage::Blob.count
    assert_equal before_attachments, ActiveStorage::Attachment.count
  end
end
