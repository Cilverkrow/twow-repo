# tele-hourly.awk - per-hour ADR-0031 metric table of one test run (twow-repo#640 TELE-01, Stage A).
# POSIX awk (mawk and gawk). Called by tele-hourly.sh; see ops/telemetry/README.md for the columns and the NODATA rules.
#
# Inputs, in this order:
#   1. roster file: one roster bot per line, guid in column 1 (tab or space), optional faction and role in columns 2-3;
#      lines starting with '#' and a header line whose column 1 is not a number are skipped.
#   2. perf log: "YYYY-MM-DD HH:MM:SS Tick stats: interval=60s ticks=.. p50=..ms p95=..ms p99=..ms max=..ms over100=.. ..."
#   3. the filtered server log (stdin "-"): [BotActivity], [BotHour] and server start lines ("Daemon PID:").
# Variables (-v):
#   out      output directory (BOTHOUR.tsv, HOURLY.tsv, VALID.tsv)
#   from_s   window start, unix seconds (0 = the first line)
#   to_s     window end, unix seconds (0 = the last line)
#   up_s     server up, unix seconds (0 = the first start line); the tick max skips up_s .. up_s + startup_s
#   startup_s  tick warm-up excluded from the max (default 300, the ADR-0031 template rule)
#   settle_s   an hour is complete once the log reaches its end + settle_s (default 300: the [BotActivity] line of hour h is
#              written at the first sample after h+1:00)
#   telemetry  value of AiPlayerbot.Telemetry.Enable in the run's config ("" = not set / unknown)
#   activity   value of AiPlayerbot.ActivityTrace in the run's config ("" = unknown)
#   end_s      the server log's last timestamp of any line, unix seconds (0 = the last read line)
#   xptab      optional XP table "lvl<TAB>xp_for_next_level" with a header (OB-40 player_xp_for_level-832.tsv) for the N3 flag
#   n3_min_level  lowest start level the N3 flag judges (default 10); lower bot-hours read 0

function civil_days(y, m, d,    era, yoe, doy, doe) {
    # days since 1970-01-01 (Howard Hinnant's days_from_civil), integer arithmetic only
    if (m <= 2) y -= 1
    era = int((y >= 0 ? y : y - 399) / 400)
    yoe = y - era * 400
    doy = int((153 * (m + (m > 2 ? -3 : 9)) + 2) / 5) + d - 1
    doe = yoe * 365 + int(yoe / 4) - int(yoe / 100) + doy
    return era * 146097 + doe - 719468
}

# "2026-11-25 13:07:04" (two fields) or "2026-11-25T13:07:04[.frac]Z" (one field) -> unix seconds; -1 if neither
function line_epoch(    s) {
    if ($1 ~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]/) {
        s = $1
        return civil_days(substr(s, 1, 4) + 0, substr(s, 6, 2) + 0, substr(s, 9, 2) + 0) * 86400 + \
            substr(s, 12, 2) * 3600 + substr(s, 15, 2) * 60 + substr(s, 18, 2)
    }
    if ($1 ~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/ && $2 ~ /^[0-9][0-9]:[0-9][0-9]:[0-9][0-9]$/)
        return civil_days(substr($1, 1, 4) + 0, substr($1, 6, 2) + 0, substr($1, 9, 2) + 0) * 86400 + \
            substr($2, 1, 2) * 3600 + substr($2, 4, 2) * 60 + substr($2, 7, 2)
    return -1
}

function iso(t,    d, z, era, doe, yoe, y, doy, mp, dd, mm) {
    # unix seconds -> "YYYY-MM-DDTHH:MM:SSZ" (civil_from_days)
    d = int(t / 86400); z = d + 719468
    era = int((z >= 0 ? z : z - 146096) / 146097)
    doe = z - era * 146097
    yoe = int((doe - int(doe / 1460) + int(doe / 36524) - int(doe / 146096)) / 365)
    y = yoe + era * 400
    doy = doe - (365 * yoe + int(yoe / 4) - int(yoe / 100))
    mp = int((5 * doy + 2) / 153)
    dd = doy - int((153 * mp + 2) / 5) + 1
    mm = mp + (mp < 10 ? 3 : -9)
    if (mm <= 2) y += 1
    t -= d * 86400
    return sprintf("%04d-%02d-%02dT%02d:%02d:%02dZ", y, mm, dd, int(t / 3600), int((t % 3600) / 60), t % 60)
}

