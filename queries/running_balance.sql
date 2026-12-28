-- Chronological ledger: each charge's net amount, the change since the
-- previous charge (LAG), and the cumulative net billed per child
-- (SUM ... OVER with PARTITION BY).
SELECT
    child,
    due_on,
    description,
    printf('%.2f', net_cents / 100.0) AS net_eur,
    -- printf turns NULL into '0.00', so the first row needs the CASE.
    CASE WHEN LAG(net_cents) OVER w IS NOT NULL THEN
        printf('%.2f', (net_cents - LAG(net_cents) OVER w) / 100.0)
    END AS change_eur,
    printf('%.2f', SUM(net_cents) OVER (
        PARTITION BY child ORDER BY due_on, charge_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) / 100.0) AS cumulative_net_eur,
    status
FROM v_charge_balance
WINDOW w AS (PARTITION BY child ORDER BY due_on, charge_id)
ORDER BY child, due_on, charge_id;
