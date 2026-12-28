-- What if the NCS subsidy drops? A VALUES list of scenarios cross-joined
-- with current totals: no schema change, no spreadsheet.
WITH scenarios (label, subsidy_fraction) AS (
    VALUES ('as-is', 1.0), ('-25% subsidy', 0.75),
           ('-50% subsidy', 0.5), ('no subsidy', 0.0)
),
totals AS (
    SELECT SUM(gross_cents) AS gross, SUM(subsidy_cents) AS subsidy
    FROM charge
),
-- Round once to whole cents so subsidy + family pays always equals gross.
applied AS (
    SELECT label, subsidy_fraction, gross,
           CAST(ROUND(subsidy * subsidy_fraction) AS INTEGER) AS subsidy
    FROM scenarios CROSS JOIN totals
)
SELECT
    label,
    printf('%.2f', gross / 100.0)             AS gross_eur,
    printf('%.2f', subsidy / 100.0)           AS subsidy_eur,
    printf('%.2f', (gross - subsidy) / 100.0) AS family_pays_eur
FROM applied
ORDER BY subsidy_fraction DESC;
