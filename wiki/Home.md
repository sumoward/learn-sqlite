# Learn SQLite — Kids Inc fees ledger

Day 11 of the learn-repo series (2026-12-27). The sample app is a fees
ledger for school childcare: gross fees, NCS subsidies, camp fees,
deposits and payments reconciled in pure SQL, with a thin shell wrapper
around the `sqlite3` CLI. No server, no ORM, money in integer cents.

The sample data is illustrative and built so total outstanding is exactly
€224.70; the shortfall explainer report rebuilds that number line by line
with a window-function running total.

## Start here

1. `README.md` in the repo — quick start, schema rules, report list.
2. `./bin/kidsinc-ledger init && ./bin/kidsinc-ledger seed`
3. `./bin/kidsinc-ledger report shortfall_explainer`
4. `./examples/demo.sh` — everything on a throwaway database.
5. `python3 -m unittest discover -s tests` — 25 tests, stdlib only.

## Pages

- [Ideas](Ideas) — extension ideas found while building.
- [AI-Lessons-Learned](AI-Lessons-Learned) — what the AI got wrong, what
  SQLite taught.
- [Build-Log](Build-Log) — how Day 11 actually went.
