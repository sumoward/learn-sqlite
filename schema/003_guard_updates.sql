-- 003_guard_updates.sql -- close the gaps 001 and 002 left open.
--
--   * 002 guards allocations on INSERT only, so an UPDATE could over-allocate.
--   * date(x) IS NOT NULL also accepts '2027-02-30', '12:00' and '2460000'.
--   * only new payments were audited, not amendments or deletions.
--
-- A CHECK constraint cannot be altered without rebuilding its table, so the
-- stricter date rule is added as triggers.

CREATE TRIGGER trg_allocation_update_within_charge
BEFORE UPDATE ON payment_allocation
BEGIN
    SELECT RAISE(ABORT, 'allocation exceeds net amount of charge')
    WHERE (SELECT COALESCE(SUM(amount_cents), 0)
             FROM payment_allocation
            WHERE charge_id = NEW.charge_id
              AND NOT (payment_id = OLD.payment_id AND charge_id = OLD.charge_id))
          + NEW.amount_cents
          > (SELECT net_cents FROM charge WHERE id = NEW.charge_id);
END;

CREATE TRIGGER trg_allocation_update_within_payment
BEFORE UPDATE ON payment_allocation
BEGIN
    SELECT RAISE(ABORT, 'allocations exceed payment amount')
    WHERE (SELECT COALESCE(SUM(amount_cents), 0)
             FROM payment_allocation
            WHERE payment_id = NEW.payment_id
              AND NOT (payment_id = OLD.payment_id AND charge_id = OLD.charge_id))
          + NEW.amount_cents
          > (SELECT amount_cents FROM payment WHERE id = NEW.payment_id);
END;

-- Uses gross - subsidy: the generated net_cents is not reliable in a
-- BEFORE UPDATE trigger.
CREATE TRIGGER trg_charge_update_covers_allocations
BEFORE UPDATE OF gross_cents, subsidy_cents ON charge
BEGIN
    SELECT RAISE(ABORT, 'charge net would fall below amount already allocated')
    WHERE NEW.gross_cents - NEW.subsidy_cents
          < (SELECT COALESCE(SUM(amount_cents), 0)
               FROM payment_allocation WHERE charge_id = OLD.id);
END;

CREATE TRIGGER trg_payment_update_covers_allocations
BEFORE UPDATE OF amount_cents ON payment
BEGIN
    SELECT RAISE(ABORT, 'payment would fall below amount already allocated')
    WHERE NEW.amount_cents
          < (SELECT COALESCE(SUM(amount_cents), 0)
               FROM payment_allocation WHERE payment_id = OLD.id);
END;

-- A modifier forces date() to normalise, so only a real YYYY-MM-DD survives
-- the round trip ('2027-02-30' comes back as '2027-03-02').
CREATE TRIGGER trg_period_dates_insert
BEFORE INSERT ON service_period
WHEN date(NEW.starts_on, '+0 days') IS NOT NEW.starts_on
  OR date(NEW.ends_on, '+0 days') IS NOT NEW.ends_on
BEGIN
    SELECT RAISE(ABORT, 'period dates must be real YYYY-MM-DD dates');
END;

CREATE TRIGGER trg_period_dates_update
BEFORE UPDATE OF starts_on, ends_on ON service_period
WHEN date(NEW.starts_on, '+0 days') IS NOT NEW.starts_on
  OR date(NEW.ends_on, '+0 days') IS NOT NEW.ends_on
BEGIN
    SELECT RAISE(ABORT, 'period dates must be real YYYY-MM-DD dates');
END;

CREATE TRIGGER trg_charge_date_insert
BEFORE INSERT ON charge
WHEN date(NEW.due_on, '+0 days') IS NOT NEW.due_on
BEGIN
    SELECT RAISE(ABORT, 'due_on must be a real YYYY-MM-DD date');
END;

CREATE TRIGGER trg_charge_date_update
BEFORE UPDATE OF due_on ON charge
WHEN date(NEW.due_on, '+0 days') IS NOT NEW.due_on
BEGIN
    SELECT RAISE(ABORT, 'due_on must be a real YYYY-MM-DD date');
END;

CREATE TRIGGER trg_payment_date_insert
BEFORE INSERT ON payment
WHEN date(NEW.paid_on, '+0 days') IS NOT NEW.paid_on
BEGIN
    SELECT RAISE(ABORT, 'paid_on must be a real YYYY-MM-DD date');
END;

CREATE TRIGGER trg_payment_date_update
BEFORE UPDATE OF paid_on ON payment
WHEN date(NEW.paid_on, '+0 days') IS NOT NEW.paid_on
BEGIN
    SELECT RAISE(ABORT, 'paid_on must be a real YYYY-MM-DD date');
END;

CREATE TRIGGER trg_payment_update_audit
AFTER UPDATE ON payment
BEGIN
    INSERT INTO audit_log (event, detail)
    VALUES ('payment_amended',
            printf('%s %d cents %s ref %s note %Q -> %s %d cents %s ref %s note %Q',
                   OLD.paid_on, OLD.amount_cents, OLD.method, OLD.reference, OLD.note,
                   NEW.paid_on, NEW.amount_cents, NEW.method, NEW.reference, NEW.note));
END;

CREATE TRIGGER trg_payment_delete_audit
AFTER DELETE ON payment
BEGIN
    INSERT INTO audit_log (event, detail)
    VALUES ('payment_deleted',
            printf('%s %d cents ref %s', OLD.paid_on, OLD.amount_cents, OLD.reference));
END;

PRAGMA user_version = 3;
