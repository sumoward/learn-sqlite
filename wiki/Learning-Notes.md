# Learning notes

Coming from JavaScript, Java, Python or Ruby, this is what is different.

## What SQL and SQLite are good at

- You describe the result, not the loop. Joins, grouping, running totals and
  ranking are each a line or two.
- Rules live with the data. A constraint holds for every program that writes.
- Changes are atomic.
- SQLite is a library and a single file: no server to run.

Reach for something else for long procedural logic, user interfaces, or
heavy concurrent writing (SQLite allows one writer at a time).

## Habits to pick up

- Think in sets of rows. If you want a loop, look for a join, a window
  function or a recursive CTE.
- `NULL` is "unknown": use `IS NULL`, and remember `<>` skips it.
- Use `STRICT` tables and integer cents.
- Bind parameters; never glue user input into SQL.
- Check `EXPLAIN QUERY PLAN` before and after adding an index.

## SQLite quirks worth knowing

- Foreign keys are off until each connection runs `PRAGMA foreign_keys = ON`.
- Ordinary columns accept any type.
- Aggregate queries may select bare columns, giving plausible wrong answers.
- `date()` returns `NULL` for a bad modifier and rolls `2027-02-30` over
  into March instead of failing.
- `||` binds tighter than `*`.
- A `BEFORE INSERT` trigger does not guard `UPDATE`.
- `INSERT OR REPLACE` deletes the old row, so `ON DELETE CASCADE` fires.
