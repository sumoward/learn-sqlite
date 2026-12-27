# Ideas

Extension ideas found while building the Kids Inc fees ledger:

1. **CSV import with `.import`** — load a provider statement into a staging
   table, then UPSERT into `charge`/`payment` on natural keys, with a
   reconciliation view listing rows that matched nothing.
2. **FTS5 over notes and emails** — full-text search across payment notes
   and pasted provider emails ("which email mentioned the deposit?").
3. **Due-date reminders** — a query for balances due within 7 days feeding
   a calendar file or a WhatsApp-ready summary; overdue status needs a
   parameterised "as of" date to stay testable.
4. **Sibling discount / multi-child rules** — model percentage discounts
   as a second generated column and see where CHECK constraints stop being
   enough.
5. **Litestream / backup drill** — continuous replication of the single
   file to object storage, plus a restore test; the one-file database
   makes this almost free.
6. **Datasette front end** — publish the views as a browsable site with
   facets, no application code.
7. **Generated calendar table** — a recursive CTE date spine joined
   against charges to show daily/weekly cashflow including zero days.
8. **Partial indexes** — `CREATE INDEX ... WHERE balance > 0` is not
   possible on a view; try a materialised balance table maintained by
   triggers and compare.
9. **Virtual table for the bank CSV** — read statements in place with a
   CSV virtual table instead of importing them.
10. **Property tests** — random charges/payments/allocations, asserting
    balances never go negative and allocations never exceed either side.