# value of key k in the current line's k=v fields, from field `first` on; "" if absent
function kv(k, first,    i, n) {
    n = length(k) + 1
    for (i = first; i <= NF; i++)
        if (substr($i, 1, n) == k "=")
            return substr($i, n + 1)
    return ""
}

function tagpos(tag,    i) {
    for (i = 1; i <= NF; i++)
        if ($i == tag)
            return i
    return 0
}

# median of v[1..n] (sorts v in place; insertion sort, n <= a few hundred)
function median(v, n,    i, j, x) {
    if (n < 1) return "nd"
    for (i = 2; i <= n; i++) {
        x = v[i]; j = i - 1
        while (j >= 1 && v[j] > x) { v[j + 1] = v[j]; j-- }
        v[j + 1] = x
    }
    if (n % 2) return v[(n + 1) / 2]
    return (v[n / 2] + v[n / 2 + 1]) / 2
}

function ratio(a, b) {
    if (a == "nd" || b == "nd" || b + 0 <= 0) return "nd"
    return sprintf("%.4f", a / b)
}

function ms(x) { sub(/ms$/, "", x); return x + 0 }

# 1 = the bot-hour's partial=1 ([BotHour] of the first hour after login); such bot-hours stay out of the rates (v0.2, OB-40)
function bhpartial(g, h) { return (((g, h) in bh) && bhv[g, h, "partial"] == "1") }

# N3 flag (v0.2, OB-40): level +2 or more in one hour, or [BotHour] xp above the XP of one whole level at the hour's start
# (factory / LevelFloor jumps look like the bot's own progress). 1/0; nd when neither check can be made.
# Both rules apply only from start level n3_min_level on (default 10, OB-40 (a') 28.11.2026): below it +2 levels an hour is
# normal levelling, and the xp rule fires on every such hour too (XPForLevel rises with the level). Lower bot-hours read 0.
function n3flag(g, h,    have, f, ls) {
    have = 0; f = 0
    if ((g, h) in lvl) { have = 1; if (lup[g, h] >= 2) f = 1; ls = lvl[g, h] - lup[g, h] }
    else if ((g, h) in bh) ls = lvlbh[g, h]
    if (nxp > 0 && ((g, h) in bh) && bhv[g, h, "xp"] != "" && ((ls + 0) in XPN)) {
        have = 1
        if (bhv[g, h, "xp"] + 0 > XPN[ls + 0]) f = 1
    }
    if (have && ls + 0 < n3_min_level + 0) f = 0
    return (have ? f : "nd")
}

BEGIN {
    FS = "[ \t]+"
    if (startup_s == "") startup_s = 300
    if (settle_s == "") settle_s = 300
    if (report_min_s == "") report_min_s = 600   # a [BotActivity] line with fewer credited seconds is "frozen" (gap only)
    if (n3_min_level == "") n3_min_level = 10    # N3 flag: lowest start level judged (OB-40 (a'))
    split("quest grind grind_idle stuck combat other idle dead parked group", KIND, " ")
    NKIND = 10
    # [BotHour] fields (Stage B; core TeleHourPolicy.h): summed per hour, and averaged per reporting bot
    NSUM = split("xp turnins_ok turnins_rep deaths slots_changed upgrades equip_loops skill_ups gs_delta", SUMF, " ")
    for (k = 1; k <= NSUM; k++) SI[SUMF[k]] = k
    # output names: a [BotHour] field that clashes with a [BotActivity] column gets the prefix bh_
    for (k = 1; k <= NSUM; k++) OUTN[k] = (SUMF[k] == "level_ups" ? "bh_level_ups" : SUMF[k])
    NMEAN = split("ilvl_avg empty_slots gs", MEANF, " ")
    # vanilla 1.12 primary professions (ADR-0031 "primary professions")
    split("164 165 171 182 186 197 202 333 393 755", P, " ")
    for (i in P) PRIMARY[P[i]] = 1
    starts = 0; first_s = -1; last_s = -1; perf_lines = 0; act_lines = 0; bh_lines = 0; bad_ts = 0
    # v0.2 (OB-40 28.11.2026): XP needed for the next level, for the N3 flag (xp in one hour above one whole level)
    nxp = 0
    if (xptab != "") {
        while ((getline xl < xptab) > 0) {
            split(xl, XF, "\t")
            if (XF[1] ~ /^[0-9]+$/ && XF[2] ~ /^[0-9]+$/) { XPN[XF[1] + 0] = XF[2] + 0; nxp++ }
        }
        close(xptab)
    }
}

