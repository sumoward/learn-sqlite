-- Lesson 2: types, constraints and keys.
--
-- SQL's strength: rules written once in the schema hold for every program
-- that ever writes to the database.

-- SQLite is unusual. By default a column type is only a preference
-- ("type affinity"), so text can end up in an INTEGER column.
CREATE TABLE loose (n INTEGER);
INSERT INTO loose VALUES (1), ('2'), ('three');
SELECT n, typeof(n) FROM loose;

-- STRICT tables behave like other databases.
CREATE TABLE tight (n INTEGER) STRICT;
INSERT INTO tight VALUES ('2');       -- lossless, so it converts
-- expect error
INSERT INTO tight VALUES ('three');

-- Never store money as floating point; store whole cents.
SELECT 0.1 + 0.2 = 0.3 AS floats_equal, 10 + 20 = 30 AS cents_equal;

CREATE TABLE owner (
    id   INTEGER PRIMARY KEY,         -- auto-assigned row number
    name TEXT NOT NULL UNIQUE
) STRICT;

CREATE TABLE pet (
    id         INTEGER PRIMARY KEY,
    owner_id   INTEGER NOT NULL REFERENCES owner (id) ON DELETE CASCADE,
    name       TEXT NOT NULL,
    cost_cents INTEGER NOT NULL CHECK (cost_cents >= 0),
    cost_eur   TEXT GENERATED ALWAYS AS (printf('%.2f', cost_cents / 100.0))
) STRICT;

-- Foreign keys are OFF unless each connection asks for them.
PRAGMA foreign_keys = ON;

INSERT INTO owner (name) VALUES ('Aoife'), ('Brian');
INSERT INTO pet (owner_id, name, cost_cents) VALUES (1, 'Rex', 4550), (2, 'Tom', 900);

-- expect error
INSERT INTO pet (owner_id, name, cost_cents) VALUES (99, 'Ghost', 1);
-- expect error
INSERT INTO pet (owner_id, name, cost_cents) VALUES (1, 'Debt', -1);
-- expect error
INSERT INTO owner (name) VALUES ('Brian');

DELETE FROM owner WHERE name = 'Aoife';   -- Rex goes too (CASCADE)
SELECT name, cost_eur FROM pet;

-- Try it: add a CHECK that stops a pet having an empty name.
