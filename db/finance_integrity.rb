# frozen_string_literal: true

# PostgreSQL guards for Rails models, bulk operations and direct SQL.
module FinanceIntegrity
  def self.install(connection)
    connection.execute <<~SQL
      CREATE OR REPLACE FUNCTION finance_guard() RETURNS trigger LANGUAGE plpgsql AS $$
      DECLARE
        parent_posted timestamp;
        book_currency varchar;
        debits numeric;
        credits numeric;
        period finance_periods%ROWTYPE;
        decision finance_requests%ROWTYPE;
      BEGIN
        IF TG_TABLE_NAME = 'audit_events' THEN
          IF OLD.action LIKE 'finance.%' THEN
            RAISE EXCEPTION 'Finance audit events are append-only';
          END IF;
        ELSIF TG_TABLE_NAME = 'finance_lines' THEN
          IF TG_OP <> 'INSERT' THEN
            RAISE EXCEPTION 'Journal lines are append-only';
          END IF;
          SELECT posted_at INTO parent_posted FROM finance_journals WHERE id = NEW.journal_id FOR UPDATE;
          IF parent_posted IS NOT NULL THEN
            RAISE EXCEPTION 'Posted journals cannot receive new lines';
          END IF;
        ELSIF TG_TABLE_NAME = 'finance_accounts' THEN
          IF (OLD.classification, OLD.usage, OLD.posting, OLD.code, OLD.book_id) IS DISTINCT FROM
             (NEW.classification, NEW.usage, NEW.posting, NEW.code, NEW.book_id)
             AND EXISTS (SELECT 1 FROM finance_lines WHERE account_id = OLD.id) THEN
            RAISE EXCEPTION 'Financial history fixes this account classification';
          END IF;
        ELSIF TG_TABLE_NAME = 'finance_books' THEN
          IF (OLD.entity_id, OLD.currency, OLD.currency_precision, OLD.country, OLD.configuration_version, OLD.financial_year_start)
             IS DISTINCT FROM (NEW.entity_id, NEW.currency, NEW.currency_precision, NEW.country, NEW.configuration_version, NEW.financial_year_start) THEN
            RAISE EXCEPTION 'Book identity and accounting configuration are fixed';
          END IF;
        ELSIF TG_TABLE_NAME = 'finance_requests' THEN
          IF OLD.status = 'executed' AND (TG_OP = 'DELETE' OR
            (OLD.book_id, OLD.maker_id, OLD.reviewer_id, OLD.version, OLD.kind, OLD.status, OLD.payload, OLD.reason,
             OLD.evidence_id, OLD.reviewed_digest, OLD.reviewed_at, OLD.review_note, OLD.executed_at) IS DISTINCT FROM
            (NEW.book_id, NEW.maker_id, NEW.reviewer_id, NEW.version, NEW.kind, NEW.status, NEW.payload, NEW.reason,
             NEW.evidence_id, NEW.reviewed_digest, NEW.reviewed_at, NEW.review_note, NEW.executed_at)) THEN
            RAISE EXCEPTION 'Executed financial decisions are immutable';
          END IF;
        ELSIF TG_TABLE_NAME = 'finance_journals' THEN
          IF TG_OP <> 'INSERT' AND OLD.posted_at IS NOT NULL THEN
            RAISE EXCEPTION 'Posted journals are immutable';
          END IF;
          IF TG_OP = 'INSERT' AND NEW.posted_at IS NOT NULL THEN
            RAISE EXCEPTION 'Insert journal lines before finalization';
          END IF;
          IF TG_OP = 'UPDATE' AND NEW.posted_at IS NOT NULL THEN
            SELECT * INTO period FROM finance_periods WHERE id = NEW.period_id AND book_id = NEW.book_id FOR UPDATE;
            SELECT currency INTO book_currency FROM finance_books WHERE id = NEW.book_id;
            SELECT * INTO decision FROM finance_requests WHERE id = NEW.request_id AND book_id = NEW.book_id FOR UPDATE;
            IF period.id IS NULL OR period.closed OR NEW.posting_on NOT BETWEEN period.starts_on AND period.ends_on
               OR NEW.currency <> book_currency OR decision.status IS DISTINCT FROM 'approved' OR decision.kind <> NEW.kind
               OR NEW.posting_on <> (decision.payload->>'posting_on')::date
               OR NEW.source_reference IS DISTINCT FROM decision.payload->>'source_reference'
               OR NEW.reversal_of_id::text IS DISTINCT FROM decision.payload->>'reversal_of_id' THEN
              RAISE EXCEPTION 'Journal differs from its authorized open-period request';
            END IF;
            PERFORM a.id FROM finance_accounts a JOIN finance_lines l ON a.id = l.account_id
              WHERE l.journal_id = NEW.id ORDER BY a.id FOR SHARE OF a;
            IF EXISTS (SELECT 1 FROM finance_lines l JOIN finance_accounts a ON a.id = l.account_id
                       WHERE l.journal_id = NEW.id AND (NOT a.active OR NOT a.posting)) THEN
              RAISE EXCEPTION 'Journal account is inactive or non-posting';
            END IF;
            SELECT SUM(amount_minor) FILTER (WHERE side = 'debit'), SUM(amount_minor) FILTER (WHERE side = 'credit')
              INTO debits, credits FROM finance_lines WHERE journal_id = NEW.id;
            IF debits IS NULL OR credits IS NULL OR debits <> credits THEN
              RAISE EXCEPTION 'Journal must balance';
            END IF;
            IF (SELECT jsonb_agg(jsonb_build_object('account_id', account_id, 'side', side, 'amount_minor', amount_minor)
                     ORDER BY account_id, side, amount_minor) FROM finance_lines WHERE journal_id = NEW.id)
               IS DISTINCT FROM (SELECT jsonb_agg(line ORDER BY line->>'account_id', line->>'side', (line->>'amount_minor')::bigint)
                     FROM jsonb_array_elements(decision.payload->'lines') line) THEN
              RAISE EXCEPTION 'Journal lines differ from the approved request';
            END IF;
          END IF;
        END IF;
        IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
        RETURN NEW;
      END;
      $$;
      CREATE TRIGGER finance_guard BEFORE UPDATE OR DELETE ON audit_events FOR EACH ROW EXECUTE FUNCTION finance_guard();
      CREATE TRIGGER finance_guard BEFORE UPDATE ON finance_books FOR EACH ROW EXECUTE FUNCTION finance_guard();
      CREATE TRIGGER finance_guard BEFORE UPDATE ON finance_accounts FOR EACH ROW EXECUTE FUNCTION finance_guard();
      CREATE TRIGGER finance_guard BEFORE UPDATE OR DELETE ON finance_requests FOR EACH ROW EXECUTE FUNCTION finance_guard();
      CREATE TRIGGER finance_guard BEFORE INSERT OR UPDATE OR DELETE ON finance_journals FOR EACH ROW EXECUTE FUNCTION finance_guard();
      CREATE TRIGGER finance_guard BEFORE INSERT OR UPDATE OR DELETE ON finance_lines FOR EACH ROW EXECUTE FUNCTION finance_guard();

      CREATE OR REPLACE FUNCTION finance_require_finalization() RETURNS trigger LANGUAGE plpgsql AS $$
      BEGIN
        IF EXISTS (SELECT 1 FROM finance_journals j JOIN finance_requests r ON r.id = j.request_id
                   WHERE j.id = NEW.id AND (j.posted_at IS NULL OR r.status <> 'executed')) THEN
          RAISE EXCEPTION 'Journal and execution must finalize in the same transaction';
        END IF;
        RETURN NULL;
      END;
      $$;
      CREATE CONSTRAINT TRIGGER finance_finalized AFTER INSERT OR UPDATE ON finance_journals
        DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION finance_require_finalization();
    SQL
  end

  def self.remove(connection)
    connection.execute "DROP FUNCTION finance_require_finalization() CASCADE; DROP FUNCTION finance_guard() CASCADE;"
  end
end
