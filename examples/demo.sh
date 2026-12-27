#!/bin/sh
# End-to-end demo on a throwaway database. Safe to re-run.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
export KIDSINC_DB=${KIDSINC_DB:-$(mktemp -u "${TMPDIR:-/tmp}/kidsinc-demo-XXXXXX.db")}
trap 'rm -f "$KIDSINC_DB" "$KIDSINC_DB-wal" "$KIDSINC_DB-shm"' EXIT

sh "$ROOT/bin/kidsinc-ledger" init
sh "$ROOT/bin/kidsinc-ledger" seed

for report in balance_by_child shortfall_explainer monthly_cashflow \
              subsidy_cliff payment_plan; do
    echo
    echo "== $report =="
    sh "$ROOT/bin/kidsinc-ledger" report "$report"
done

echo
echo "== subsidy variance check (February claims disagree by design) =="
sh "$ROOT/bin/kidsinc-ledger" sql \
    "SELECT child, period, expected_cents, applied_cents, variance_cents FROM v_subsidy_check;"

echo
echo "== unallocated payments =="
sh "$ROOT/bin/kidsinc-ledger" sql \
    "SELECT paid_on, reference, unallocated_cents FROM v_unallocated_payment;"
