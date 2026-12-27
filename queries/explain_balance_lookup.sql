-- EXPLAIN QUERY PLAN: prove the (child_id, due_on) index is used for the
-- per-child lookup instead of scanning the whole charge table.
EXPLAIN QUERY PLAN
SELECT id, description, net_cents
FROM charge
WHERE child_id = 1
ORDER BY due_on;
