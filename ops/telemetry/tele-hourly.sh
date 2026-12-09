#!/usr/bin/env bash
# tele-hourly.sh - per-hour ADR-0031 metric table of one test run, from the run's own files (twow-repo#640 TELE-01, Stage A).
# Reads only: the server log once (filtered by grep), the perf log, the roster file, the optional run config and DB dumps.
# Writes only into --out. No Docker, no DB, no network. See ops/telemetry/README.md.
#
# Usage:
#   tele-hourly.sh --serverlog <log> --perf <perf.log> --roster <roster.tsv> --out <dir>
#                  [--phases <PHASES.tsv>] [--from <ISO>] [--to <ISO>] [--up <ISO>]
#                  [--conf <aiplayerbot.conf>] [--pre <dir>] [--post <dir>] [--xp-table <tsv>] [--awk <awk>]
#   --phases   kit PHASES.tsv: up=, from=, stop_plan= (or down=) set --up/--from/--to unless given explicitly
#   --pre/--post  directories with the OB-40 dumps DB-{CHARACTERS,QUESTSTATUS,SKILLS,INVENTORY}-{pre,post}-guid.tsv;
#              --post also reads DB-PREPOST2-guid.tsv (OB-40 ob40-prepost-diff-v2.sh) for the [BotHour] / DB ratios
#   --xp-table XP per level "lvl<TAB>xp_for_next_level" (OB-40 player_xp_for_level-832.tsv) for the N3 flag
# Exit: 0 written, 1 usage or unreadable input, 2 the window holds no line.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VERSION="tele-hourly v0.2"
AWK="${AWK:-awk}"
N3_MIN_LEVEL="${N3_MIN_LEVEL:-10}"   # N3 flag: lowest start level judged (OB-40 (a') 28.11.2026)
serverlog="" perf="" roster="" out="" phases="" from="" to="" up="" conf="" pre="" post="" xptab=""

die() { echo "tele-hourly: $*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    --serverlog) serverlog="$2"; shift 2 ;;
    --perf) perf="$2"; shift 2 ;;
    --roster) roster="$2"; shift 2 ;;
    --out) out="$2"; shift 2 ;;
    --phases) phases="$2"; shift 2 ;;
    --from) from="$2"; shift 2 ;;
    --to) to="$2"; shift 2 ;;
    --up) up="$2"; shift 2 ;;
    --conf) conf="$2"; shift 2 ;;
    --pre) pre="$2"; shift 2 ;;
    --post) post="$2"; shift 2 ;;
    --xp-table) xptab="$2"; shift 2 ;;
    --awk) AWK="$2"; shift 2 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
done

[ -n "$serverlog" ] && [ -n "$perf" ] && [ -n "$roster" ] && [ -n "$out" ] || die "need --serverlog, --perf, --roster and --out"
for f in "$serverlog" "$perf" "$roster" ${xptab:+"$xptab"}; do [ -r "$f" ] || die "cannot read $f"; done
mkdir -p "$out"

# key=value from one PHASES.tsv line (first match wins)
phase_val() { tr '\t ' '\n\n' < "$phases" | sed -n "s/^$1=//p" | head -n 1; }
if [ -n "$phases" ]; then
  [ -r "$phases" ] || die "cannot read $phases"
  [ -n "$up" ] || up="$(phase_val up)"
  [ -n "$from" ] || from="$(phase_val from)"
  if [ -z "$to" ]; then to="$(phase_val stop_plan)"; [ -n "$to" ] || to="$(phase_val down)"; fi
fi

to_epoch() { [ -z "$1" ] && { echo 0; return; }; date -u -d "$1" +%s 2> /dev/null || die "bad time: $1"; }
from_s="$(to_epoch "$from")"; to_s="$(to_epoch "$to")"; up_s="$(to_epoch "$up")"

# config switches (the last assignment of a key wins, as in the server's config reader); "" = not set
conf_val() {
  [ -n "$conf" ] && [ -r "$conf" ] || return 0
  # a key the conf does not set is "" (grep rc 1 must not end the script under pipefail; shadow2 smoke 28.11.2026)
  { grep -E "^[[:space:]]*AiPlayerbot\.$1[[:space:]]*=" "$conf" || true; } | tail -n 1 | sed -E 's/^[^=]*=[[:space:]]*//; s/[[:space:]#].*$//'
}
telemetry="$(conf_val 'Telemetry\.Enable')"
activity="$(conf_val 'ActivityTrace')"

