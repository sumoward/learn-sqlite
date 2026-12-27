-- 002_views_triggers.sql -- reporting views, guard triggers, audit trail.
--
-- Views keep the balance arithmetic in exactly one place. Triggers enforce
-- the two rules a CHECK cannot express because they span rows/tables:
--   1. allocations against a charge may not exceed its net amount;
--   2. allocations from a payment may not exceed the payment itself.

PRAGMA foreign_keys = ON;

CREATE TABLE audit_log (
    id         INTEGER PRIMARY KEY,
    happened_at TEXT NOT NULL DEFAULT (datetime('now')),
    event      TEXT NOT NULL,
    detail     TEXT NOT NULL
) STRICT;

CREATE TRIGGER trg_payment_audit
AFTER INSERT ON payment
BEGIN
    INSERT INTO audit_log (event, detail)
    VALUES ('payment_recorded',
            printf('%s %d cents ref %s', NEW.paid_on, NEW.amount_cents, NEW.reference));
END;

CREATE TRIGGER trg_allocation_within_charge
BEFORE INSERT ON payment_allocation
BEGIN
    SELECT RAISE(ABORT, 'allocation exceeds net amount of charge')
    WHERE (SELECT COALESCE(SUM(amount_cents), 0)
             FROM payment_allocation WHERE charge_id = NEW.charge_id)
          + NEW.amount_cents
          > (SELECT net_cents FROM charge WHERE id = NEW.charge_id);
END;

CREATE TRIGGER trg_allocation_within_payment
BEFORE INSERT ON payment_allocation
BEGIN
    SELECT RAISE(ABORT, 'allocations exceed payment amount')
    WHERE (SELECT COALESCE(SUM(amount_cents), 0)
             FROM payment_allocation WHERE payment_id = NEW.payment_id)
          + NEW.amount_cents
          > (SELECT amount_cents FROM payment WHERE id = NEW.payment_id);
END;

-- One row per charge with everything reconciled.
CREATE VIEW v_charge_balance AS
SELECT
    c.id            AS charge_id,
    ch.name         AS child,
    p.label         AS period,
    p.kind          AS kind,
    c.description,
    c.due_on,
    c.gross_cents,
    c.subsidy_cents,
    c.net_cents,
    COALESCE(a.allocated_cents, 0)              AS allocated_cents,
    c.net_cents - COALESCE(a.allocated_cents, 0) AS balance_cents,
    CASE
        WHEN c.net_cents = 0 THEN 'covered-by-subsidy'
        WHEN COALESCE(a.allocated_cents, 0) >= c.net_cents THEN 'paid'
        WHEN COALESCE(a.allocated_cents, 0) > 0 THEN 'part-paid'
        ELSE 'unpaid'
    END AS status
FROM charge c
JOIN child ch          ON ch.id = c.child_id
JOIN service_period p  ON p.id = c.period_id
LEFT JOIN (
    SELECT charge_id, SUM(amount_cents) AS allocated_cents
    FROM payment_allocation
    GROUP BY charge_id
) a ON a.charge_id = c.id;

CREATE VIEW v_child_balance AS
SELECT
    child,
    COUNT(*)              AS charges,
    SUM(gross_cents)      AS gross_cents,
    SUM(subsidy_cents)    AS subsidy_cents,
    SUM(net_cents)        AS net_cents,
    SUM(allocated_cents)  AS allocated_cents,
    SUM(balance_cents)    AS balance_cents
FROM v_charge_balance
GROUP BY child;

CREATE VIEW v_period_reconciliation AS
SELECT
    period,
    kind,
    COUNT(*)              AS charges,
    SUM(gross_cents)      AS gross_cents,
    SUM(subsidy_cents)    AS subsidy_cents,
    SUM(net_cents)        AS net_cents,
    SUM(allocated_cents)  AS allocated_cents,
    SUM(balance_cents)    AS balance_cents
FROM v_charge_balance
GROUP BY period, kind;

-- Does the NCS award arithmetic match the subsidy actually applied?
CREATE VIEW v_subsidy_check AS
SELECT
    ch.name        AS child,
    p.label        AS period,
    s.reference,
    s.expected_cents,
    c.subsidy_cents AS applied_cents,
    c.subsidy_cents - s.expected_cents AS variance_cents
FROM subsidy_claim s
JOIN charge c         ON c.id = s.charge_id
JOIN child ch         ON ch.id = c.child_id
JOIN service_period p ON p.id = c.period_id;

-- Payments not yet (fully) allocated to charges: money looking for a home.
CREATE VIEW v_unallocated_payment AS
SELECT
    pay.id AS payment_id,
    pay.paid_on,
    pay.reference,
    pay.amount_cents,
    COALESCE(a.allocated_cents, 0) AS allocated_cents,
    pay.amount_cents - COALESCE(a.allocated_cents, 0) AS unallocated_cents
FROM payment pay
LEFT JOIN (
    SELECT payment_id, SUM(amount_cents) AS allocated_cents
    FROM payment_allocation
    GROUP BY payment_id
) a ON a.payment_id = pay.id
WHERE pay.amount_cents - COALESCE(a.allocated_cents, 0) <> 0;

PRAGMA user_version = 2;
