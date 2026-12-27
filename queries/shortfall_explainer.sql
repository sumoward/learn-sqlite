-- "Why do we owe EUR 224.70?" -- every charge still carrying a balance,
-- with a running total (window function) so the shortfall builds up line
-- by line instead of arriving as one unexplained number.
SELECT
    due_on,
    child,
    period,
    description,
    printf('%.2f', balance_cents / 100.0) AS balance_eur,
    printf('%.2f', SUM(balance_cents) OVER (
        ORDER BY due_on, charge_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) / 100.0) AS running_total_eur,
    RANK() OVER (ORDER BY balance_cents DESC) AS biggest_first_rank
FROM v_charge_balance
WHERE balance_cents > 0
ORDER BY due_on, charge_id;
