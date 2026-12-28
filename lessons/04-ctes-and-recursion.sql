-- Lesson 4: common table expressions (WITH) and recursion.

CREATE TABLE staff (id INTEGER PRIMARY KEY, name TEXT, boss_id INTEGER);
INSERT INTO staff VALUES
    (1, 'Ada', NULL), (2, 'Grace', 1), (3, 'Edsger', 1), (4, 'Barbara', 2);

-- A CTE names a query so the next one reads top to bottom.
WITH reports AS (
    SELECT boss_id, COUNT(*) AS n
    FROM staff
    WHERE boss_id IS NOT NULL
    GROUP BY boss_id
)
SELECT s.name, r.n AS direct_reports
FROM reports r
JOIN staff s ON s.id = r.boss_id
ORDER BY r.n DESC;

-- WITH RECURSIVE: a starting row, UNION ALL, then a step that reads the
-- CTE itself until it produces nothing. This is SQL's loop.
WITH RECURSIVE chain (id, name, depth, path) AS (
    SELECT id, name, 0, name FROM staff WHERE boss_id IS NULL
    UNION ALL
    SELECT s.id, s.name, c.depth + 1, c.path || ' > ' || s.name
    FROM staff s
    JOIN chain c ON s.boss_id = c.id
)
SELECT depth, path FROM chain ORDER BY path;

-- Generate rows that are in no table, such as a run of dates.
WITH RECURSIVE week (day) AS (
    VALUES ('2027-02-26')
    UNION ALL
    SELECT date(day, '+1 day') FROM week WHERE day < '2027-03-02'
)
SELECT day FROM week;

-- Gotcha: || binds tighter than *, so bracket the arithmetic. A malformed
-- date modifier is not an error; date() just returns NULL.
SELECT date('2027-01-01', '+' || 2 * 7 || ' days')   AS unbracketed,
       date('2027-01-01', '+' || (2 * 7) || ' days') AS bracketed;

-- Try it: the first ten Fibonacci numbers with WITH RECURSIVE.
