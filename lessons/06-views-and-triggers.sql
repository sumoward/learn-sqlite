-- Lesson 6: views and triggers.
--
-- A view is a saved query. A trigger is code the database runs on every
-- write, for rules a CHECK cannot express because they span rows.

CREATE TABLE room (id INTEGER PRIMARY KEY, name TEXT, seats INTEGER NOT NULL);
CREATE TABLE booking (
    id      INTEGER PRIMARY KEY,
    room_id INTEGER NOT NULL REFERENCES room (id),
    people  INTEGER NOT NULL CHECK (people > 0)
);
CREATE TABLE history (entry TEXT);

CREATE VIEW v_room_load AS
SELECT r.name, r.seats, COALESCE(SUM(b.people), 0) AS taken
FROM room r
LEFT JOIN booking b ON b.room_id = r.id
GROUP BY r.id;

CREATE TRIGGER trg_room_capacity
BEFORE INSERT ON booking
BEGIN
    SELECT RAISE(ABORT, 'room is full')
    WHERE (SELECT COALESCE(SUM(people), 0) FROM booking WHERE room_id = NEW.room_id)
          + NEW.people > (SELECT seats FROM room WHERE id = NEW.room_id);
END;

CREATE TRIGGER trg_booking_log
AFTER INSERT ON booking
BEGIN
    INSERT INTO history VALUES (printf('booked %d in room %d', NEW.people, NEW.room_id));
END;

INSERT INTO room VALUES (1, 'Snug', 4);
INSERT INTO booking (room_id, people) VALUES (1, 3);
-- expect error
INSERT INTO booking (room_id, people) VALUES (1, 2);

SELECT * FROM v_room_load;
SELECT entry FROM history;

-- The catch: a BEFORE INSERT trigger says nothing about UPDATE.
UPDATE booking SET people = 40;
SELECT name, seats, taken AS overbooked FROM v_room_load;

-- So guard every way in.
UPDATE booking SET people = 3;
CREATE TRIGGER trg_room_capacity_update
BEFORE UPDATE OF people ON booking
BEGIN
    SELECT RAISE(ABORT, 'room is full')
    WHERE (SELECT COALESCE(SUM(people), 0) FROM booking
            WHERE room_id = NEW.room_id AND id <> OLD.id)
          + NEW.people > (SELECT seats FROM room WHERE id = NEW.room_id);
END;
INSERT INTO booking (room_id, people) VALUES (1, 1);
-- expect error
UPDATE booking SET people = 40 WHERE id = 1;
SELECT name, taken AS still_within FROM v_room_load;

-- Try it: what else could overbook a room? (Moving a booking, shrinking seats.)
