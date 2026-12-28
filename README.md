# Learn SQLite — Kids Inc fees ledger

I use this repository as my learning and showcase space for SQLite. The
sample app is a **fees ledger** for school childcare (Kids Inc) reconciling
gross fees, National Childcare Scheme (NCS) subsidies, deposits, camp fees
and payments — the kind of household arithmetic that otherwise lives in
email threads and half-remembered shortfalls.

Everything substantive is SQL. A tiny shell wrapper picks files and formats
output; there is no server, no ORM, and no dependency beyond the `sqlite3`
CLI. It needs SQLite 3.38 or newer (3.37 has `STRICT` tables but a bug that
rejects the sample data). Money is integer cents throughout, so
`22470` means €224.70 and rounding never drifts.

The seed data is illustrative (invented children and amounts, modelled on
the shape of real paperwork) and is built so total outstanding is exactly
**€224.70** — `queries/shortfall_explainer.sql` shows, line by line with a
running total, where that number comes from.

## Learn the language

Start with [`lessons/`](lessons/): ten short SQL files covering queries and
`NULL`, constraints, joins, recursive CTEs, window functions, triggers,
transactions, query plans, JSON and parameters.

```sh
sqlite3 -box :memory: < lessons/05-window-functions.sql
```

SQL is good at asking questions of related data, keeping rules next to that
data and changing many rows atomically; SQLite puts all of it in one file
with no server. It is a poor fit for long procedural logic, user interfaces
or many simultaneous writers.

## Quick start

```sh
./bin/kidsinc-ledger init          # create kidsinc.db, or upgrade it
./bin/kidsinc-ledger seed          # load illustrative sample data
./bin/kidsinc-ledger reports       # list reports
./bin/kidsinc-ledger report shortfall_explainer
./bin/kidsinc-ledger report        # default: balance_by_child
./bin/kidsinc-ledger sql "SELECT * FROM v_unallocated_payment;"
```

`KIDSINC_DB=/path/to.db` overrides the database location. Or skip the
wrapper entirely — it is just SQL files:

```sh
sqlite3 kidsinc.db < schema/001_init.sql
sqlite3 kidsinc.db < schema/002_views_triggers.sql
sqlite3 kidsinc.db < schema/003_guard_updates.sql
sqlite3 kidsinc.db < seed/sample_data.sql
sqlite3 -header -column kidsinc.db < queries/balance_by_child.sql
```

## Demo

`./examples/demo.sh` runs the whole flow on a throwaway database.
It ignores `KIDSINC_DB`, so it never touches your ledger.
Captured output: [`examples/demo-output.txt`](examples/demo-output.txt).

```text
== shortfall_explainer ==
due_on      child    period              description                     balance_eur  running_total_eur  biggest_first_rank
----------  -------  ------------------  ------------------------------  -----------  -----------------  ------------------
2027-01-20  Child B  2027-february-camp  February camp                   51.84        51.84              3
2027-02-01  Child A  2027-spring-term    Spring term deposit instalment  86.43        138.27             1
2027-02-01  Child B  2027-spring-term    Spring term deposit instalment  86.43        224.70             1
```

## What the schema enforces

1. **STRICT tables** — text cannot sneak into an integer-cents column.
2. **CHECK constraints** — subsidy never exceeds gross; dates must parse
   (`date(x) IS NOT NULL`); period end is not before its start. Triggers
   tighten dates to real `YYYY-MM-DD` values, since `date()` alone also
   accepts `2027-02-30` and `12:00`.
3. **Generated columns** — `charge.net_cents` is always
   `gross_cents - subsidy_cents`, computed by SQLite, unwritable directly.
4. **Foreign keys** with deliberate `ON DELETE RESTRICT`/`CASCADE` choices
   (a child with charges cannot be deleted; allocations die with their
   payment). Enforcement needs `PRAGMA foreign_keys = ON` per connection —
   the wrapper and tests both set it. The wrapper also sets
   `PRAGMA recursive_triggers = ON`, without which a payment removed by
   `INSERT OR REPLACE` is not audited; set both if you use `sqlite3` directly.
