-- 001_init.sql -- Kids Inc fees ledger: core tables.
--
-- Design rules demonstrated here:
--   * Money is integer cents, never REAL. 22470 means EUR 224.70.
--   * STRICT tables (SQLite >= 3.37) reject text sneaking into an INT column.
--   * CHECK constraints keep impossible rows out at write time.
--   * A GENERATED column makes net = gross - subsidy impossible to desync.
--   * Foreign keys are declared here but only *enforced* when each
--     connection runs PRAGMA foreign_keys = ON (see bin/kidsinc-ledger).

PRAGMA foreign_keys = ON;

CREATE TABLE child (
    id          INTEGER PRIMARY KEY,
    name        TEXT NOT NULL UNIQUE,
    class_group TEXT NOT NULL DEFAULT ''
) STRICT;

CREATE TABLE service_period (
    id        INTEGER PRIMARY KEY,
    label     TEXT NOT NULL UNIQUE,
    kind      TEXT NOT NULL CHECK (kind IN ('term', 'camp', 'inservice', 'other')),
    starts_on TEXT NOT NULL CHECK (date(starts_on) IS NOT NULL),
    ends_on   TEXT NOT NULL CHECK (date(ends_on) IS NOT NULL),
    CHECK (ends_on >= starts_on)
) STRICT;

CREATE TABLE charge (
    id            INTEGER PRIMARY KEY,
    child_id      INTEGER NOT NULL REFERENCES child (id) ON DELETE RESTRICT,
    period_id     INTEGER NOT NULL REFERENCES service_period (id) ON DELETE RESTRICT,
    description   TEXT NOT NULL,
    gross_cents   INTEGER NOT NULL CHECK (gross_cents >= 0),
    subsidy_cents INTEGER NOT NULL DEFAULT 0
                  CHECK (subsidy_cents >= 0 AND subsidy_cents <= gross_cents),
    -- Stored generated column: computed by SQLite, cannot be written directly.
    net_cents     INTEGER GENERATED ALWAYS AS (gross_cents - subsidy_cents) STORED,
    due_on        TEXT NOT NULL CHECK (date(due_on) IS NOT NULL),
    UNIQUE (child_id, period_id, description)
) STRICT;

-- The NCS (National Childcare Scheme) award behind a charge's subsidy.
-- Kept separate so the hourly arithmetic can be audited against subsidy_cents.
CREATE TABLE subsidy_claim (
    id              INTEGER PRIMARY KEY,
    charge_id       INTEGER NOT NULL UNIQUE REFERENCES charge (id) ON DELETE CASCADE,
    scheme          TEXT NOT NULL DEFAULT 'NCS',
    reference       TEXT NOT NULL UNIQUE,
    hours_per_week  REAL NOT NULL CHECK (hours_per_week > 0),
    rate_cents      INTEGER NOT NULL CHECK (rate_cents >= 0),
    weeks           INTEGER NOT NULL CHECK (weeks > 0),
    -- What the award arithmetic says the subsidy should be, in cents.
    expected_cents  INTEGER GENERATED ALWAYS AS
                    (CAST(ROUND(hours_per_week * rate_cents * weeks) AS INTEGER)) STORED
) STRICT;

CREATE TABLE payment (
    id           INTEGER PRIMARY KEY,
    paid_on      TEXT NOT NULL CHECK (date(paid_on) IS NOT NULL),
    amount_cents INTEGER NOT NULL CHECK (amount_cents > 0),
    method       TEXT NOT NULL DEFAULT 'card'
                 CHECK (method IN ('card', 'transfer', 'cash', 'other')),
    reference    TEXT NOT NULL UNIQUE,
    note         TEXT NOT NULL DEFAULT ''
) STRICT;

-- A payment can cover several charges; a charge can be paid in instalments.
CREATE TABLE payment_allocation (
    payment_id   INTEGER NOT NULL REFERENCES payment (id) ON DELETE CASCADE,
    charge_id    INTEGER NOT NULL REFERENCES charge (id) ON DELETE RESTRICT,
    amount_cents INTEGER NOT NULL CHECK (amount_cents > 0),
    PRIMARY KEY (payment_id, charge_id)
) STRICT;

CREATE INDEX idx_charge_child_due   ON charge (child_id, due_on);
CREATE INDEX idx_charge_period      ON charge (period_id);
CREATE INDEX idx_allocation_charge  ON payment_allocation (charge_id);
CREATE INDEX idx_payment_paid_on    ON payment (paid_on);

PRAGMA user_version = 1;
