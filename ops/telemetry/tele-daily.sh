#!/usr/bin/env bash
# tele-daily.sh - the ADR-0031 daily numbers from ONE telemetry file (twow-repo#640, TELE-01 v1). Nothing else is read: no DB, no
# server log. Input: <name>-YYYY-MM-DD.log written by AiPlayerbot.Telemetry.Enable (lines "<ts>Z [Tag] k=v k=v ...").
#
# usage: tele-daily.sh <telemetry-file> [YYYY-MM-DD]     (the date only filters lines; a day file holds one day anyway)
# output: "key value" lines, sorted by the order below; every key is always printed (0 or "-" when there was no data).
#   bot_minutes            sum of the per-minute online roster bots ([Census] faction=all)
#   census_minutes         number of minutes with a census
#   lost_offline_max       max (desired - online) over the day; 0 = no roster bot missing
#   lost_stale_max         max bots without an update for 120 s (stale, both factions)
#   level_p50              latest level median of the two factions (mean of A and H), "-" without a [Census] state=levels line
#   quest_accepted/turned_in/abandoned, turn_in_per_bot_h, level_ups, level_up_per_bot_h
#   deaths_<cause>, deaths_total, deaths_per_bot_h_<cause>
#   unstuck_<source>, unstuck_total, unstuck_per_bot_h_<source>
#   reason_<reason>_min    minutes of bot time per T4 reason; idle_min = the idle reasons together; idle_share
#   trip_<purpose>_p50     median of the minute p50 values (minutes with trips only), "-" when none; trip_<purpose>_n
#   minutes_<tag>          number of minute lines per tag (Unstuck Death Quest Trip IdleWhy): 1440 expected per full day
set -euo pipefail

file="${1:-}"
day="${2:-}"
if [ -z "$file" ] || [ ! -f "$file" ]; then
  echo "usage: tele-daily.sh <telemetry-file> [YYYY-MM-DD]" >&2
  exit 2
fi

LC_ALL=C awk -v day="$day" '
function kv(   i, p, n, a) {
  delete v
  for (i = 3; i <= NF; i++) {
    p = index($i, "=")
    if (p > 1) v[substr($i, 1, p - 1)] = substr($i, p + 1)
  }
}
function push(name, x,   n) { n = ++cnt[name]; val[name, n] = x + 0 }
function median(name,   n, i, j, t, m) {
  n = cnt[name]
  if (n == 0) return "-"
  for (i = 1; i <= n; i++) tmp[i] = val[name, i]
  for (i = 2; i <= n; i++) { t = tmp[i]; for (j = i - 1; j >= 1 && tmp[j] > t; j--) tmp[j + 1] = tmp[j]; tmp[j + 1] = t }
  return (n % 2) ? tmp[(n + 1) / 2] : (tmp[n / 2] + tmp[n / 2 + 1]) / 2
}
function per(x) { return botmin > 0 ? sprintf("%.4f", x / (botmin / 60)) : "0" }
BEGIN {
  nc = split("creature fall drown lava other", causes, " ")
  ns = split("move_stuck move_long_stuck combat_stuck combat_long_stuck unstuck_default posstuck quest_rescue s7_leader_stuck s7_no_progress reach_ignore reach_player_master stuck_combat", sources, " ")
  nr = split("quest_travel quest_work grind grind_idle stuck combat other idle_no_target idle_cooldown idle_expired idle_resting idle_unknown dead parked group", reasons, " ")
  np = split("quest_giver objective turnin grind vendor trainer gather explore other", purposes, " ")
  nt = split("Unstuck Death Quest Trip IdleWhy", tags, " ")
}
{
  if (day != "" && index($1, day) != 1) next
  tag = $2
  kv()
  if (tag == "[Census]") {
    if (v["faction"] == "all" && ("online" in v)) { botmin += v["online"]; cmin++; off = v["offline"] + 0; if (off > offmax) offmax = off }
    else if (v["state"] == "levels") { lv[v["faction"]] = v["level_p50"] }
    else if (("stale" in v)) { st[$1] += v["stale"] }
  } else if (tag == "[Quest]" && v["state"] == "minute") {
    qa += v["accepted"]; qt += v["turned_in"]; qb += v["abandoned"]; lu += v["level_ups"]; mins["Quest"]++
  } else if (tag == "[Death]" && v["state"] == "minute") {
    for (i = 1; i <= nc; i++) dc[causes[i]] += v[causes[i]]
    mins["Death"]++
  } else if (tag == "[Unstuck]" && v["state"] == "minute") {
    for (i = 1; i <= ns; i++) us[sources[i]] += v[sources[i]]
    mins["Unstuck"]++
  } else if (tag == "[IdleWhy]" && v["state"] == "minute") {
    for (i = 1; i <= nr; i++) rs[reasons[i]] += v[reasons[i] "_s"]
    mins["IdleWhy"]++
  } else if (tag == "[Trip]" && v["state"] == "minute") {
    for (i = 1; i <= np; i++) {
      n = v[purposes[i] "_n"] + 0
      tn[purposes[i]] += n
      if (n > 0) push("trip_" purposes[i], v[purposes[i] "_p50"])
    }
    mins["Trip"]++
  }
}
END {
  for (k in st) if (st[k] > stalemax) stalemax = st[k]
  print "bot_minutes", botmin + 0
  print "census_minutes", cmin + 0
  print "lost_offline_max", offmax + 0
  print "lost_stale_max", stalemax + 0
  if (("A" in lv) && ("H" in lv)) l = (lv["A"] + lv["H"]) / 2; else if ("A" in lv) l = lv["A"]; else if ("H" in lv) l = lv["H"]; else l = "-"
  print "level_p50", l
  print "quest_accepted", qa + 0
  print "quest_turned_in", qt + 0
  print "quest_abandoned", qb + 0
  print "turn_in_per_bot_h", per(qt)
  print "level_ups", lu + 0
  print "level_up_per_bot_h", per(lu)
  total = 0
  for (i = 1; i <= nc; i++) { print "deaths_" causes[i], dc[causes[i]] + 0; total += dc[causes[i]] }
  print "deaths_total", total
  for (i = 1; i <= nc; i++) print "deaths_per_bot_h_" causes[i], per(dc[causes[i]])
  total = 0
  for (i = 1; i <= ns; i++) { print "unstuck_" sources[i], us[sources[i]] + 0; total += us[sources[i]] }
  print "unstuck_total", total
  for (i = 1; i <= ns; i++) print "unstuck_per_bot_h_" sources[i], per(us[sources[i]])
  all = 0; idle = 0
  for (i = 1; i <= nr; i++) {
    print "reason_" reasons[i] "_min", sprintf("%.2f", rs[reasons[i]] / 60)
    all += rs[reasons[i]]
    if (reasons[i] ~ /^idle_/) idle += rs[reasons[i]]
  }
  print "idle_min", sprintf("%.2f", idle / 60)
  print "idle_share", (all > 0 ? sprintf("%.4f", idle / all) : "0")
  for (i = 1; i <= np; i++) { print "trip_" purposes[i] "_p50", median("trip_" purposes[i]); print "trip_" purposes[i] "_n", tn[purposes[i]] + 0 }
  for (i = 1; i <= nt; i++) print "minutes_" tolower(tags[i]), mins[tags[i]] + 0
}
' "$file"
