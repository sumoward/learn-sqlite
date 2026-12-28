-- Lesson 5: window functions, SQL's best trick.
--
-- GROUP BY collapses rows. OVER (...) computes across rows but keeps them.

CREATE TABLE run (day TEXT, runner TEXT, km INTEGER);
INSERT INTO run VALUES
    ('2027-01-01', 'Ann', 5), ('2027-01-03', 'Ann', 8), ('2027-01-05', 'Ann', 6),
    ('2027-01-02', 'Ben', 8), ('2027-01-04', 'Ben', 3);

-- PARTITION BY restarts per runner; ORDER BY inside OVER makes it a running
-- total.
SELECT runner, day, km,
       SUM(km) OVER (PARTITION BY runner ORDER BY day) AS total_so_far,
       SUM(km) OVER (PARTITION BY runner)              AS runner_total
FROM run
ORDER BY runner, day;

-- LAG looks at the previous row. A named WINDOW avoids repetition.
SELECT runner, day, km, km - LAG(km) OVER w AS change
FROM run
WINDOW w AS (PARTITION BY runner ORDER BY day)
ORDER BY runner, day;

-- RANK leaves gaps after ties, DENSE_RANK does not, ROW_NUMBER never ties.
SELECT runner, km,
       RANK()       OVER (ORDER BY km DESC) AS rnk,
       DENSE_RANK() OVER (ORDER BY km DESC) AS dense,
       ROW_NUMBER() OVER (ORDER BY km DESC, day) AS row_no
FROM run
ORDER BY row_no;

-- A frame picks which neighbours count: here a moving average of two runs.
SELECT day, km,
       AVG(km) OVER (ORDER BY day ROWS BETWEEN 1 PRECEDING AND CURRENT ROW)
           AS moving_avg
FROM run
ORDER BY day;

-- Window over an aggregate: the inner SUM belongs to GROUP BY, the outer
-- one to the window.
SELECT runner, SUM(km) AS km, SUM(SUM(km)) OVER (ORDER BY runner) AS cumulative
FROM run
GROUP BY runner
ORDER BY runner;

-- Try it: each runner's longest run using ROW_NUMBER in a CTE.
