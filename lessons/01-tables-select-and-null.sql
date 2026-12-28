-- Lesson 1: tables, SELECT and NULL.
--
-- SQL is declarative: you describe the rows you want and SQLite decides how
-- to fetch them. There are no loops in any of these queries.

CREATE TABLE language (
    name     TEXT PRIMARY KEY,
    born     INTEGER NOT NULL,
    paradigm TEXT            -- may be NULL: "we have not said"
);

INSERT INTO language (name, born, paradigm) VALUES
    ('C',       1972, 'procedural'),
    ('Erlang',  1986, 'concurrent'),
    ('Haskell', 1990, 'functional'),
    ('SQL',     1974, 'declarative'),
    ('Zig',     2016, NULL);

-- WHERE picks rows, the column list picks columns, ORDER BY sorts.
-- Without ORDER BY the row order is not guaranteed.
SELECT name, born
FROM language
WHERE born < 1990
ORDER BY born;

-- Expressions work anywhere a column does; AS names the result.
SELECT name || ' (' || born || ')' AS label, 2027 - born AS age
FROM language
ORDER BY age DESC
LIMIT 3;

-- NULL means "unknown", so comparing with it is unknown too, never true.
-- This returns no rows:
SELECT name AS never_matches FROM language WHERE paradigm = NULL;
-- Use IS NULL, and COALESCE to substitute a default.
SELECT name AS unlabelled FROM language WHERE paradigm IS NULL;
SELECT name, COALESCE(paradigm, 'unsorted') AS paradigm
FROM language
ORDER BY name;

-- The trap that follows from it: <> also skips the NULL row.
SELECT COUNT(*) AS not_functional FROM language WHERE paradigm <> 'functional';
SELECT COUNT(*) AS not_functional_or_unknown
FROM language
WHERE paradigm IS NOT 'functional';

-- Try it: list languages born after 1980, newest first.
