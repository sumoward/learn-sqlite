# AI Lessons Learned — SQLite

What the AI got wrong, and what SQLite taught, on Day 11 (2026-12-27).

## What the AI got wrong

1. **Bare-column window aggregate.** The monthly cashflow report first
   wrote `SUM(billed - paid) OVER (ORDER BY month)` in a `GROUP BY` query.
   SQLite permits bare columns in aggregate queries, so instead of
   erroring it silently used `billed`/`paid` from an arbitrary row of each
   group and produced a plausible-looking cumulative gap of €526.43
   instead of €214.70. The fix is `SUM(SUM(billed - paid)) OVER (...)` —
   inner SUM for the group, outer for the window. A stricter engine would
   have rejected the first version; SQLite's permissiveness is a feature
   you have to defend yourself against, ideally with a test that knows
   the right total.
2. **Operator precedence: `||` binds tighter than `*`.** The payment plan
   built its date modifier as `'+' || (instalment - 1) * 7 || ' days'`.
   Concatenation happens before multiplication, producing an invalid
   modifier, and `date()` quietly returned NULL — empty column, no error.
   Parenthesise: `'+' || ((instalment - 1) * 7) || ' days'`. Silent NULLs
   from bad date modifiers are a recurring SQLite footgun.
3. **Hand arithmetic for the planted variance.** The February subsidy
   claim was meant to disagree with the applied subsidy by 30 cents, but
   the first numbers (8.0 × 401 × 3 = 9624 vs 9630 applied) disagreed by
   6. The test caught it; the rate became 400 so 8 × 400 × 3 = 9600.
   Even fixture numbers need a test, especially deliberately-wrong ones.
4. **Assuming the demo output was clean.** `PRAGMA journal_mode = WAL`
   prints `wal` to stdout, which landed in the captured demo output.
   Pragmas that return rows behave like queries — redirect or consume
   them.

## What SQLite taught

1. **Constraints are the application logic.** STRICT tables, CHECKs,
   generated columns, foreign keys and two guard triggers mean whole
   classes of bad state (subsidy > gross, over-allocation, text in a
   cents column) are unrepresentable, not merely validated against.
2. **Foreign keys are opt-in per connection.** Declaring them is not
   enough; every connection needs `PRAGMA foreign_keys = ON`, for
   backwards-compatibility reasons. The wrapper and the test harness both
   set it, and a test proves enforcement is live.
3. **Integer cents + printf at the edge.** All arithmetic is exact integer
   maths; `printf('%.2f', cents / 100.0)` formats only for display.
4. **Window functions, recursive CTEs and JSON are all in the box.**
   Running totals, RANK, LAG, a recursive payment-plan generator, FILTER
   aggregates, UPSERT ... RETURNING and json_object/json_group_array
   needed no extensions on a stock 3.45 build.
5. **`PRAGMA user_version` is a migration system** for a one-file app:
   numbered SQL files, version stamped at the end of each.
6. **EXPLAIN QUERY PLAN is the honest index check** — the test asserts the
   `(child_id, due_on)` index name appears in the plan rather than
   trusting that an index exists.

## What a second review found

The first version passed its 25 tests. A review that ran it in more places,
and tried to break it, found more. Each item has a regression test.

1. **The demo could delete a real ledger.** It reused an inherited
   `KIDSINC_DB` and removed that file on exit. Scratch scripts must choose
   their own paths.
2. **"3.37+" was never run.** On 3.37.2 the seed fails with `cannot store
   REAL value in REAL column`. A version floor is a claim to test in CI.
3. **On SQLite 3.53.0 the wrapper did nothing and reported success,** because
   `-bail` with `-cmd` exits before the SQL. Test the CLI, not only the SQL
   through Python, and test more than one version.
4. **Only `INSERT` was guarded.** An `UPDATE` could over-allocate a payment.
5. **A check that looks strict may not be.** `date(x) IS NOT NULL` accepted
   `2027-02-30`.
6. **`user_version` was written but never read,** so there was no upgrade
   path: a second `init` just failed on the existing tables.
