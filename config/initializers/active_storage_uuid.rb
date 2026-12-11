# frozen_string_literal: true

# InstitutionalFile / ImportReview use UUID primary keys. Active Storage's
# record_id must be a string column; long-lived processes that started before
# that migration keep a bigint schema cache and cast UUIDs like
# "6f84f39d-..." to integer 6, which PostgreSQL rejects against varchar.
Rails.application.config.to_prepare do
  next unless defined?(ActiveStorage::Attachment)
  next unless ActiveStorage::Attachment.table_exists?

  column = ActiveStorage::Attachment.columns_hash["record_id"]
  next if column.nil? || column.type == :string

  ActiveStorage::Attachment.reset_column_information
end
