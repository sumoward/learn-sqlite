-- Lesson 7: transactions, UPSERT and RETURNING.
--
-- A transaction is all or nothing, even if the power goes half way.

CREATE TABLE account (
    name  TEXT PRIMARY KEY,
    cents INTEGER NOT NULL CHECK (cents >= 0)
);
INSERT INTO account VALUES ('current', 10000), ('savings', 0);

BEGIN IMMEDIATE;          -- take the write lock now, not at the first write
UPDATE account SET cents = cents - 2500 WHERE name = 'current';
UPDATE account SET cents = cents + 2500 WHERE name = 'savings';
COMMIT;

-- A failed statement undoes only itself; the transaction stays open, so
-- you must ROLLBACK to abandon the earlier steps.
BEGIN;
UPDATE account SET cents = cents + 99999 WHERE name = 'savings';
-- expect error
UPDATE account SET cents = cents - 99999 WHERE name = 'current';
ROLLBACK;
SELECT name, cents FROM account ORDER BY name;

-- SAVEPOINTs are nested, partial rollbacks.
BEGIN;
UPDATE account SET cents = cents + 1 WHERE name = 'savings';
SAVEPOINT risky;
UPDATE account SET cents = 0 WHERE name = 'current';
ROLLBACK TO risky;
RELEASE risky;
COMMIT;
SELECT name, cents AS after_savepoint FROM account ORDER BY name;

-- UPSERT: insert, or update the row that is already there. "excluded" is
-- the row you tried to insert. RETURNING hands back the result.
INSERT INTO account (name, cents) VALUES ('holiday', 500)
ON CONFLICT (name) DO UPDATE SET cents = cents + excluded.cents
RETURNING name, cents;
INSERT INTO account (name, cents) VALUES ('holiday', 500)
ON CONFLICT (name) DO UPDATE SET cents = cents + excluded.cents
RETURNING name, cents;

-- Try it: change the upsert so that importing twice does not add twice.
