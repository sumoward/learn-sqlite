"""Every lesson runs, fails only where it says it will, and teaches what it claims."""

import pathlib
import re
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parent.parent
LESSONS = sorted((ROOT / "lessons").glob("*.sql"))
ERROR = re.compile(r"^(?:Parse |Runtime )?[Ee]rror.*near line", re.MULTILINE)

# Lines of output that carry each lesson's point, in the order they appear.
EXPECTED = {
    "01": ["C|1972", "unlabelled", "Zig", "Zig|unsorted", "3", "4"],
    "02": ["three|text", "0|1", "Tom|9.00"],
    "03": ["Unwritten|1|0|0", "Le Guin", "3|2", "The Dispossessed|341"],
    "04": ["Ada|2", "2|Ada > Grace > Barbara", "2027-03-02", "|2027-01-15"],
    "05": ["Ann|2027-01-03|8|13|19", "Ann|2027-01-05|6|-2", "Ann|5|4|3|4",
           "Ben|11|30"],
    "06": ["Snug|4|3", "booked 3 in room 1", "Snug|4|40", "Snug|4"],
    "07": ["current|7500", "savings|2501", "holiday|500", "holiday|1000"],
    "08": ["`--USE TEMP B-TREE FOR ORDER BY",
           "`--SEARCH visit USING INDEX idx_visit_patient_day (patient=?)",
           "`--SEARCH visit USING COVERING INDEX idx_visit_patient_day (patient=?)"],
    "09": ["signup|Ann", "Ann|beta",
           '[{"name":"Ann","type":"signup"},{"name":"Ben","type":"login"}]'],
    "10": ["3", "2", "Child B|13827", "unpaid|2|17286"],
}


class LessonTests(unittest.TestCase):
    def test_there_are_ten_lessons(self):
        self.assertEqual([p.name[:2] for p in LESSONS], sorted(EXPECTED))

    def test_lessons(self):
        for path in LESSONS:
            with self.subTest(lesson=path.name):
                sql = path.read_text()
                result = subprocess.run(
                    ["sqlite3", "-list", "-header", ":memory:"], input=sql,
                    cwd=ROOT, capture_output=True, text=True, timeout=60)
                deliberate = sql.count("-- expect error")
                self.assertEqual(len(ERROR.findall(result.stderr)), deliberate,
                                 result.stderr)
                self.assertEqual(result.returncode != 0, deliberate > 0)
                lines = iter(result.stdout.splitlines())
                for expected in EXPECTED[path.name[:2]]:
                    self.assertIn(expected, lines)

    def test_capacity_lesson_guards_a_room_with_one_booking(self):
        lesson = next(p for p in LESSONS if p.name.startswith("06"))
        extra = ("\nDELETE FROM booking WHERE id <> 1;\n"
                 "UPDATE booking SET people = 5 WHERE id = 1;\n"
                 "SELECT 'booked', people FROM booking;\n")
        result = subprocess.run(
            ["sqlite3", "-list", ":memory:"], input=lesson.read_text() + extra,
            capture_output=True, text=True, timeout=60)
        self.assertEqual(result.stdout.splitlines()[-1], "booked|3")


if __name__ == "__main__":
    unittest.main()
