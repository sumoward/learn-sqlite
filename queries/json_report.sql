-- The whole reconciliation as one JSON document, built by SQLite itself
-- (json_object / json_group_array are in the standard build). Handy for
-- feeding a dashboard or another tool without an export script. json() keeps the
-- subquery results as arrays; SQLite 3.55 otherwise embeds them as quoted text.
SELECT json_object(
    'generated_at', datetime('now'),
    'children', json((
        SELECT json_group_array(json_object(
            'child', child,
            'balance_cents', balance_cents,
            'balance_eur', printf('%.2f', balance_cents / 100.0)
        )) FROM v_child_balance
    )),
    'periods', json((
        SELECT json_group_array(json_object(
            'period', period,
            'kind', kind,
            'balance_cents', balance_cents
        )) FROM v_period_reconciliation
    )),
    'total_balance_cents', (
        SELECT COALESCE(SUM(balance_cents), 0) FROM v_charge_balance
    ),
    'unallocated_payments', (
        SELECT COUNT(*) FROM v_unallocated_payment
    )
) AS report_json;
