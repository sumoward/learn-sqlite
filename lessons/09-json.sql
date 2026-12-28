-- Lesson 9: JSON, in and out. Built in since SQLite 3.38.

CREATE TABLE event (id INTEGER PRIMARY KEY, body TEXT NOT NULL CHECK (json_valid(body)));
INSERT INTO event (body) VALUES
    ('{"type":"signup","user":{"name":"Ann"},"tags":["web","beta"]}'),
    ('{"type":"login","user":{"name":"Ben"},"tags":[]}');

-- expect error
INSERT INTO event (body) VALUES ('{oops');

-- ->> extracts a value using a JSON path.
SELECT body ->> '$.type' AS type, body ->> '$.user.name' AS name FROM event;

-- json_each turns an array into rows you can join and group.
SELECT e.body ->> '$.user.name' AS name, t.value AS tag
FROM event e, json_each(e.body, '$.tags') AS t
ORDER BY t.value;

-- And back out: build a document from rows.
SELECT json_group_array(
           json_object('name', body ->> '$.user.name', 'type', body ->> '$.type')
       ) AS doc
FROM event;

-- Index a JSON field like any other expression.
CREATE INDEX idx_event_type ON event (body ->> '$.type');
EXPLAIN QUERY PLAN SELECT id FROM event WHERE body ->> '$.type' = 'login';

-- Try it: count events per tag, keeping events that have no tags.
