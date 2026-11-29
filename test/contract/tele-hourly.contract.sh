#!/usr/bin/env bash
# Contract for ops/telemetry/tele-hourly.sh (twow-repo#640 TELE-01 Stage A): fixtures only, no Docker, no DB.
# Runs with the default awk of the runner (mawk on Debian/Ubuntu) and, when installed, with gawk too.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOL="$HERE/../../ops/telemetry/tele-hourly.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok - $*"; }

# Lookups use bash builtins only: each output file is read once into an associative array (few process starts; the Windows
# host leaks kernel tokens per process start, OB-30).
declare -A V; LOADED=""
load() { # file key-columns: hourly = hour_utc|cohort|name, valid = key, run = metric|cohort
  [ "$LOADED" = "$1" ] && return 0
  V=(); LOADED="$1"
  local -a names row; local first=1 i
  while IFS=$'\t' read -r -a row; do
    if [ $first = 1 ]; then names=("${row[@]}"); first=0; continue; fi
    case "$2" in
      hourly) for i in "${!names[@]}"; do V["${row[1]}|${row[2]}|${names[$i]}"]="${row[$i]:-}"; done ;;
      valid) V["${row[0]}"]="${row[1]:-}" ;;
      run) V["${row[0]}|${row[1]}"]="${row[2]:-}" ;;
    esac
  done < "$1"
}
hcol() { load "$1" hourly; printf '%s' "${V[$2|$3|$4]-missing}"; }
col() { load "$1" valid; printf '%s' "${V[$2]-missing}"; }
rcol() { load "$1" run; printf '%s' "${V[$2|$3]-missing}"; }
eq() { [ "$1" = "$2" ] || fail "$3: got '$1', want '$2'"; }
# BOTHOUR.tsv value by column name for one hour and bot (v0.2 columns are found by name, not position)
bcol() { awk -F '\t' -v h="$2" -v b="$3" -v c="$4" 'NR == 1 { for (i = 1; i <= NF; i++) if ($i == c) k = i; next }
  $1 == h && $3 == b { print (k ? $k : "missing") }' "$1"; }

H13=$(( $(date -u -d 2026-11-25T13:30:00Z +%s) / 3600 )); H14=$((H13 + 1)); H15=$((H13 + 2)); H16=$((H13 + 3))

# --- fixtures --------------------------------------------------------------------------------------------------------
printf 'guid\tfaction\trole\n1\tH\tDPS\n2\tA\tDPS\n3\tA\tTANK\n4\tH\tHEAL\n' > "$T/roster.tsv"
printf 'p1 up=2026-11-25T13:05:39Z world_up=2026-11-25T13:07:23Z arm=2026-11-25T13:32:23Z from=2026-11-25T13:52:23Z stop_plan=2026-11-25T16:52:23Z down=2026-11-25T16:52:37Z measured_min=180\n' > "$T/PHASES.tsv"

# perf log: one Tick stats line a minute 13:06 .. 16:59; 14:30 is slow
for h in 13 14 15 16; do for m in $(seq -w 0 59); do
  [ "$h$m" \< "1306" ] && continue
  if [ "$h:$m" = "14:30" ]; then p99=1200; mx=3500; o=2; else p99=17; mx=68; o=0; fi
  echo "2026-11-25 $h:$m:04 Tick stats: interval=60s ticks=1200 p50=8ms p95=12ms p99=${p99}ms max=${mx}ms over100=$o over200=0 over20=10 over50=2"
done; done > "$T/perf.log"

act() { # bot level hour idle parked
  echo "[BotActivity] bot=$1 level=$2 zone=40 hour=$3 quest=1800 grind=600 grind_idle=0 stuck=0 combat=600 other=0 idle=$4 dead=0 parked=$5 group=0 gap=0 quest_log=5 quest_done=1 far_wait=0"
}
{
  echo "2026-11-25 13:05:39 Daemon PID: 15"
  echo "2026-11-25 13:05:40 [0 ms] SQL: SET NAMES utf8"
  # hour 13 lines at 14:00:3x, and so on; bot 3 has no line for hour 15, bot 4 never reports
  echo "2026-11-25 14:00:31 $(act 1 10 "$H13" 0 600)"; echo "2026-11-25 14:00:32 $(act 2 5 "$H13" 600 0)"; echo "2026-11-25 14:00:33 $(act 3 3 "$H13" 600 0)"
  echo "2026-11-25 15:00:31 $(act 1 10 "$H14" 0 600)"; echo "2026-11-25 15:00:32 $(act 2 6 "$H14" 600 0)"; echo "2026-11-25 15:00:33 $(act 3 3 "$H14" 600 0)"
  echo "2026-11-25 16:00:31 $(act 1 10 "$H15" 0 600)"; echo "2026-11-25 16:00:32 $(act 2 6 "$H15" 600 0)"
  # bot 4: one line with gap only (a frozen bot that is barely updated) - it reports a line but no credited time
  echo "2026-11-25 16:00:34 [BotActivity] bot=4 level=1 zone=40 hour=$H15 quest=0 grind=0 grind_idle=0 stuck=0 combat=0 other=0 idle=0 dead=0 parked=0 group=0 gap=3500 quest_log=0 quest_done=0 far_wait=0"
  echo "2026-11-25 17:00:31 $(act 1 11 "$H16" 0 600)"; echo "2026-11-25 17:00:32 $(act 2 7 "$H16" 600 0)"; echo "2026-11-25 17:00:33 $(act 3 4 "$H16" 600 0)"
  echo "2026-11-25 17:06:00 [WorldBots] logins=0 online=3"
} > "$T/server.log"
printf 'AiPlayerbot.ActivityTrace = 1\nAiPlayerbot.Telemetry.Enable = 0\n' > "$T/off.conf"

SEEN=""
for A in awk gawk mawk; do
  P=$(command -v "$A" || true)
  [ -n "$P" ] || continue
  # the same binary under two names (awk = gawk on some hosts) runs once
  dup=0; for S in $SEEN; do if cmp -s "$S" "$P"; then dup=1; fi; done
  [ $dup = 0 ] || continue
  SEEN="$SEEN $P"
  O="$T/out-$A"
  bash "$TOOL" --awk "$A" --serverlog "$T/server.log" --perf "$T/perf.log" --roster "$T/roster.tsv" --phases "$T/PHASES.tsv" \
    --conf "$T/off.conf" --out "$O" > /dev/null
  F="$O/HOURLY.tsv"
  eq "$(awk 'END { print NR }' "$F")" 13 "$A rows (4 hours x 3 cohorts + header)"
  eq "$(hcol "$F" 2026-11-25T13:00:00Z all state)" partial "$A first hour starts before from="
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all state)" ok "$A full hour"
  eq "$(hcol "$F" 2026-11-25T16:00:00Z all state)" partial "$A last hour ends after stop_plan"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all roster)" 4 "$A roster"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all reporting)" 3 "$A reporting"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all silent)" 1 "$A silent = roster bot 4 without a line"
  eq "$(hcol "$F" 2026-11-25T15:00:00Z all silent)" 1 "$A silent hour 15 = bot 3 (bot 4 has a gap-only line)"
  eq "$(hcol "$F" 2026-11-25T15:00:00Z all frozen)" 1 "$A gap-only line = frozen, not reporting"
  eq "$(hcol "$F" 2026-11-25T15:00:00Z all reporting)" 2 "$A reporting hour 15 = credited >= 600 s"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z A silent)" 1 "$A cohort A (even guid) silent"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z B reporting)" 2 "$A cohort B (odd guid) reporting"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all bot_h)" 3.000 "$A bot-hours"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all active_h)" 2.833 "$A active hours (parked out)"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all level_p50)" 6 "$A level median {10,6,3}"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all level_ups)" 1 "$A level-ups hour 14 (bot 2 5->6)"
  eq "$(hcol "$F" 2026-11-25T16:00:00Z all level_ups)" 3 "$A level-ups hour 16 (bot 3 skips hour 15: 3->4 counts once)"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all level_ups_per_bot_h)" 0.3529 "$A level-ups per active bot-hour"
  eq "$(hcol "$F" 2026-11-25T13:00:00Z all level_ups)" 0 "$A first reported hour has no level step"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all tick_max)" 3500 "$A tick max"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all tick_p99_max)" 1200 "$A tick p99 max"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all tick_min_p99_gt1000)" 1 "$A minutes with p99 > 1000"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all tick_over100)" 2 "$A over100 sum"
  eq "$(hcol "$F" 2026-11-25T13:00:00Z all tick_min)" 7 "$A perf lines inside the window only (13:53:04..13:59:04; from=13:52:23)"
  eq "$(hcol "$F" 2026-11-25T16:00:00Z all tick_min)" 53 "$A perf lines up to stop_plan (16:00..16:52)"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z A tick_max)" nd "$A tick only on the all row"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all turnins_ok)" nd "$A Telemetry.Enable=0: turn-ins nd, never 0"
  eq "$(col "$O/VALID.tsv" telemetry value)" off "$A telemetry state"
  eq "$(col "$O/VALID.tsv" server_starts value)" 1 "$A one server start"
  eq "$(col "$O/VALID.tsv" roster_fail_closed_lines value)" 0 "$A no fail-closed roster line"
  eq "$(awk -F '\t' '$3 == 4' "$O/BOTHOUR.tsv" | wc -l | tr -d ' ')" 1 "$A bot 4: only its frozen hour has a BOTHOUR row"
  eq "$(awk -F '\t' -v h="$H14" '$1 == h && $3 == 2 { print $4 "/" $5 "/" $6 "/" $8 }' "$O/BOTHOUR.tsv")" "A/A/DPS/1" "$A BOTHOUR row with cohort/strata/level_up"
  eq "$(rcol "$O/RUN.tsv" turnins_ok all)" nd "$A RUN turn-ins nd without [BotHour]"
  eq "$(rcol "$O/RUN.tsv" lost_post all)" nd "$A RUN lost nd without a post-dump"
  ok "$A hourly table from [BotActivity] + perf (telemetry off)"

  # [BotHour] lines (Stage B) on top: hour 14 for bots 1 and 2
  cp "$T/server.log" "$T/server-bh.log"
  echo "2026-11-25 15:00:35 [BotHour] bot=1 level=10 hour=$H14 online_s=3600 xp=500 turnins_ok=2 turnins_rep=1 deaths=1 slots_changed=2 upgrades=1 equip_loops=0 skill_ups=3 gs_delta=14 ilvl_avg=12.5 empty_slots=2 gs=410 prof=182:40,129:20 partial=0" >> "$T/server-bh.log"
  echo "2026-11-25 15:00:36 [BotHour] bot=2 level=6 hour=$H14 online_s=3600 xp=0 turnins_ok=0 turnins_rep=0 deaths=0 slots_changed=0 upgrades=0 equip_loops=0 skill_ups=0 gs_delta=0 ilvl_avg=10.5 empty_slots=4 gs=300 prof=129:1 partial=1" >> "$T/server-bh.log"
  printf 'AiPlayerbot.ActivityTrace = 1\nAiPlayerbot.Telemetry.Enable = 1\n' > "$T/on.conf"
  O="$T/out-bh-$A"
  bash "$TOOL" --awk "$A" --serverlog "$T/server-bh.log" --perf "$T/perf.log" --roster "$T/roster.tsv" --phases "$T/PHASES.tsv" \
    --conf "$T/on.conf" --out "$O" > /dev/null
  F="$O/HOURLY.tsv"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all bothour_bots)" 2 "$A [BotHour] bots"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all turnins_ok)" 2 "$A turn-ins"
  # v0.2: bot 2's hour is partial=1, so it leaves the rate: 2 turn-ins / (bot 1 3000 s + bot 3 3600 s active) = 1.0909
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all turnins_per_bot_h)" 1.0909 "$A turn-ins per active bot-hour without partial bot-hours"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all bothour_partial)" 1 "$A one partial bot-hour"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all turnins_ok)" 2 "$A the raw sum keeps partial bot-hours"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all ilvl_avg_mean)" 11.50 "$A mean equipped ilvl"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all gs_mean)" 355.00 "$A mean gear score"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all slots_changed)" 2 "$A changed slots"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all gs_delta)" 14 "$A gear score delta"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all prof_share_learned)" 0.5000 "$A primary learned (129 First Aid is secondary)"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z B turnins_ok)" 2 "$A cohort B turn-ins"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z A turnins_ok)" 0 "$A cohort A turn-ins"
  eq "$(hcol "$F" 2026-11-25T15:00:00Z all bothour_bots)" 0 "$A telemetry on, no line this hour: 0 bots, values nd"
  eq "$(hcol "$F" 2026-11-25T15:00:00Z all turnins_ok)" nd "$A hour without [BotHour] stays nd"
  eq "$(col "$O/VALID.tsv" telemetry value)" on "$A telemetry on"
  eq "$(rcol "$O/RUN.tsv" turnins_ok all)" 2 "$A RUN turn-ins sum"
  eq "$(rcol "$O/RUN.tsv" turnins_rep all)" 1 "$A RUN repeatable turn-ins"
  eq "$(rcol "$O/RUN.tsv" turnins_first all)" 1 "$A RUN first completions = ok - rep"
  eq "$(hcol "$F" 2026-11-25T14:00:00Z all turnins_rep)" 1 "$A hourly repeatable turn-ins"
  eq "$(rcol "$O/RUN.tsv" xp all)" 500 "$A RUN xp sum"
  # v0.2 BOTHOUR columns: [BotHour] online_s and partial, the bot's last reported hour (N1), the N3 flag
  B="$O/BOTHOUR.tsv"
  eq "$(bcol "$B" "$H14" 2 partial)" 1 "$A BOTHOUR partial from the line"
  eq "$(bcol "$B" "$H14" 1 bh_online_s)" 3600 "$A BOTHOUR [BotHour] online_s"
  eq "$(bcol "$B" "$H15" 1 partial)" nd "$A no [BotHour] line: partial nd"
  eq "$(bcol "$B" "$H16" 1 last_h)" 1 "$A bot 1 last reported hour"
  eq "$(bcol "$B" "$H15" 1 last_h)" 0 "$A bot 1 earlier hour"
  eq "$(bcol "$B" "$H15" 4 last_h)" 1 "$A bot 4 (one frozen hour) last hour"
  eq "$(bcol "$B" "$H14" 1 flag_n3)" 0 "$A no xp table, level +0: N3 0"
  # RUN: 11 bot-hour rows of 3600 s (bots 1, 2: hours 13-16; bot 3: 13, 14, 16; bot 4 frozen 0 s); bot 2's hour 14 is partial
  eq "$(rcol "$O/RUN.tsv" bot_h all)" 11.000 "$A RUN bot-hours"
  eq "$(rcol "$O/RUN.tsv" bot_h_nonpartial all)" 10.000 "$A RUN bot-hours without bot 2's partial hour"
  eq "$(rcol "$O/RUN.tsv" turnins_per_bot_h all)" 0.2000 "$A RUN rate: bot 1's 2 turn-ins / 10 non-partial bot-hours"

  # N3 by xp: bot 1 gains 500 xp at level 10, the table says level 10 needs 400 -> flagged; bot 2 (0 xp) not
  printf 'lvl\txp_for_next_level\n5\t2800\n6\t3600\n10\t400\n' > "$T/xp.tsv"
  O2="$T/out-n3-$A"
  bash "$TOOL" --awk "$A" --serverlog "$T/server-bh.log" --perf "$T/perf.log" --roster "$T/roster.tsv" --phases "$T/PHASES.tsv" \
    --conf "$T/on.conf" --xp-table "$T/xp.tsv" --out "$O2" > /dev/null
  eq "$(bcol "$O2/BOTHOUR.tsv" "$H14" 1 flag_n3)" 1 "$A N3: xp above one level"
  eq "$(bcol "$O2/BOTHOUR.tsv" "$H14" 2 flag_n3)" 0 "$A N3: no xp"
  eq "$(hcol "$O2/HOURLY.tsv" 2026-11-25T14:00:00Z all bots_flag_n3)" 1 "$A hourly N3 count"
  eq "$(rcol "$O2/RUN.tsv" bothours_flag_n3 all)" 1 "$A RUN N3 count"
  # N3 by level (no xp table needed) in hour 16: bot 1 goes 10 -> 12 (flagged); bot 3 goes 3 -> 5, below the start level cut
  # n3_min_level = 10 (OB-40 (a')), so not flagged; N3_MIN_LEVEL=1 judges it
  sed -e 's/bot=3 level=4 /bot=3 level=5 /' -e 's/bot=1 level=11 /bot=1 level=12 /' "$T/server.log" > "$T/server-jump.log"
  O2="$T/out-jump-$A"
  bash "$TOOL" --awk "$A" --serverlog "$T/server-jump.log" --perf "$T/perf.log" --roster "$T/roster.tsv" --phases "$T/PHASES.tsv" \
    --conf "$T/off.conf" --out "$O2" > /dev/null
  eq "$(bcol "$O2/BOTHOUR.tsv" "$H16" 1 flag_n3)" 1 "$A N3: level +2 from level 10"
  eq "$(bcol "$O2/BOTHOUR.tsv" "$H16" 3 flag_n3)" 0 "$A N3: level +2 from level 3 is below the cut"
  eq "$(bcol "$O2/BOTHOUR.tsv" "$H16" 2 flag_n3)" 0 "$A N3: level +1"
  eq "$(hcol "$O2/HOURLY.tsv" 2026-11-25T16:00:00Z all bots_flag_n3)" 1 "$A hourly N3 count without [BotHour]"
  eq "$(col "$O2/PARAMS.tsv" n3_min_level)" 10 "$A N3 cut recorded"
  O2="$T/out-jump1-$A"
  N3_MIN_LEVEL=1 bash "$TOOL" --awk "$A" --serverlog "$T/server-jump.log" --perf "$T/perf.log" --roster "$T/roster.tsv" --phases "$T/PHASES.tsv" \
    --conf "$T/off.conf" --out "$O2" > /dev/null
  eq "$(bcol "$O2/BOTHOUR.tsv" "$H16" 3 flag_n3)" 1 "$A N3_MIN_LEVEL=1 judges level 3"
  eq "$(hcol "$O2/HOURLY.tsv" 2026-11-25T16:00:00Z all bots_flag_n3)" 2 "$A hourly N3 count with the cut at 1"
  ok "$A v0.2 partial, last hour, N3"
  eq "$(rcol "$O/RUN.tsv" slots_changed all)" 2 "$A RUN changed slots"
  ok "$A [BotHour] columns"

  # restart inside the run, no PHASES: the restart hour is marked and has no silent count; warm-up minutes leave the max
  { head -n 5 "$T/server.log"; echo "2026-11-25 15:20:00 Daemon PID: 99"; echo "2026-11-25 15:20:05 ERROR: roster snapshot INVALID_FAIL_CLOSED (fixture)"; tail -n +6 "$T/server.log"; } > "$T/server-rs.log"
  O="$T/out-rs-$A"
  bash "$TOOL" --awk "$A" --serverlog "$T/server-rs.log" --perf "$T/perf.log" --roster "$T/roster.tsv" --up 2026-11-25T13:05:39Z \
    --conf "$T/off.conf" --out "$O" > /dev/null
  F="$O/HOURLY.tsv"
  eq "$(hcol "$F" 2026-11-25T15:00:00Z all state)" restart "$A restart hour"
  eq "$(hcol "$F" 2026-11-25T15:00:00Z all silent)" nd "$A no silent count in a restart hour"
  eq "$(col "$O/VALID.tsv" server_starts value)" 2 "$A two starts"
  eq "$(col "$O/VALID.tsv" roster_fail_closed_lines value)" 1 "$A fail-closed roster line counted"
  eq "$(hcol "$F" 2026-11-25T13:00:00Z all tick_warm_min)" 5 "$A 13:06..13:10 are warm-up (up + 300 s)"
  eq "$(hcol "$F" 2026-11-25T13:00:00Z all tick_min)" 49 "$A 13:11..13:59 used"
  ok "$A restart and warm-up"

  # DB pre/post dumps: lost = roster bot missing from characters; rewarded delta; skills; equipment
  mkdir -p "$T/db-$A"
  D="$T/db-$A"
  { echo "# fixture"; printf 'guid\tname\trace\tclass\tlevel\txp\n'; printf '1\ta\t1\t1\t9\t0\n2\tb\t1\t1\t5\t0\n3\tc\t1\t1\t3\t0\n4\td\t1\t1\t1\t0\n'; } > "$D/DB-CHARACTERS-pre-guid.tsv"
  { echo "# fixture"; printf 'guid\tname\trace\tclass\tlevel\txp\n'; printf '1\ta\t1\t1\t11\t0\n2\tb\t1\t1\t7\t0\n3\tc\t1\t1\t4\t0\n'; } > "$D/DB-CHARACTERS-post-guid.tsv"
  { echo "# fixture"; printf 'guid\tquest\tstatus\trewarded\n'; printf '1\t10\t1\t1\n1\t11\t1\t1\n2\t10\t3\t0\n'; } > "$D/DB-QUESTSTATUS-pre-guid.tsv"
  { echo "# fixture"; printf 'guid\tquest\tstatus\trewarded\n'; printf '1\t10\t1\t1\n1\t11\t1\t1\n1\t12\t1\t1\n2\t10\t1\t1\n2\t13\t1\t1\n'; } > "$D/DB-QUESTSTATUS-post-guid.tsv"
  { echo "# fixture"; printf 'guid\tskill\tvalue\tmax\n'; printf '1\t182\t1\t75\n2\t129\t5\t75\n'; } > "$D/DB-SKILLS-pre-guid.tsv"
  { echo "# fixture"; printf 'guid\tskill\tvalue\tmax\n'; printf '1\t182\t30\t75\n2\t129\t9\t75\n3\t186\t1\t75\n'; } > "$D/DB-SKILLS-post-guid.tsv"
  { echo "# fixture"; printf 'guid\tbag\tslot\titem\titem_template\n'; printf '1\t0\t4\t100\t2000\n1\t0\t15\t101\t2001\n1\t255\t23\t102\t3000\n'; } > "$D/DB-INVENTORY-pre-guid.tsv"
  { echo "# fixture"; printf 'guid\tbag\tslot\titem\titem_template\n'; printf '1\t0\t4\t100\t2000\n1\t0\t15\t105\t2100\n1\t0\t6\t106\t2200\n'; } > "$D/DB-INVENTORY-post-guid.tsv"
  O="$T/out-db-$A"
  bash "$TOOL" --awk "$A" --serverlog "$T/server-bh.log" --perf "$T/perf.log" --roster "$T/roster.tsv" --phases "$T/PHASES.tsv" \
    --conf "$T/on.conf" --pre "$D" --post "$D" --out "$O" > /dev/null
  R="$O/RUN.tsv"
  eq "$(rcol "$R" lost_pre all)" 0 "$A all roster bots in the pre-dump"
  eq "$(rcol "$R" lost_post all)" 1 "$A bot 4 missing from post characters = lost"
  eq "$(rcol "$R" lost_post A)" 1 "$A lost bot 4 is cohort A"
  eq "$(rcol "$R" rewarded_delta all)" 3 "$A rewarded delta (1: +1, 2: +2)"
  eq "$(rcol "$R" prof_share_learned_post all)" 0.5000 "$A primary learned post (bots 1, 3 of 4)"
  eq "$(rcol "$R" prof_share_gt1_post all)" 0.2500 "$A primary > 1 post (bot 1)"
  eq "$(rcol "$R" prof_share_gt1_pre all)" 0.0000 "$A primary > 1 pre (182 at 1)"
  eq "$(rcol "$R" primary_skill_points_delta all)" 30 "$A primary skill points delta (29 + 1)"
  eq "$(rcol "$R" equipped_slots_changed all)" 2 "$A slots 15 (2001->2100) and 6 (new); bag 255 ignored"
  eq "$(rcol "$R" level_p50_post all)" 7 "$A level median post over present roster bots"
  eq "$(rcol "$R" ratio_xp all)" missing "$A no DB-PREPOST2: no ratio rows"

  # v0.2: OB-40 DB-PREPOST2 (diff v2) next to the post dumps -> [BotHour] / DB ratios over the bots in both dumps
  { echo "# OB-40 fixture"
    printf 'guid\tname\tclass\tlevel_pre\tlevel_post\td_level\tcumxp_pre\tcumxp_post\txp\td_deaths\td_money\td_totaltime\tskill_ups\tskills_learned\tslots_changed\tturnins_first\td_qrows\tin\n'
    printf '1\ta\t1\t9\t11\t2\t0\t1000\t1000\t2\t0\t7200\t6\t0\t4\t2\t2\tpre+post\n'
    printf '2\tb\t1\t5\t7\t2\t500\t400\t-100\t0\t0\t7200\t0\t0\t0\t0\t1\tpre+post\n'
    printf '3\tc\t1\t\t4\t\t\t900\t\t5\t0\t9000\t9\t0\t9\t9\t9\t+post\n'; } > "$D/DB-PREPOST2-guid.tsv"
  O="$T/out-pp-$A"
  bash "$TOOL" --awk "$A" --serverlog "$T/server-bh.log" --perf "$T/perf.log" --roster "$T/roster.tsv" --phases "$T/PHASES.tsv" \
    --conf "$T/on.conf" --pre "$D" --post "$D" --out "$O" > /dev/null
  R="$O/RUN.tsv"
  eq "$(rcol "$R" db_bots all)" 2 "$A DB-PREPOST2: bot 3 (post only) left out"
  eq "$(rcol "$R" db_xp_neg_bots all)" 1 "$A bot 2 DB xp < 0 flagged"
  eq "$(rcol "$R" db_xp all)" 900 "$A DB xp sum (raw, 1000 - 100)"
  eq "$(rcol "$R" ratio_xp all)" 0.5556 "$A xp ratio 500 / 900"
  eq "$(rcol "$R" ratio_turnins_first all)" 0.5000 "$A first turn-ins (2 - 1) / 2"
  eq "$(rcol "$R" ratio_deaths all)" 0.5000 "$A deaths 1 / 2"
  eq "$(rcol "$R" ratio_slots_changed all)" 0.5000 "$A slots 2 / 4"
  eq "$(rcol "$R" ratio_skill_ups all)" 0.5000 "$A skill ups 3 / 6"
  eq "$(rcol "$R" ratio_online all)" 0.5000 "$A [BotHour] online 7200 s / DB totaltime 14400 s"
  eq "$(rcol "$R" db_totaltime_h B)" 2.000 "$A cohort B (bot 1) DB totaltime"
  eq "$(rcol "$R" ratio_xp A)" nd "$A cohort A (bot 2): DB xp -100 -> no ratio"
  ok "$A v0.2 DB-PREPOST2 ratios"
  ok "$A run level from DB dumps"

  # a conf without Telemetry.Enable (every run before #640): the tool still writes and records the key as unset
  printf 'AiPlayerbot.ActivityTrace = 1\n' > "$T/nokey.conf"
  O="$T/out-nokey-$A"
  bash "$TOOL" --awk "$A" --serverlog "$T/server.log" --perf "$T/perf.log" --roster "$T/roster.tsv" --phases "$T/PHASES.tsv" \
    --conf "$T/nokey.conf" --out "$O" > /dev/null || fail "$A conf without Telemetry.Enable must not fail"
  eq "$(col "$O/PARAMS.tsv" telemetry_enable)" unset "$A telemetry_enable unset"
  eq "$(col "$O/PARAMS.tsv" activity_trace)" 1 "$A activity_trace read"
  ok "$A conf without the telemetry key"
done

# usage errors
if bash "$TOOL" --serverlog "$T/server.log" > /dev/null 2>&1; then fail "missing args must fail"; fi
if bash "$TOOL" --serverlog "$T/nope.log" --perf "$T/perf.log" --roster "$T/roster.tsv" --out "$T/x" > /dev/null 2>&1; then fail "unreadable input must fail"; fi
ok "usage errors"
