-- Monthly cashflow. FILTER (WHERE ...) gives conditional aggregates in one
-- pass; strftime buckets ISO dates. Charges and payments are UNIONed into
-- one event stream first -- a CTE keeps that readable.
-- Note SUM(SUM(...)) OVER: the inner SUM is the GROUP BY aggregate, the
-- outer is the window. Writing SUM(billed-paid) OVER here would silently
-- use a bare column from an arbitrary row of each group (SQLite allows
-- bare columns in aggregate queries) and produce a plausible wrong total.
WITH events AS (
    SELECT strftime('%Y-%m', due_on)  AS month, net_cents AS billed, 0 AS paid, 'charge' AS source
    FROM charge
    UNION ALL
    SELECT strftime('%Y-%m', paid_on), 0, amount_cents, 'payment'
    FROM payment
)
SELECT
    month,
    printf('%.2f', SUM(billed) / 100.0) AS billed_net_eur,
    printf('%.2f', SUM(paid) / 100.0)   AS paid_eur,
    printf('%.2f', SUM(billed - paid) / 100.0) AS month_gap_eur,
    printf('%.2f', SUM(SUM(billed - paid)) OVER (ORDER BY month) / 100.0)
        AS cumulative_gap_eur,
    COUNT(*) FILTER (WHERE source = 'payment') AS payments,
    COUNT(*) FILTER (WHERE source = 'charge')  AS charges
FROM events
GROUP BY month
ORDER BY month;
