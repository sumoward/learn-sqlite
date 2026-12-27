-- What if the NCS subsidy drops? A VALUES list of scenarios cross-joined
-- with current totals: no schema change, no spreadsheet.
WITH scenarios (label, subsidy_fraction) AS (
    VALUES ('as-is', 1.0), ('-25% subsidy', 0.75),
           ('-50% subsidy', 0.5), ('no subsidy', 0.0)
),
totals AS (
    SELECT SUM(gross_cents) AS gross, SUM(subsidy_cents) AS subsidy
    FROM charge
)
SELECT
    s.label,
    printf('%.2f', t.gross / 100.0) AS gross_eur,
    printf('%.2f', t.subsidy * s.subsidy_fraction / 100.0) AS subsidy_eur,
    printf('%.2f', (t.gross - t.subsidy * s.subsidy_fraction) / 100.0)
        AS family_pays_eur
FROM scenarios s CROSS JOIN totals t
ORDER BY s.subsidy_fraction DESC;
