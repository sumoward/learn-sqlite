"""End-to-end tests for bin/kidsinc-ledger and examples/demo.sh.

These drive the real sqlite3 CLI (3.38+) found on PATH.
"""

import os
import pathlib
import shutil
import sqlite3
import stat
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parent.parent


class CliTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = pathlib.Path(tmp.name)
        self.db = self.tmp / "ledger.db"

    def run_script(self, script, *args, db=None, stdin=None):
        env = dict(os.environ, KIDSINC_DB=str(db or self.db))
        return subprocess.run(["sh", str(script), *args], env=env, input=stdin,
                              capture_output=True, text=True, timeout=60)

    def cli(self, *args, **kwargs):
        return self.run_script(ROOT / "bin" / "kidsinc-ledger", *args, **kwargs)

    def ok(self, *args):
        result = self.cli(*args)
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout

    def query(self, sql):
        db = sqlite3.connect(self.db)
        try:
            return db.execute(sql).fetchall()
        finally:
            db.close()

    def test_init_seed_report(self):
        self.assertIn("(user_version 3)", self.ok("init"))
        self.ok("seed")
        self.assertIn("224.70", self.ok("report", "shortfall_explainer"))
        self.assertIn("Child A", self.ok("report"))
        self.assertIn("22470",
                      self.ok("sql", "SELECT SUM(balance_cents) FROM v_charge_balance"))
        self.assertEqual(self.query("PRAGMA journal_mode"), [("wal",)])

    def test_database_is_private_to_its_owner(self):
        self.ok("init")
        self.assertEqual(stat.S_IMODE(self.db.stat().st_mode), 0o600)

    def test_every_listed_report_runs(self):
        self.ok("init")
        self.ok("seed")
        for name in self.ok("reports").split():
            with self.subTest(report=name):
                self.assertTrue(self.ok("report", name).strip())

    def test_init_twice_is_harmless(self):
        self.ok("init")
        self.ok("seed")
        self.assertIn("(user_version 3)", self.ok("init"))
        self.assertEqual(self.query("SELECT COUNT(*) FROM charge"), [(10,)])

    def test_init_upgrades_an_older_database_keeping_rows(self):
        db = sqlite3.connect(self.db)
        for name in ("001_init.sql", "002_views_triggers.sql"):
            db.executescript((ROOT / "schema" / name).read_text())
        db.executescript((ROOT / "seed" / "sample_data.sql").read_text())
        db.close()
        self.assertIn("(user_version 3)", self.ok("init"))
        self.assertEqual(self.query("SELECT COUNT(*) FROM charge"), [(10,)])

    def test_failed_migration_leaves_nothing_behind(self):
        db = sqlite3.connect(self.db)
        db.execute("CREATE TABLE payment (x)")
        db.close()
        self.assertNotEqual(self.cli("init").returncode, 0)
        self.assertEqual(self.query("SELECT name FROM sqlite_master"), [("payment",)])
        self.assertEqual(self.query("PRAGMA user_version"), [(0,)])

    def test_failed_seed_loads_nothing(self):
        self.ok("init")
        self.ok("sql", "INSERT INTO payment (id, paid_on, amount_cents, reference)"
                       " VALUES (50, '2027-01-01', 1, 'PAY-FEB-PART')")
        self.assertNotEqual(self.cli("seed").returncode, 0)
        self.assertEqual(self.query("SELECT COUNT(*) FROM child"), [(0,)])

    def test_sql_enforces_foreign_keys_and_reports_failure(self):
        self.ok("init")
        result = self.cli("sql", "INSERT INTO charge (child_id, period_id,"
                                 " description, gross_cents, due_on)"
                                 " VALUES (9, 9, 'x', 1, '2027-01-01')")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("FOREIGN KEY", result.stderr)

    def test_redirected_shell_script_stops_at_the_first_error(self):
        self.ok("init")
        self.ok("seed")
        result = self.cli("shell", stdin=(
            "BEGIN;\n"
            "INSERT INTO payment (id, paid_on, amount_cents, reference)"
            " VALUES (60, '2027-03-01', 100, 'PAY-HALF');\n"
            "INSERT INTO payment_allocation VALUES (60, 9, 101);\n"
            "COMMIT;\n"))
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(
            self.query("SELECT COUNT(*) FROM payment WHERE id = 60"), [(0,)])

    def test_redirected_shell_exits_while_stdin_stays_open(self):
        self.ok("init")
        env = dict(os.environ, KIDSINC_DB=str(self.db))
        for line, failed in (("SELECT nope;\n", True), (".quit\n", False)):
            with self.subTest(line=line), subprocess.Popen(
                    ["sh", str(ROOT / "bin" / "kidsinc-ledger"), "shell"],
                    env=env, text=True, stdin=subprocess.PIPE,
                    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) as proc:
                proc.stdin.write(line)
                proc.stdin.flush()
                self.assertEqual(proc.wait(timeout=10) != 0, failed)

    def test_replacing_a_payment_audits_the_removed_row(self):
        replace = ("INSERT OR REPLACE INTO payment (paid_on, amount_cents,"
                   " reference) VALUES ('2027-03-01', 2, 'PAY-UNALLOCATED');")
        self.ok("init")
        self.ok("seed")
        self.ok("sql", replace)
        self.assertEqual(self.cli("shell", stdin=replace).returncode, 0)
        self.assertEqual(self.query(
            "SELECT COUNT(*) FROM audit_log WHERE event = 'payment_deleted'"),
            [(2,)])

    def test_commands_do_not_create_a_missing_database(self):
        for args in (["seed"], ["report"], ["sql", "SELECT 1"], ["shell"]):
            with self.subTest(args=args):
                result = self.cli(*args)
                self.assertEqual(result.returncode, 1)
                self.assertIn("No database", result.stderr)
                self.assertFalse(self.db.exists())

    def test_report_name_cannot_leave_queries_directory(self):
        self.ok("init")
        result = self.cli("report", "../examples/import_payment")
        self.assertEqual(result.returncode, 2)
        self.assertEqual(self.query("SELECT COUNT(*) FROM payment"), [(0,)])

    def test_repository_path_with_spaces(self):
        copy = self.tmp / "my repo"
        for name in ("bin", "schema", "seed", "queries"):
            shutil.copytree(ROOT / name, copy / name)
        script = copy / "bin" / "kidsinc-ledger"
        for args in (["init"], ["seed"], ["report"]):
            result = self.run_script(script, *args)
            self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Child B", result.stdout)

    def test_sqliterc_does_not_change_script_behaviour(self):
        # The shell finds ~/.sqliterc through the password database, not $HOME,
        # so a shim stands in for it; a later -init replaces this one.
        rc = self.tmp / "sqliterc"
        rc.write_text(".stats on\n")
        shim = self.tmp / "sqlite3"
        shim.write_text(f'#!/bin/sh\nexec "{shutil.which("sqlite3")}" -init "{rc}" "$@"\n')
        shim.chmod(0o755)
        env = dict(os.environ, KIDSINC_DB=str(self.db),
                   PATH=f"{self.tmp}{os.pathsep}{os.environ['PATH']}")
        for args in (["init"], ["seed"], ["report", "shortfall_explainer"]):
            result = subprocess.run(
                ["sh", str(ROOT / "bin" / "kidsinc-ledger"), *args], env=env,
                capture_output=True, text=True, timeout=60)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertNotIn("Memory Used", result.stdout)
        self.assertEqual(self.query("PRAGMA user_version"), [(3,)])

    def test_old_sqlite_is_refused(self):
        fake = self.tmp / "sqlite3"
        fake.write_text("#!/bin/sh\necho '3.37.2 2022-01-06'\n")
        fake.chmod(0o755)
        env = dict(os.environ, KIDSINC_DB=str(self.db),
                   PATH=f"{self.tmp}{os.pathsep}{os.environ['PATH']}")
        result = subprocess.run(
            ["sh", str(ROOT / "bin" / "kidsinc-ledger"), "init"], env=env,
            capture_output=True, text=True, timeout=60)
        self.assertEqual(result.returncode, 1)
        self.assertIn("3.38", result.stderr)
        self.assertFalse(self.db.exists())

    def test_demo_leaves_an_existing_database_alone(self):
        self.ok("init")
        self.ok("seed")
        before = self.query("SELECT * FROM payment")
        result = self.run_script(ROOT / "examples" / "demo.sh")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("224.70", result.stdout)
        self.assertTrue(self.db.exists())
        self.assertEqual(self.query("SELECT * FROM payment"), before)


if __name__ == "__main__":
    unittest.main()