# 1. roster
FILENAME == ARGV[1] {
    if ($0 ~ /^#/ || $1 !~ /^[0-9]+$/) next
    if (!($1 in roster)) { roster[$1] = 1; nroster++ }
    fac[$1] = (NF >= 2 ? $2 : "nd"); rol[$1] = (NF >= 3 ? $3 : "nd")
    next
}

# 2. perf log: Tick stats per minute, keyed by clock hour
FILENAME == ARGV[2] {
    if (index($0, "Tick stats:") == 0) next
    t = line_epoch(); if (t < 0) { bad_ts++; next }
    if (from_s + 0 > 0 && t < from_s + 0) next
    if (to_s + 0 > 0 && t > to_s + 0) next
    h = int(t / 3600)
    p = tagpos("stats:") + 1
    p99 = ms(kv("p99", p)); mx = ms(kv("max", p)); o100 = kv("over100", p) + 0; o200 = kv("over200", p) + 0
    tick_n[h]++; perf_lines++
    hours[h] = 1
    if (up_s + 0 > 0 && t >= up_s + 0 && t < up_s + startup_s) { tick_warm[h]++; if (mx > tick_warm_max[h]) tick_warm_max[h] = mx; next }
    tick_used[h]++
    if (mx > tick_max[h]) tick_max[h] = mx
    if (p99 > tick_p99max[h]) tick_p99max[h] = p99
    if (p99 > 1000) tick_p99gt[h]++
    tick_o100[h] += o100; tick_o200[h] += o200
    next
}

# 3. server log
{
    t = line_epoch()
    if (t < 0) { bad_ts++; next }
    if (first_s < 0) first_s = t
    last_s = t
    if (index($0, "Daemon PID:") > 0) { starts++; start_at[starts] = t; next }
    # ADR-0031 G1 / ADR-0011: a roster snapshot that failed closed (lost-bot gate; counted, the hour is not judged here)
    if (index($0, "SNAPSHOT_HASH_MISMATCH") > 0 || index($0, "INVALID_FAIL_CLOSED") > 0) { failclosed++; next }
    p = tagpos("[BotActivity]")
    if (p > 0) {
        g = kv("bot", p + 1); h = kv("hour", p + 1)
        if (g == "" || h == "") next
        h += 0
        if (from_s + 0 > 0 && (h + 1) * 3600 <= from_s + 0) next
        if (to_s + 0 > 0 && h * 3600 >= to_s + 0) next
        act_lines++
        if (!((g, h) in lvl)) { bots_seen[g] = 1 }
        lvl[g, h] = kv("level", p + 1) + 0
        on = 0
        for (k = 1; k <= NKIND; k++) on += kv(KIND[k], p + 1) + 0
        online[g, h] = on; parked[g, h] = kv("parked", p + 1) + 0
        hours[h] = 1
        next
    }
    p = tagpos("[BotHour]")
    if (p > 0) {
        g = kv("bot", p + 1); h = kv("hour", p + 1)
        if (g == "" || h == "") next
        h += 0
        if (from_s + 0 > 0 && (h + 1) * 3600 <= from_s + 0) next
        if (to_s + 0 > 0 && h * 3600 >= to_s + 0) next
        bh_lines++; bh[g, h] = 1; hours[h] = 1; bh_hour[h] = 1; bots_seen[g] = 1
        for (k = 1; k <= NSUM; k++) bhv[g, h, SUMF[k]] = kv(SUMF[k], p + 1)
        for (k = 1; k <= NMEAN; k++) bhv[g, h, MEANF[k]] = kv(MEANF[k], p + 1)
        bhv[g, h, "online_s"] = kv("online_s", p + 1)
        bhv[g, h, "partial"] = kv("partial", p + 1)
        lvlbh[g, h] = kv("level", p + 1) + 0
        # prof=171:120,182:95 (primary + secondary skill lines the bot has)
        pr = kv("prof", p + 1); learned = 0; gt1 = 0
        if (pr != "" && pr != "-") {
            n = split(pr, PP, ",")
            for (k = 1; k <= n; k++) {
                split(PP[k], IV, ":")
                if (IV[1] in PRIMARY) { learned = 1; if (IV[2] + 0 > 1) gt1 = 1 }
            }
        }
        plearn[g, h] = learned; pgt1[g, h] = gt1
        next
    }
}

END {
    # the filtered stream ends at the last read line; the log itself may run on (end_s from the wrapper)
    if (end_s + 0 > last_s) last_s = end_s + 0
    if (from_s + 0 <= 0) from_s = first_s
    if (to_s + 0 <= 0) to_s = last_s
    hmin = -1; hmax = -1
    for (h in hours) { h += 0; if (hmin < 0 || h < hmin) hmin = h; if (h > hmax) hmax = h }
    # restarts: every start after the first splits the run; its clock hour is "restart"
    for (i = 2; i <= starts; i++) restart_h[int(start_at[i] / 3600)] = 1
    tele_state = (bh_lines > 0 ? "on" : (telemetry == "" ? "absent" : (telemetry + 0 == 0 ? "off" : "no_lines")))
    act_state = (act_lines > 0 ? "on" : (activity == "" ? "absent" : (activity + 0 == 0 ? "off" : "no_lines")))

    bf = out "/BOTHOUR.tsv"; hf = out "/HOURLY.tsv"; vf = out "/VALID.tsv"
    printf "hour\thour_utc\tbot\tcohort\tfaction\trole\tlevel\tlevel_up\tonline_s\tparked_s\tbothour" > bf
    for (k = 1; k <= NSUM; k++) printf "\t%s", OUTN[k] > bf
    for (k = 1; k <= NMEAN; k++) printf "\t%s", MEANF[k] > bf
    printf "\tprof_learned\tprof_gt1\tnoxp_h\tbh_online_s\tpartial\tlast_h\tflag_n3\n" > bf

    printf "hour\thour_utc\tcohort\tstate\troster\treporting\tfrozen\tsilent\tbot_h\tactive_h\tlevel_p50\tlevel_ups\tlevel_ups_per_bot_h" > hf
    printf "\ttick_min\ttick_max\ttick_p99_max\ttick_min_p99_gt1000\ttick_over100\ttick_over200\ttick_warm_min\ttick_warm_max" > hf
    printf "\tbothour_bots" > hf
    for (k = 1; k <= NSUM; k++) printf "\t%s", OUTN[k] > hf
    printf "\tturnins_per_bot_h\tdeaths_per_bot_h\tskill_ups_per_bot_h\tupgrades_per_bot_h" > hf
    for (k = 1; k <= NMEAN; k++) printf "\t%s_mean", MEANF[k] > hf
    printf "\tprof_share_learned\tprof_share_gt1\tbots_noxp24\tbothour_partial\tbots_flag_n3\n" > hf

    if (hmin < 0) { print "window\tempty" > vf; exit 0 }

    # per bot: level steps between consecutive reported hours, and consecutive online hours without XP
    for (g in bots_seen) {
        prev = -1
        noxp = 0
        for (h = hmin; h <= hmax; h++) {
            # N1 (v0.2): the bot's last reported hour; its [BotHour] line, if any, misses the time after the last roll
            if (((g, h) in lvl) || ((g, h) in bh)) lasth[g] = h
            if ((g, h) in lvl) {
                if (prev >= 0 && lvl[g, h] > prev) lup[g, h] = lvl[g, h] - prev; else lup[g, h] = 0
                prev = lvl[g, h]
            }
            if ((g, h, "xp") in bhv && bhv[g, h, "xp"] != "") {
                if (bhv[g, h, "xp"] + 0 > 0) noxp = 0
                else if (((g, h) in online && online[g, h] - parked[g, h] > 0) || bhv[g, h, "online_s"] + 0 > 0) noxp++
                noxp_h[g, h] = noxp
            }
        }
    }

    for (h = hmin; h <= hmax; h++) {
        complete = (last_s >= (h + 1) * 3600 + settle_s)
        partial = (h * 3600 < from_s || (h + 1) * 3600 > to_s)
        state = (h in restart_h ? "restart" : (!complete ? "settle" : (partial ? "partial" : "ok")))
        for (c = 0; c < 3; c++) {
            co = (c == 0 ? "all" : (c == 1 ? "A" : "B"))
            nrep = 0; nfro = 0; nsil = 0; bot_s = 0; act_s = 0; act_np = 0; ups = 0; nl = 0; nbh = 0; npart = 0; nn3 = 0
            for (k = 1; k <= NSUM; k++) { S[k] = 0; SR[k] = 0 }
            for (k = 1; k <= NMEAN; k++) { M[k] = 0; MN[k] = 0 }
            pl = 0; pg = 0; n24 = 0; nroster_c = 0
            delete LV
            for (g in roster) {
                gc = (g % 2 ? "B" : "A")
                if (c > 0 && gc != co) continue
                nroster_c++
                if (!((g, h) in lvl)) nsil++
            }
            for (g in bots_seen) {
                gc = (g % 2 ? "B" : "A")
                if (c > 0 && gc != co) continue
                if ((g, h) in lvl) {
                    if (online[g, h] >= report_min_s) nrep++; else nfro++
                    bot_s += online[g, h]; act_s += online[g, h] - parked[g, h]; ups += lup[g, h]
                    if (!bhpartial(g, h)) act_np += online[g, h] - parked[g, h]
                    LV[++nl] = lvl[g, h]
                }
                if (n3flag(g, h) == 1) nn3++
            }
            for (gh in bh) {
                split(gh, GH, SUBSEP); g = GH[1]
                if (GH[2] + 0 != h) continue
                gc = (g % 2 ? "B" : "A")
                if (c > 0 && gc != co) continue
                nbh++
                for (k = 1; k <= NSUM; k++) S[k] += bhv[g, h, SUMF[k]] + 0
                if (bhpartial(g, h)) npart++
                else for (k = 1; k <= NSUM; k++) SR[k] += bhv[g, h, SUMF[k]] + 0
                for (k = 1; k <= NMEAN; k++) if (bhv[g, h, MEANF[k]] != "") { M[k] += bhv[g, h, MEANF[k]]; MN[k]++ }
                pl += plearn[g, h]; pg += pgt1[g, h]
                if (((g, h) in noxp_h) && noxp_h[g, h] >= 24) n24++
            }
            # NODATA: silent is only judged for complete hours with [BotActivity] on; bot-hours need [BotActivity]
            rep_s = (act_state == "on" ? nrep : "nd")
            fro_s = (act_state == "on" ? nfro : "nd")
            sil_s = (act_state == "on" && complete && nroster > 0 && !(h in restart_h) ? nsil : "nd")
            both = (act_state == "on" ? sprintf("%.3f", bot_s / 3600) : "nd")
            acth = (act_state == "on" ? sprintf("%.3f", act_s / 3600) : "nd")
            acthr = (act_state == "on" ? act_s / 3600 : "nd")   # unrounded denominator of the level-up rate
            # [BotHour] rates (v0.2): numerator and denominator without the partial=1 bot-hours (OB-40 28.11.2026)
            actnp = (act_state == "on" ? act_np / 3600 : "nd")
            lp50 = (act_state == "on" ? median(LV, nl) : "nd")
            upss = (act_state == "on" ? ups : "nd")
            printf "%d\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s", h, iso(h * 3600), co, state, \
                (nroster > 0 ? nroster_c : "nd"), rep_s, fro_s, sil_s, both, acth, lp50, upss, ratio(upss, acthr) > hf
            if (c == 0 && (h in tick_n)) {
                printf "\t%d\t%s\t%s\t%d\t%d\t%d\t%d\t%s", tick_used[h] + 0, (tick_used[h] ? tick_max[h] + 0 : "nd"), \
                    (tick_used[h] ? tick_p99max[h] + 0 : "nd"), tick_p99gt[h] + 0, tick_o100[h] + 0, tick_o200[h] + 0, \
                    tick_warm[h] + 0, (tick_warm[h] ? tick_warm_max[h] + 0 : "nd") > hf
            } else
                printf "\tnd\tnd\tnd\tnd\tnd\tnd\tnd\tnd" > hf
            if (tele_state == "on" && (h in bh_hour)) {
                printf "\t%d", nbh > hf
                for (k = 1; k <= NSUM; k++) printf "\t%d", S[k] > hf
                printf "\t%s\t%s\t%s\t%s", ratio(SR[SI["turnins_ok"]], actnp), ratio(SR[SI["deaths"]], actnp), ratio(SR[SI["skill_ups"]], actnp), ratio(SR[SI["upgrades"]], actnp) > hf
                for (k = 1; k <= NMEAN; k++) printf "\t%s", (MN[k] ? sprintf("%.2f", M[k] / MN[k]) : "nd") > hf
                printf "\t%s\t%s\t%d\t%d\t%d\n", ratio(pl, nbh), ratio(pg, nbh), n24, npart, nn3 > hf
            } else {
                printf "\t%s", (tele_state == "on" ? 0 : "nd") > hf
                for (k = 1; k <= NSUM + 4 + NMEAN + 3; k++) printf "\tnd" > hf
                # bots_flag_n3 needs [BotActivity] levels only, so it is set without [BotHour] too
                printf "\tnd\t%s\n", (act_state == "on" ? nn3 : "nd") > hf
            }
        }
        # per bot-hour rows (for cluster bootstrap / strata)
        for (g in bots_seen) {
            if (!((g, h) in lvl) && !((g, h) in bh)) continue
            gc = (g % 2 ? "B" : "A")
            printf "%d\t%s\t%s\t%s\t%s\t%s", h, iso(h * 3600), g, gc, ((g in fac) ? fac[g] : "nd"), ((g in rol) ? rol[g] : "nd") > bf
            if ((g, h) in lvl)
                printf "\t%d\t%d\t%d\t%d", lvl[g, h], lup[g, h], online[g, h], parked[g, h] > bf
            else
                printf "\t%d\tnd\tnd\tnd", lvlbh[g, h] > bf
            if ((g, h) in bh) {
                printf "\t1" > bf
                for (k = 1; k <= NSUM; k++) printf "\t%s", (bhv[g, h, SUMF[k]] == "" ? "nd" : bhv[g, h, SUMF[k]]) > bf
                for (k = 1; k <= NMEAN; k++) printf "\t%s", (bhv[g, h, MEANF[k]] == "" ? "nd" : bhv[g, h, MEANF[k]]) > bf
                printf "\t%d\t%d\t%s", plearn[g, h], pgt1[g, h], (((g, h) in noxp_h) ? noxp_h[g, h] : "nd") > bf
                printf "\t%s\t%s", (bhv[g, h, "online_s"] == "" ? "nd" : bhv[g, h, "online_s"]), (bhv[g, h, "partial"] == "" ? "nd" : bhv[g, h, "partial"]) > bf
            } else {
                printf "\t0" > bf
                for (k = 1; k <= NSUM + NMEAN + 3; k++) printf "\tnd" > bf
                printf "\tnd\tnd" > bf
            }
            printf "\t%d\t%s\n", (lasth[g] == h), n3flag(g, h) > bf
        }
    }
    # bots of the log that are not in the roster (they are counted in BOTHOUR, not in silent)
    extra = 0; nseen = 0   # counted, not length(array): POSIX awk has no array length
    for (g in bots_seen) { nseen++; if (nroster > 0 && !(g in roster)) extra++ }

    print "key\tvalue" > vf
    printf "window_from\t%s\nwindow_to\t%s\nfirst_line\t%s\nlast_line\t%s\n", iso(from_s), iso(to_s), iso(first_s), iso(last_s) > vf
    printf "hours\t%d\nserver_starts\t%d\nsegments\t%d\n", hmax - hmin + 1, starts, (starts > 1 ? starts : 1) > vf
    printf "roster\t%s\nbots_in_log\t%d\nbots_not_in_roster\t%d\n", (nroster > 0 ? nroster : "nd"), nseen, extra > vf
    printf "botactivity_lines\t%d\nbotactivity\t%s\nbothour_lines\t%d\ntelemetry\t%s\nperf_tick_lines\t%d\nbad_timestamps\t%d\n", \
        act_lines, act_state, bh_lines, tele_state, perf_lines, bad_ts > vf
    printf "startup_excluded_s\t%d\nsettle_s\t%d\nreport_min_s\t%d\n", startup_s, settle_s, report_min_s > vf
    printf "roster_fail_closed_lines\t%d\n", failclosed > vf
}
