"""Tests for the Kids Inc fees ledger.

SQLite has no bundled test framework for application SQL, so the harness is
Python's standard-library unittest + sqlite3 module (no dependencies).
Each test gets a fresh in-memory database built from the real schema and
seed files, so the SQL under test is exactly what ships.
"""

import json
import pathlib
import sqlite3
import unittest

ROOT = pathlib.Path(__file__).resolve().parent.parent


def fresh_db(seed=True):
    db = sqlite3.connect(":memory:")
    db.row_factory = sqlite3.Row
    db.execute("PRAGMA foreign_keys = ON")
    for name in ("001_init.sql", "002_views_triggers.sql"):
        db.executescript((ROOT / "schema" / name).read_text())
    if seed:
        db.executescript((ROOT / "seed" / "sample_data.sql").read_text())
    return db


def run_query(db, name):
    return db.execute((ROOT / "queries" / f"{name}.sql").read_text()).fetchall()


class SchemaTests(unittest.TestCase):
    def setUp(self):
        self.db = fresh_db()

    def test_migrations_set_user_version(self):
        self.assertEqual(self.db.execute("PRAGMA user_version").fetchone()[0], 2)

    def test_generated_net_cannot_desync(self):
        row = self.db.execute(
            "SELECT net_cents FROM charge WHERE id = 7").fetchone()
        self.assertEqual(row[0], 22222 - 9630)
        with self.assertRaises(sqlite3.Error):
            self.db.execute("UPDATE charge SET net_cents = 1 WHERE id = 7")

    def test_subsidy_cannot_exceed_gross(self):
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "INSERT INTO charge (child_id, period_id, description,"
                " gross_cents, subsidy_cents, due_on)"
                " VALUES (1, 1, 'bogus', 100, 101, '2027-01-01')")

    def test_strict_table_rejects_text_cents(self):
        with self.assertRaises(sqlite3.Error):
            self.db.execute(
                "INSERT INTO payment (paid_on, amount_cents, reference)"
                " VALUES ('2027-01-01', 'lots', 'PAY-TEXT')")

    def test_bad_date_rejected(self):
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "INSERT INTO payment (paid_on, amount_cents, reference)"
                " VALUES ('not-a-date', 100, 'PAY-DATE')")

    def test_foreign_key_enforced_when_pragma_on(self):
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "INSERT INTO charge (child_id, period_id, description,"
                " gross_cents, due_on)"
                " VALUES (999, 1, 'orphan', 100, '2027-01-01')")

    def test_child_with_charges_cannot_be_deleted(self):
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM child WHERE id = 1")

    def test_duplicate_charge_rejected(self):
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "INSERT INTO charge (child_id, period_id, description,"
                " gross_cents, due_on) VALUES (1, 2, 'January camp',"
                " 8000, '2026-12-10')")


class AllocationTriggerTests(unittest.TestCase):
    def setUp(self):
        self.db = fresh_db()

    def test_allocation_cannot_exceed_charge_net(self):
        # Charge 8 (February, Child B) has 5184 cents still outstanding;
        # payment 5 has 1000 unallocated. Allocating more than the charge
        # allows must abort -- use a fresh big payment to isolate the rule.
        self.db.execute(
            "INSERT INTO payment (id, paid_on, amount_cents, reference)"
            " VALUES (99, '2027-01-26', 999999, 'PAY-BIG')")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "INSERT INTO payment_allocation VALUES (99, 8, 5185)")

    def test_allocations_cannot_exceed_payment(self):
        # Payment 5 is 1000 cents; charge 9 owes 8643, so only the
        # payment-side rule can bite here.
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "INSERT INTO payment_allocation VALUES (5, 9, 1001)")

    def test_exact_allocation_allowed(self):
        self.db.execute("INSERT INTO payment_allocation VALUES (5, 9, 1000)")
        row = self.db.execute(
            "SELECT balance_cents FROM v_charge_balance WHERE charge_id = 9"
        ).fetchone()
        self.assertEqual(row[0], 8643 - 1000)

    def test_payment_insert_is_audited(self):
        before = self.db.execute("SELECT COUNT(*) FROM audit_log").fetchone()[0]
        self.db.execute(
            "INSERT INTO payment (paid_on, amount_cents, reference)"
            " VALUES ('2027-01-27', 100, 'PAY-AUDIT')")
        after = self.db.execute("SELECT COUNT(*) FROM audit_log").fetchone()[0]
        self.assertEqual(after, before + 1)


