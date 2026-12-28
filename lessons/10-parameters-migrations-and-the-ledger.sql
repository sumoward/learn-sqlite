-- Lesson 10: putting it together on the Kids Inc ledger.
-- Run from the repository root, because of the .read lines.

PRAGMA foreign_keys = ON;

-- Migrations are numbered files; PRAGMA user_version records how far a
-- database has got. bin/kidsinc-ledger applies only the newer ones.
.read schema/001_init.sql
.read schema/002_views_triggers.sql
.read schema/003_guard_updates.sql
PRAGMA user_version;
.read seed/sample_data.sql

-- Parameters keep data out of the SQL text. Gluing user input into a query
-- string invites SQL injection: the input  x' OR '1'='1  matches every row.
CREATE TEMP VIEW glued AS
SELECT name FROM child WHERE name = 'x' OR '1'='1';
SELECT COUNT(*) AS rows_matched_when_glued FROM glued;

-- A bound parameter is only ever a value. In a program this is
-- db.execute("... WHERE name = ?", (name,)); the CLI has .parameter.
.parameter init
.parameter set :who "'Child B'"
SELECT child, balance_cents FROM v_child_balance WHERE child = :who;

-- The views hold the arithmetic once; every report builds on them.
SELECT status, COUNT(*) AS charges, SUM(balance_cents) AS balance_cents
FROM v_charge_balance
GROUP BY status
ORDER BY status;

-- The schema refuses bad money.
-- expect error
INSERT INTO payment_allocation VALUES (5, 9, 1001);
-- expect error
UPDATE charge SET subsidy_cents = gross_cents WHERE id = 1;
-- expect error
INSERT INTO payment (paid_on, amount_cents, reference) VALUES ('2027-02-30', 1, 'X');

-- Try it: allocate the spare 1000 cents to charge 9, then check the total.
