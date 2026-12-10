#!/usr/bin/env bash
# Offline contract for ops/telemetry/tele-daily.sh (twow-repo#640, TELE-01 v1): the fixture is a hand-made telemetry day file (the line
# formats of core TelemetryPolicy.h); the expected numbers were checked by hand (bot-minutes 450 = 3 census minutes x 150 online, etc.).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="$ROOT/ops/telemetry/tele-daily.sh"
FIX="$ROOT/ops/ci/fixtures/telemetry"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fail() { echo "FAIL: $*" >&2; exit 1; }

# 1. the whole fixture against the expected output
bash "$SCRIPT" "$FIX/telemetry-2026-10-25.log" > "$TMP/out.txt"
diff -u "$FIX/expected-daily.txt" "$TMP/out.txt" || fail "daily numbers differ from expected-daily.txt"

# 2. hand-checked key numbers (so a wrong expected file cannot hide a wrong script)
get() { awk -v k="$1" '$1 == k { print $2 }' "$TMP/out.txt"; }
[ "$(get bot_minutes)" = "450" ]      || fail "bot_minutes"
[ "$(get lost_offline_max)" = "2" ]   || fail "lost_offline_max"
[ "$(get deaths_total)" = "4" ]       || fail "deaths_total"
[ "$(get unstuck_total)" = "11" ]     || fail "unstuck_total"
[ "$(get quest_turned_in)" = "30" ]   || fail "quest_turned_in"
[ "$(get turn_in_per_bot_h)" = "4.0000" ] || fail "turn_in_per_bot_h (30 turn-ins / 7.5 bot-hours)"
[ "$(get level_p50)" = "13" ]         || fail "level_p50 (mean of A 12 and H 14)"
[ "$(get trip_objective_p50)" = "50" ] || fail "trip_objective_p50 (median of 40 and 60)"
[ "$(get trip_grind_p50)" = "-" ]     || fail "trip_grind_p50 without trips"

# 3. the date filter: another day sees nothing, and every key is still printed
bash "$SCRIPT" "$FIX/telemetry-2026-10-25.log" 2026-10-26 > "$TMP/other.txt"
[ "$(awk '$1 == "bot_minutes" { print $2 }' "$TMP/other.txt")" = "0" ] || fail "date filter bot_minutes"
[ "$(wc -l < "$TMP/other.txt")" = "$(wc -l < "$TMP/out.txt")" ] || fail "key set differs on an empty day"

# 4. an empty file and a missing file
: > "$TMP/empty.log"
bash "$SCRIPT" "$TMP/empty.log" > "$TMP/e.txt" || fail "empty file"
[ "$(wc -l < "$TMP/e.txt")" = "$(wc -l < "$TMP/out.txt")" ] || fail "key set differs on an empty file"
if bash "$SCRIPT" "$TMP/missing.log" 2>/dev/null; then fail "a missing file must fail"; fi

echo "tele-daily contract: OK"