class ReportTests(unittest.TestCase):
    def setUp(self):
        self.db = fresh_db()

    def test_total_outstanding_is_22470(self):
        total = self.db.execute(
            "SELECT SUM(balance_cents) FROM v_charge_balance").fetchone()[0]
        self.assertEqual(total, 22470)

    def test_balance_by_child(self):
        rows = {r["child"]: r for r in run_query(self.db, "balance_by_child")}
        self.assertEqual(rows["Child A"]["balance_eur"], "86.43")
        self.assertEqual(rows["Child B"]["balance_eur"], "138.27")

    def test_statuses(self):
        statuses = {
            r["charge_id"]: r["status"]
            for r in self.db.execute("SELECT * FROM v_charge_balance")
        }
        self.assertEqual(statuses[1], "paid")
        self.assertEqual(statuses[5], "covered-by-subsidy")
        self.assertEqual(statuses[8], "part-paid")
        self.assertEqual(statuses[9], "unpaid")

    def test_shortfall_explainer_running_total(self):
        rows = run_query(self.db, "shortfall_explainer")
        self.assertEqual(len(rows), 3)
        self.assertEqual(rows[-1]["running_total_eur"], "224.70")
        # Two equal spring charges tie at rank 1; February is rank 3.
        self.assertEqual(sorted(r["biggest_first_rank"] for r in rows), [1, 1, 3])

    def test_subsidy_variance_flagged(self):
        rows = self.db.execute(
            "SELECT * FROM v_subsidy_check WHERE variance_cents <> 0").fetchall()
        self.assertEqual(len(rows), 2)
        self.assertTrue(all(r["variance_cents"] == 30 for r in rows))

    def test_unallocated_payment_visible(self):
        rows = self.db.execute("SELECT * FROM v_unallocated_payment").fetchall()
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0]["unallocated_cents"], 1000)

    def test_payment_plan_sums_to_balance(self):
        rows = run_query(self.db, "payment_plan")
        amounts = [round(float(r["amount_eur"]) * 100) for r in rows]
        self.assertEqual(sum(amounts), 22470)
        self.assertTrue(all(a <= 5000 for a in amounts))
        self.assertEqual(rows[-1]["remaining_after_eur"], "0.00")

    def test_subsidy_cliff_scenarios(self):
        rows = run_query(self.db, "subsidy_cliff")
        self.assertEqual(len(rows), 4)
        pays = [float(r["family_pays_eur"]) for r in rows]
        self.assertEqual(pays, sorted(pays))

    def test_monthly_cashflow_cumulative_gap(self):
        rows = run_query(self.db, "monthly_cashflow")
        # Billed net minus paid = outstanding minus unallocated overpayment.
        self.assertEqual(rows[-1]["cumulative_gap_eur"], "214.70")

    def test_json_report(self):
        doc = json.loads(run_query(self.db, "json_report")[0]["report_json"])
        self.assertEqual(doc["total_balance_cents"], 22470)
        self.assertEqual(doc["unallocated_payments"], 1)
        self.assertEqual(len(doc["children"]), 2)

    def test_running_balance_cumulative(self):
        rows = [r for r in run_query(self.db, "running_balance")
                if r["child"] == "Child A"]
        nets = [round(float(r["net_eur"]) * 100) for r in rows]
        self.assertEqual(round(float(rows[-1]["cumulative_net_eur"]) * 100),
                         sum(nets))

    def test_index_used_for_child_lookup(self):
        plan = " ".join(
            r["detail"] for r in run_query(self.db, "explain_balance_lookup"))
        self.assertIn("idx_charge_child_due", plan)

    def test_upsert_import_is_idempotent(self):
        sql = (ROOT / "examples" / "import_payment.sql").read_text()
        self.db.execute(sql)
        self.db.execute(sql)
        count = self.db.execute(
            "SELECT COUNT(*) FROM payment WHERE reference = 'PAY-FEB-BALANCE'"
        ).fetchone()[0]
        self.assertEqual(count, 1)


if __name__ == "__main__":
    unittest.main()
