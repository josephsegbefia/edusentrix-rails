# frozen_string_literal: true

module Finance
  class Request < ApplicationRecord
    JOURNAL_KINDS = %w[manual opening reversal].freeze
    PERIOD_KINDS = %w[close_period reopen_period].freeze
    GOVERNANCE_KINDS = %w[grant_access revoke_access].freeze
    KINDS = (JOURNAL_KINDS + PERIOD_KINDS + GOVERNANCE_KINDS).freeze

    belongs_to :book
    belongs_to :maker, class_name: "User"
    belongs_to :reviewer, class_name: "User", optional: true
    belongs_to :evidence, class_name: "InstitutionalFile", optional: true
    belongs_to :assignee, class_name: "Membership", optional: true

    validates :kind, inclusion: { in: KINDS }
    validates :reason, presence: true, length: { maximum: 500 }
    validates :review_note, length: { maximum: 500 }
    validates :priority, inclusion: { in: %w[normal urgent] }

    def journal?
      kind.in?(JOURNAL_KINDS)
    end

    def governance?
      kind.in?(GOVERNANCE_KINDS)
    end

    def amount_minor
      Array(payload["lines"]).select { |line| line["side"] == "debit" }.sum { |line| line.fetch("amount_minor") }
    end

    def review_digest
      values = [ book_id, kind, version, maker_id, reason, evidence_id, canonical_json(payload) ]
      Digest::SHA256.hexdigest(JSON.generate(values))
    end

    private

    def canonical_json(value)
      case value
      when Hash then value.keys.sort.to_h { |key| [key, canonical_json(value.fetch(key))] }
      when Array then value.map { |entry| canonical_json(entry) }
      else value
      end
    end
  end
end