# the log's last timestamp (any line): an hour is complete only once the log reaches its end + settle_s
end_ts="$(tail -c 65536 "$serverlog" | LC_ALL=C grep -a -o -E '^[0-9]{4}-[0-9]{2}-[0-9]{2}[ T][0-9]{2}:[0-9]{2}:[0-9]{2}' | tail -n 1 || true)"
end_s="$(to_epoch "${end_ts/T/ }")"

# one pass over the server log: only the lines this tool reads
LC_ALL=C grep -a -E '\[BotActivity\] |\[BotHour\] |Daemon PID:|SNAPSHOT_HASH_MISMATCH|INVALID_FAIL_CLOSED' "$serverlog" \
  | "$AWK" -v out="$out" -v from_s="$from_s" -v to_s="$to_s" -v up_s="$up_s" -v end_s="$end_s" \
      -v telemetry="$telemetry" -v activity="$activity" -v xptab="$xptab" -v n3_min_level="$N3_MIN_LEVEL" \
      -f "$HERE/tele-hourly.awk" "$roster" "$perf" -

# run level: roster, hourly sums and the DB dumps that exist (an empty or missing file is left out, so its values are nd)
kinds="roster bothour"; files=("$roster" "$out/BOTHOUR.tsv")
for side in pre post; do
  dir="$pre"; [ "$side" = post ] && dir="$post"
  [ -n "$dir" ] || continue
  for k in char:CHARACTERS quest:QUESTSTATUS skill:SKILLS inv:INVENTORY; do
    f="$dir/DB-${k#*:}-$side-guid.tsv"
    if [ -s "$f" ]; then kinds="$kinds ${side}_${k%%:*}"; files+=("$f"); fi
  done
done
# OB-40 per-guid post minus pre (diff v2), next to the post dumps
pp=""; if [ -n "$post" ] && [ -s "$post/DB-PREPOST2-guid.tsv" ]; then pp="$post/DB-PREPOST2-guid.tsv"; kinds="$kinds prepost2"; files+=("$pp"); fi
"$AWK" -v kinds="$kinds" -f "$HERE/tele-run.awk" "${files[@]}" > "$out/RUN.tsv.tmp"
{ printf 'metric\tcohort\tvalue\n'; cat "$out/RUN.tsv.tmp"; } > "$out/RUN.tsv"
rm -f "$out/RUN.tsv.tmp"

# parameters and input identity (sizes always; sha256 only for inputs under 50 MB, the big server log is not hashed twice)
{
  printf 'tool\t%s\n' "$VERSION"
  printf 'awk\t%s\n' "$AWK"
  printf 'from\t%s\nto\t%s\nup\t%s\n' "${from:-first_line}" "${to:-last_line}" "${up:-none}"
  printf 'telemetry_enable\t%s\nactivity_trace\t%s\n' "${telemetry:-unset}" "${activity:-unset}"
  printf 'db_kinds\t%s\n' "$kinds"
  # one stat and one sha256sum call for all inputs (few process starts)
  printf 'xp_table\t%s\nn3_min_level\t%s\n' "${xptab:-none}" "$N3_MIN_LEVEL"
  inputs=("$serverlog" "$perf" "$roster" ${phases:+"$phases"} ${conf:+"$conf"} ${xptab:+"$xptab"} ${pp:+"$pp"} "$HERE/tele-hourly.awk" "$HERE/tele-run.awk" "$0")
  stat -c $'%s\t%n' "${inputs[@]}" > "$out/.sizes"
  mapfile -t small < <("$AWK" -F '\t' '$1 < 52428800 { print $2 }' "$out/.sizes")
  : > "$out/.sums"
  [ "${#small[@]}" -eq 0 ] || sha256sum "${small[@]}" > "$out/.sums"
  # .sums: "<64 hex>  <path>"; .sizes: "<bytes>\t<path>"
  "$AWK" 'FNR == NR { s[substr($0, 67)] = substr($0, 1, 16); next }
    { split($0, a, "\t"); printf "input\t%s\t%s\t%s\n", a[2], a[1], ((a[2] in s) ? s[a[2]] : "not_hashed") }' "$out/.sums" "$out/.sizes"
  rm -f "$out/.sizes" "$out/.sums"
} > "$out/PARAMS.tsv"

# a window without a single hour is an error, not an empty table
if [ "$(wc -l < "$out/HOURLY.tsv")" -le 1 ]; then echo "tele-hourly: no hour in the window" >&2; exit 2; fi
echo "tele-hourly: $(($(wc -l < "$out/HOURLY.tsv") - 1)) hour rows, $(($(wc -l < "$out/BOTHOUR.tsv") - 1)) bot-hour rows -> $out"
