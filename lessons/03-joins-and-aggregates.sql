-- Lesson 3: joins and aggregates.

CREATE TABLE author (id INTEGER PRIMARY KEY, name TEXT NOT NULL);
CREATE TABLE book (
    id        INTEGER PRIMARY KEY,
    author_id INTEGER NOT NULL REFERENCES author (id),
    title     TEXT NOT NULL,
    pages     INTEGER NOT NULL
);
INSERT INTO author VALUES (1, 'Le Guin'), (2, 'Pratchett'), (3, 'Unwritten');
INSERT INTO book (author_id, title, pages) VALUES
    (1, 'A Wizard of Earthsea', 205),
    (1, 'The Dispossessed', 341),
    (2, 'Mort', 243);

-- JOIN matches rows across tables; unmatched rows disappear.
SELECT a.name, b.title
FROM author a
JOIN book b ON b.author_id = a.id
ORDER BY a.name, b.title;

-- LEFT JOIN keeps every author. COUNT(*) counts rows, COUNT(b.id) counts
-- non-NULL values, which is what you want here.
SELECT a.name,
       COUNT(*)                  AS joined_rows,
       COUNT(b.id)               AS books,
       COALESCE(SUM(b.pages), 0) AS pages
FROM author a
LEFT JOIN book b ON b.author_id = a.id
GROUP BY a.id
ORDER BY a.name;

-- WHERE filters rows before grouping, HAVING filters groups after it.
SELECT a.name AS prolific
FROM author a
JOIN book b ON b.author_id = a.id
GROUP BY a.id
HAVING COUNT(*) > 1;

-- FILTER aggregates a subset without a second query.
SELECT COUNT(*) AS books, COUNT(*) FILTER (WHERE pages > 220) AS long_books
FROM book;

-- SQLite gotcha: it allows a "bare column" that is neither grouped nor
-- aggregated. With a single MAX or MIN it comes from that row (documented),
-- otherwise from an arbitrary row. Other databases reject it.
SELECT title AS longest, MAX(pages) AS pages FROM book;

-- Try it: average pages per author, only for authors with books.
