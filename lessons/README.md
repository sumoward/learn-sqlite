# Lessons

Ten short SQL files, read and run in order. Each is self-contained and uses a
throwaway in-memory database. From the repository root (SQLite 3.38+):

```sh
sqlite3 -box :memory: < lessons/01-tables-select-and-null.sql
```

Statements under an `-- expect error` comment are meant to fail: read the
message, since seeing the database refuse bad data is part of the lesson.
(`sqlite3` therefore exits non-zero for those files.)

1. [Tables, SELECT and NULL](01-tables-select-and-null.sql)
2. [Types, constraints and keys](02-types-and-constraints.sql)
3. [Joins and aggregates](03-joins-and-aggregates.sql)
4. [CTEs and recursion](04-ctes-and-recursion.sql)
5. [Window functions](05-window-functions.sql)
6. [Views and triggers](06-views-and-triggers.sql)
7. [Transactions, UPSERT and RETURNING](07-transactions-and-upsert.sql)
8. [Indexes and query plans](08-indexes-and-query-plans.sql)
9. [JSON](09-json.sql)
10. [Parameters, migrations and the ledger](10-parameters-migrations-and-the-ledger.sql)

## What SQL is good at, and what it is not

Good: asking questions of related data, keeping rules next to the data, and
changing many rows atomically. SQLite adds a whole database in one file with
no server. Less good: long procedural logic, user interfaces, and many
processes writing at once (SQLite allows one writer at a time).
