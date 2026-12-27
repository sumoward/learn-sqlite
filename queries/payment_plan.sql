-- Split the outstanding balance into weekly instalments of at most
-- EUR 50.00. A recursive CTE generates the schedule; the final instalment
-- takes the remainder so the plan sums exactly to the balance.
-- Parentheses matter: in SQLite || binds tighter than *, so
-- '+' || (n - 1) * 7 || ' days' builds an invalid modifier and date()
-- quietly returns NULL instead of erroring.
WITH RECURSIVE
outstanding (total_cents) AS (
    SELECT COALESCE(SUM(balance_cents), 0) FROM v_charge_balance
),
plan (instalment, amount_cents, remaining_cents) AS (
    SELECT 1,
           MIN(5000, total_cents),
           total_cents - MIN(5000, total_cents)
    FROM outstanding WHERE total_cents > 0
    UNION ALL
    SELECT instalment + 1,
           MIN(5000, remaining_cents),
           remaining_cents - MIN(5000, remaining_cents)
    FROM plan WHERE remaining_cents > 0
)
SELECT
    instalment,
    date('now', '+' || ((instalment - 1) * 7) || ' days') AS pay_on,
    printf('%.2f', amount_cents / 100.0)    AS amount_eur,
    printf('%.2f', remaining_cents / 100.0) AS remaining_after_eur
FROM plan;
