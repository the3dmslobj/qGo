#!/usr/bin/env bash
# Runs qgo's database tests against a throwaway database on a local
# Postgres (16+). Usage: supabase/tests/local/run.sh
#
# Applies supabase/migrations and seed.sql on top of small Supabase stubs,
# then runs every *_test.sql file and a two-session race for the last
# place in a slot. Exits non-zero if anything fails.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
DB="qgo_test_$$"
export PGOPTIONS='--client-min-messages=error'

createdb "$DB"
trap 'dropdb --if-exists "$DB"' EXIT

run() { psql -q -X -v ON_ERROR_STOP=1 -d "$DB" "$@" >/dev/null; }

run -f "$HERE/stubs.sql"
for migration in "$ROOT"/migrations/*.sql; do
  run -f "$migration"
done
run -f "$ROOT/seed.sql"
run -f "$HERE/fixtures.sql"

results="$(for test in "$HERE"/*_test.sql; do
  psql -q -X -d "$DB" -f "$test" 2>&1
done)"

# Race: session A books the last place and holds its transaction open for
# two seconds; session B tries the same slot meanwhile and must be refused.
slot="$(psql -qtAX -d "$DB" -c 'select id from test_slots where n = 10')"
book() {
  psql -qtAX -d "$DB" -v uid="$1" 2>&1 <<SQL
set role authenticated;
set request.jwt.claim.sub = :'uid';
begin;
select place_order(
  '99999999-9999-4999-8999-999999999999', '$slot',
  '[{"menu_item_id": "99999999-0000-4000-8000-000000000001", "quantity": 1}]');
select pg_sleep(2);
commit;
SQL
}
book aaaaaaaa-0000-4000-8000-000000000001 >/dev/null &
sleep 0.5
race_b="$(book aaaaaaaa-0000-4000-8000-000000000002 || true)"
wait
booked="$(psql -qtAX -d "$DB" -c "select booked || '/' || capacity from slots where id = '$slot'")"
if grep -q 'slot_full' <<<"$race_b" && [ "$booked" = "1/1" ]; then
  results+=$'\nPASS race for the last place: exactly one booking succeeds'
else
  results+=$'\nFAIL race for the last place (booked '"$booked"')'
fi

echo "$results" | grep -v '^$'
passed="$(grep -c '^PASS' <<<"$results" || true)"
failed="$(grep -vc '^PASS' <<<"$(grep -v '^$' <<<"$results")" || true)"
echo
echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
