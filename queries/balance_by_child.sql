-- Balance per child, euros formatted from integer cents with printf.
SELECT
    child,
    charges,
    printf('%.2f', gross_cents / 100.0)     AS gross_eur,
    printf('%.2f', subsidy_cents / 100.0)   AS subsidy_eur,
    printf('%.2f', net_cents / 100.0)       AS net_eur,
    printf('%.2f', allocated_cents / 100.0) AS paid_eur,
    printf('%.2f', balance_cents / 100.0)   AS balance_eur
FROM v_child_balance
ORDER BY child;