5. **Triggers** for cross-row rules a CHECK cannot express: allocations
   against a charge cannot exceed its net amount and allocations from a
   payment cannot exceed the payment, whether rows are inserted or updated;
   every payment insert, update and delete is audit-logged.
6. **Views** keep balance arithmetic in one place: `v_charge_balance`
   (with paid/part-paid/unpaid/covered-by-subsidy status),
   `v_child_balance`, `v_period_reconciliation`, `v_subsidy_check`
   (NCS award arithmetic vs subsidy actually applied — the sample plants a
   30-cent variance for it to catch) and `v_unallocated_payment`.

## Reports (`queries/`)

1. `balance_by_child` — gross/subsidy/net/paid/balance per child.
2. `shortfall_explainer` — outstanding charges with a window-function
   running total and `RANK()` biggest-first.
3. `running_balance` — cumulative net billed per child, `LAG()` change
   since previous charge, named `WINDOW` clause.
4. `monthly_cashflow` — CTE event stream, `strftime` month buckets,
   `FILTER (WHERE ...)` conditional counts, cumulative gap.
5. `subsidy_cliff` — what-if scenarios from a `VALUES` CTE cross-joined
   with current totals: as-is, −25%, −50%, no subsidy.
6. `payment_plan` — recursive CTE splitting the balance into weekly
   instalments of at most €50, remainder in the last one.
7. `json_report` — the whole reconciliation as one JSON document via
   `json_object`/`json_group_array`, built by SQLite itself.
8. `explain_balance_lookup` — `EXPLAIN QUERY PLAN` proving the
   `(child_id, due_on)` index serves the per-child lookup.

`examples/import_payment.sql` shows idempotent import with
`INSERT ... ON CONFLICT (reference) DO UPDATE ... RETURNING` (UPSERT):
re-importing a receipt updates its note instead of double-counting.

Migrations are numbered SQL files tracked with `PRAGMA user_version`
(1 = tables/indexes, 2 = views/triggers/audit, 3 = update and date guards).
`init` applies only the newer ones, each in a transaction, so running it on
an existing ledger upgrades it in place (rows already stored are not
re-checked). The database runs in WAL mode so a report can read while a
payment is being written, and `init` creates it readable by its owner only.
Reports run with `PRAGMA query_only`.

## Tests

58 tests. SQLite ships no test framework for application SQL, so the
harness is Python's standard-library `unittest`:

```sh
python3 -m unittest discover -s tests -v
```

`test_ledger.py` covers the schema and reports against a fresh in-memory
database, `test_cli.py` drives the wrapper and demo, and `test_lessons.py`
runs every lesson. The last two need the `sqlite3` CLI on `PATH`.
CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) runs them, plus
`shellcheck` and the demo, on Ubuntu 24.04 with its own SQLite, 3.38.0 and
3.53.0.

## Layout

```text
bin/kidsinc-ledger                 CLI wrapper (init/seed/report/sql/shell)
bin/connection.sql                 per-connection settings for scripts
lessons/                           ten runnable lessons
schema/001_init.sql                tables, constraints, indexes
schema/002_views_triggers.sql      views, guard triggers, audit log
schema/003_guard_updates.sql       update and date guards, fuller audit
seed/sample_data.sql               illustrative data (outstanding = €224.70)
queries/*.sql                      eight reports (see above)
examples/demo.sh                   end-to-end demo on a throwaway DB
examples/demo-output.txt           captured demo output
examples/import_payment.sql        idempotent UPSERT import
tests/                             unittest suites, stdlib only
wiki/                              wiki page sources
```

## Documentation

- Wiki: https://github.com/sumoward/learn-sqlite/wiki
- AI lessons learned: https://github.com/sumoward/learn-sqlite/wiki/AI-Lessons-Learned

Seed pages for the wiki are kept in [`wiki/`](wiki/) in this repository
until they are published to the GitHub wiki.

## Notes

- Sample data only: no real children's names, references or amounts.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Participation is covered by
[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md). For security issues, see
[SECURITY.md](SECURITY.md). Accessibility: [ACCESSIBILITY.md](ACCESSIBILITY.md).

## Licence

MIT — see [LICENSE](LICENSE).
