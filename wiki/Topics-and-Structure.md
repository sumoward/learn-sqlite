# Topics and structure

| Lesson | Where the ledger uses it |
|---|---|
| 1. [Tables, SELECT and NULL](https://github.com/sumoward/learn-sqlite/blob/master/lessons/01-tables-select-and-null.sql) | `queries/balance_by_child.sql` |
| 2. [Types, constraints and keys](https://github.com/sumoward/learn-sqlite/blob/master/lessons/02-types-and-constraints.sql) | `schema/001_init.sql` |
| 3. [Joins and aggregates](https://github.com/sumoward/learn-sqlite/blob/master/lessons/03-joins-and-aggregates.sql) | `v_charge_balance`, `queries/monthly_cashflow.sql` |
| 4. [CTEs and recursion](https://github.com/sumoward/learn-sqlite/blob/master/lessons/04-ctes-and-recursion.sql) | `queries/payment_plan.sql` |
| 5. [Window functions](https://github.com/sumoward/learn-sqlite/blob/master/lessons/05-window-functions.sql) | `queries/shortfall_explainer.sql`, `queries/running_balance.sql` |
| 6. [Views and triggers](https://github.com/sumoward/learn-sqlite/blob/master/lessons/06-views-and-triggers.sql) | `schema/002_views_triggers.sql`, `schema/003_guard_updates.sql` |
| 7. [Transactions, UPSERT, RETURNING](https://github.com/sumoward/learn-sqlite/blob/master/lessons/07-transactions-and-upsert.sql) | `examples/import_payment.sql` |
| 8. [Indexes and query plans](https://github.com/sumoward/learn-sqlite/blob/master/lessons/08-indexes-and-query-plans.sql) | `queries/explain_balance_lookup.sql` |
| 9. [JSON](https://github.com/sumoward/learn-sqlite/blob/master/lessons/09-json.sql) | `queries/json_report.sql` |
| 10. [Parameters, migrations, the ledger](https://github.com/sumoward/learn-sqlite/blob/master/lessons/10-parameters-migrations-and-the-ledger.sql) | `bin/kidsinc-ledger` |

## Layout

- `bin/kidsinc-ledger`: the wrapper, including the migration runner
- `schema/`: numbered migrations
- `seed/`: invented sample data
- `queries/`: one report per file
- `lessons/`: the lessons
- `tests/`: schema, report, CLI and lesson tests
- `examples/`: demo, its captured output, and an UPSERT import

## Data model

`child` and `service_period` are each referenced by `charge`. A `charge` may
have one `subsidy_claim`. `payment_allocation` joins `payment` to `charge`,
so one payment can cover several charges and one charge can be paid in
instalments.
