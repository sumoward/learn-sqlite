# Build Log — Day 11, learn-sqlite (2026-12-27)

1. Verified live repo first: head `c20e698`, scaffold only (README,
   licence, community files, wiki seeds), `ACCESSIBILITY.md` already
   added by the community-standards fill job on 2026-12-20. No sample app
   yet, so no duplication risk.
2. Designed the ledger around integer cents: `child`, `service_period`,
   `charge` (generated `net_cents`), `subsidy_claim` (NCS award
   arithmetic), `payment`, `payment_allocation`, plus `audit_log`.
   Sample data (invented children/amounts) engineered so outstanding is
   exactly €224.70.
3. Migration 002 added five views and three triggers (two allocation
   guards, one audit). Eight report queries cover window functions,
   recursive CTEs, FILTER aggregates, VALUES scenarios, JSON output and
   EXPLAIN QUERY PLAN.
4. Tests first run: 23/25. Failures were real: a bare-column window
   aggregate giving €526.43 instead of €214.70, and the planted subsidy
   variance being 6 cents instead of 30. Both fixed in the SQL/seed, not
   the tests. A third bug — `||` binding tighter than `*`, making
   `date()` return NULL in the payment plan — showed up in demo output.
5. Final: 25/25 tests pass on SQLite 3.45.1 / Python 3.12 stdlib harness;
   demo captured to `examples/demo-output.txt`.
6. Community standards: README rewritten for the app; LICENSE,
   CODE_OF_CONDUCT (untouched), CONTRIBUTING, SECURITY, ACCESSIBILITY and
   issue/PR templates were already present from scaffolding/fill job.
   CI staged at `docs/github-actions-ci.yml` (GitHub App lacks workflows
   permission). Wiki pages written to `wiki/` in-repo; publishing to the
   GitHub wiki UI and About/topics are not exposed by the connector.
7. Next: Day 12, learn-python — FOI evidence pack builder.
8. Review: fixed the faults listed in
   [AI-Lessons-Learned](AI-Lessons-Learned), added migration 003, ten
   lessons, CLI and lesson tests (58 tests in all) and CI in
   `.github/workflows/`.
