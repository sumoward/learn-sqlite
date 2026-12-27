-- import_payment.sql -- idempotent payment import.
--
-- Re-running an import (bank CSV, email receipt) must not double-count.
-- INSERT ... ON CONFLICT (reference) DO UPDATE ... RETURNING is SQLite's
-- UPSERT: first run inserts, later runs update the note and report back
-- which happened via the xmax-style trick of comparing rowid... SQLite has
-- no xmax, so RETURNING simply shows the surviving row.
INSERT INTO payment (paid_on, amount_cents, method, reference, note)
VALUES ('2027-01-25', 5184, 'transfer', 'PAY-FEB-BALANCE', 'February camp balance')
ON CONFLICT (reference) DO UPDATE SET
    note = excluded.note || ' (re-imported)'
RETURNING id, paid_on, amount_cents, reference, note;
