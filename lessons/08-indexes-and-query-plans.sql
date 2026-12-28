-- Lesson 8: indexes and EXPLAIN QUERY PLAN.
--
-- You never tell SQL how to search. You add an index and ask what it chose:
-- SCAN reads every row, SEARCH jumps to the ones needed.

CREATE TABLE visit (id INTEGER PRIMARY KEY, patient INTEGER, day TEXT, note TEXT);

WITH RECURSIVE n (i) AS (VALUES (1) UNION ALL SELECT i + 1 FROM n WHERE i < 10000)
INSERT INTO visit (patient, day, note)
SELECT i % 500, date('2027-01-01', '+' || (i % 365) || ' days'), 'note ' || i FROM n;

EXPLAIN QUERY PLAN SELECT note FROM visit WHERE patient = 42 ORDER BY day;

-- Column order matters: equality first, then the sort or range column.
CREATE INDEX idx_visit_patient_day ON visit (patient, day);
EXPLAIN QUERY PLAN SELECT note FROM visit WHERE patient = 42 ORDER BY day;

-- An index holding every column the query needs is a "covering" index.
EXPLAIN QUERY PLAN SELECT day FROM visit WHERE patient = 42;

-- Wrapping the column in a function hides it from the index...
EXPLAIN QUERY PLAN SELECT day FROM visit WHERE abs(patient) = 42;
-- ...unless you index that exact expression.
CREATE INDEX idx_visit_month ON visit (substr(day, 1, 7));
EXPLAIN QUERY PLAN SELECT COUNT(*) FROM visit WHERE substr(day, 1, 7) = '2027-03';

-- Indexes cost space and slow writes, so add them for real queries only.
-- Try it: index "note" and compare WHERE note = 'x' with WHERE note LIKE 'x%'.
