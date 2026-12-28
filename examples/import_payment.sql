-- import_payment.sql -- idempotent payment import.
--
-- Re-running an import (bank CSV, email receipt) must not double-count.
-- INSERT ... ON CONFLICT (reference) DO UPDATE ... RETURNING is SQLite's
-- UPSERT: the first run inserts, later runs only update the note, and
-- RETURNING shows the surviving row. A later run with a different amount or
-- date does not overwrite the recorded one.
--
-- Importing records the money only; allocating it to charges is a separate
-- step (until then it shows in v_unallocated_payment).
--
--   sqlite3 kidsinc.db < examples/import_payment.sql
INSERT INTO payment (paid_on, amount_cents, method, reference, note)
VALUES ('2027-01-25', 5184, 'transfer', 'PAY-FEB-BALANCE', 'February camp balance')
ON CONFLICT (reference) DO UPDATE SET
    note = excluded.note || ' (re-imported)'
RETURNING id, paid_on, amount_cents, reference, note;
