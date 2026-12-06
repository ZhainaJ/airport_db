#!/usr/bin/env bash
# Builds a fresh database, loads schema + seed, runs every query and the constraint tests.
# Usage: tests/run_tests.sh [database_name]   (needs psql/createdb on PATH)
set -euo pipefail
cd "$(dirname "$0")/.."
DB=${1:-airport_db_test}

dropdb --if-exists "$DB" 2>/dev/null
createdb "$DB"
PGOPTIONS="-c client_min_messages=warning" psql -q -v ON_ERROR_STOP=1 -d "$DB" -f database/schema.sql -f database/seed_data.sql

fail=0
for f in queries/*.sql; do
  echo "== $f"
  out=$(psql -X -v ON_ERROR_STOP=1 -d "$DB" -f "$f")
  # report row counts; every SELECT is expected to return rows except the audit query
  echo "$out" | grep -E '^\([0-9]+ rows?\)$' | tr '\n' ' '; echo
done

echo "== constraint tests"
psql -X -q -At -v ON_ERROR_STOP=1 -d "$DB" -f tests/test_constraints.sql 2>&1 | sed -n "s/^.*NOTICE:  //p"

echo "== empty-result check"
python3 - "$DB" <<'PY' || fail=1
import subprocess, sys, re
db = sys.argv[1]
allowed_empty = {("01_relational_joins.sql", 9)}   # query 9 is a data-quality audit: empty = clean
bad = []
for name in ["01_relational_joins.sql", "02_advanced_analytics.sql"]:
    out = subprocess.run(["psql", "-X", "-d", db, "-f", f"queries/{name}"],
                         capture_output=True, text=True, check=True).stdout
    counts = [int(n) for n in re.findall(r"^\((\d+) rows?\)$", out, re.M)]
    for i, n in enumerate(counts, start=1):
        if n == 0 and (name, i) not in allowed_empty:
            bad.append(f"{name} query {i}")
print("all queries return rows" if not bad else "EMPTY: " + ", ".join(bad))
sys.exit(1 if bad else 0)
PY
dropdb "$DB"
exit $fail
