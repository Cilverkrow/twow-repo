# tele-run.awk - run-level ADR-0031 values from the OB-40 DB dumps (pre and post) and BOTHOUR.tsv (twow-repo#640, Stage A).
# POSIX awk (mawk and gawk). Called by tele-hourly.sh.
#
# Files are passed as kind=path pairs through ARGV in the form  -v kinds="roster bothour post_char post_quest ..."
# and the paths in the same order. Kinds: roster, bothour, {pre,post}_{char,quest,skill,inv}. A missing kind is "nd".
# Dumps: a leading "# ..." comment line, then a header row with column names (DB-CHARACTERS-*-guid.tsv etc.).
#
# Output (stdout): RUN.tsv rows "metric<TAB>cohort<TAB>value", cohort all/A/B (A = even guid, B = odd guid).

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

function cohort(g) { return (g % 2 ? "B" : "A") }

# field by column name of the current file; "nd" when the file has no such column (never $0)
function fld(name) { return (((kind, name) in col) ? $(col[kind, name]) : "nd") }

function emit(metric, c, value) { printf "%s\t%s\t%s\n", metric, c, value }

BEGIN {
    FS = "\t"
    nk = split(kinds, KIND, " ")
    split("164 165 171 182 186 197 202 333 393 755", P, " ")
    for (i in P) PRIMARY[P[i]] = 1
    split("129 142 185 356", S2, " ")
    for (i in S2) SECONDARY[S2[i]] = 1
    for (i = 1; i <= nk; i++) have[KIND[i]] = 1
}

FNR == 1 { fi++; kind = KIND[fi]; hdr = 0 }

/^#/ { next }

kind == "roster" {
    split($0, R, /[ \t]+/)
    if (R[1] ~ /^[0-9]+$/ && !(R[1] in roster)) { roster[R[1]] = 1; nroster++ }
    next
}

# header row of a dump / BOTHOUR.tsv: column name -> index
!hdr { hdr = 1; for (i = 1; i <= NF; i++) col[kind, $i] = i; next }

kind == "bothour" {
    g = fld("bot")
    if (!(g in roster)) next
    # v0.2 (OB-40): a partial=1 bot-hour (first hour after login) stays out of the rate, numerator and denominator
    part = (fld("bothour") == 1 && fld("partial") == "1")
    if (fld("online_s") != "nd") { bot_s[g] += fld("online_s"); if (!part) bot_np[g] += fld("online_s") }
    if (fld("flag_n3") == 1) n3[g]++
    if (fld("bothour") == 1) {
        if (!part) { v = fld("turnins_ok"); if (v != "nd") tok_np[g] += v }
        v = fld("bh_online_s"); if (v != "nd") bho[g] += v
        v = fld("turnins_ok"); if (v != "nd") tok[g] += v
        v = fld("turnins_rep"); if (v != "nd") trep[g] += v
        v = fld("slots_changed"); if (v != "nd") tfail[g] += v
        v = fld("xp"); if (v != "nd") txp[g] += v
        v = fld("skill_ups"); if (v != "nd") sup[g] += v
        v = fld("upgrades"); if (v != "nd") upg[g] += v
        v = fld("equip_loops"); if (v != "nd") eloop[g] += v
        v = fld("deaths"); if (v != "nd") dth[g] += v
        bh_any[g] = 1
    }
    next
}

# OB-40 DB-PREPOST2-guid.tsv (ob40-prepost-diff-v2.sh): per guid post minus pre; only guids in both dumps ("pre+post") count
kind == "prepost2" {
    g = fld("guid")
    if (!(g in roster)) next
    if (fld("in") != "pre+post") next
    pp[g] = 1
    ppxp[g] = fld("xp") + 0; ppsu[g] = fld("skill_ups") + 0; ppsc[g] = fld("slots_changed") + 0
    pptf[g] = fld("turnins_first") + 0; ppde[g] = fld("d_deaths") + 0; pptt[g] = fld("d_totaltime") + 0
    next
}

kind ~ /_char$/ {
    g = fld("guid")
    if (!(g in roster)) next
    present[kind, g] = 1
    level[kind, g] = fld("level") + 0
    next
}

kind ~ /_quest$/ {
    g = fld("guid")
    if (!(g in roster)) next
    if (fld("rewarded") + 0 == 1) rewarded[kind, g]++
    next
}

kind ~ /_skill$/ {
    g = fld("guid")
    if (!(g in roster)) next
    s = fld("skill"); v = fld("value") + 0
    if (s in PRIMARY) { plearn[kind, g] = 1; if (v > 1) pgt1[kind, g] = 1; psum[kind, g] += v }
    if (s in SECONDARY) { slearn[kind, g] = 1; if (v > 1) sgt1[kind, g] = 1 }
    next
}

kind ~ /_inv$/ {
    g = fld("guid")
    if (!(g in roster)) next
    if (fld("bag") + 0 != 0) next
    sl = fld("slot") + 0
    if (sl < 0 || sl > 18) next
    equip[kind, g, sl] = fld("item_template")
    neq[kind, g]++
    next
}

END {
    for (c = 0; c < 3; c++) {
        co = (c == 0 ? "all" : (c == 1 ? "A" : "B"))
        n = 0; for (g in roster) if (c == 0 || cohort(g) == co) n++
        emit("roster", co, (nroster > 0 ? n : "nd"))
        if (nroster == 0) continue
        for (side = 0; side < 2; side++) {
            sd = (side == 0 ? "pre" : "post")
            ck = sd "_char"
            if (ck in have) {
                pres = 0; nl = 0; delete LV
                for (g in roster) if (c == 0 || cohort(g) == co) { if ((ck, g) in present) { pres++; LV[++nl] = level[ck, g] } }
                emit("lost_" sd, co, n - pres)
                emit("level_p50_" sd, co, median(LV, nl))
            } else { emit("lost_" sd, co, "nd"); emit("level_p50_" sd, co, "nd") }
            qk = sd "_quest"
            if (qk in have) { r = 0; for (g in roster) if (c == 0 || cohort(g) == co) r += rewarded[qk, g]; emit("rewarded_" sd, co, r) }
            else emit("rewarded_" sd, co, "nd")
            sk = sd "_skill"
            if (sk in have) {
                a = 0; b = 0; s2 = 0
                for (g in roster) if (c == 0 || cohort(g) == co) { a += plearn[sk, g]; b += pgt1[sk, g]; s2 += slearn[sk, g] }
                emit("prof_share_learned_" sd, co, sprintf("%.4f", a / n))
                emit("prof_share_gt1_" sd, co, sprintf("%.4f", b / n))
                emit("secondary_share_learned_" sd, co, sprintf("%.4f", s2 / n))
            } else { emit("prof_share_learned_" sd, co, "nd"); emit("prof_share_gt1_" sd, co, "nd"); emit("secondary_share_learned_" sd, co, "nd") }
            ik = sd "_inv"
            if (ik in have) {
                e = 0; for (g in roster) if (c == 0 || cohort(g) == co) e += neq[ik, g]
                emit("equipped_slots_mean_" sd, co, sprintf("%.2f", e / n))
            } else emit("equipped_slots_mean_" sd, co, "nd")
        }
        # deltas (need both sides); repeatable quests re-rewarded keep one DB row, so the DB delta is a lower bound
        if (("pre_quest" in have) && ("post_quest" in have)) {
            d = 0; for (g in roster) if (c == 0 || cohort(g) == co) d += rewarded["post_quest", g] - rewarded["pre_quest", g]
            emit("rewarded_delta", co, d)
        } else emit("rewarded_delta", co, "nd")
        if (("pre_inv" in have) && ("post_inv" in have)) {
            ch = 0
            for (g in roster) if (c == 0 || cohort(g) == co)
                for (sl = 0; sl <= 18; sl++)
                    if (equip["pre_inv", g, sl] != equip["post_inv", g, sl]) ch++
            emit("equipped_slots_changed", co, ch)
        } else emit("equipped_slots_changed", co, "nd")
        if (("pre_skill" in have) && ("post_skill" in have)) {
            d = 0; for (g in roster) if (c == 0 || cohort(g) == co) d += psum["post_skill", g] - psum["pre_skill", g]
            emit("primary_skill_points_delta", co, d)
        } else emit("primary_skill_points_delta", co, "nd")
        # hourly sums (BOTHOUR.tsv) for the cross-check against the DB
        if ("bothour" in have) {
            bs = 0; bnp = 0; t1 = 0; t1np = 0; tr = 0; t2 = 0; tx = 0; su = 0; up = 0; lo = 0; de = 0; anyb = 0; nn3 = 0
            for (g in roster) if (c == 0 || cohort(g) == co) {
                bs += bot_s[g]; t1 += tok[g]; tr += trep[g]; t2 += tfail[g]; tx += txp[g]; su += sup[g]; up += upg[g]; lo += eloop[g]; de += dth[g]; anyb += bh_any[g]
                bnp += bot_np[g]; t1np += tok_np[g]; nn3 += n3[g]
            }
            emit("bot_h", co, sprintf("%.3f", bs / 3600))
            emit("bot_h_nonpartial", co, sprintf("%.3f", bnp / 3600))
            emit("bothours_flag_n3", co, nn3)
            if (anyb > 0) {
                emit("turnins_ok", co, t1); emit("slots_changed", co, t2); emit("xp", co, tx); emit("skill_ups", co, su)
                # OB-40 28.11.2026: first completions = turnins_ok - turnins_rep, the value comparable to the DB rewarded_delta
                emit("turnins_rep", co, tr); emit("turnins_first", co, t1 - tr)
                emit("upgrades", co, up); emit("equip_loops", co, lo); emit("deaths", co, de)
                # v0.2: without the partial=1 bot-hours (numerator and denominator)
                emit("turnins_per_bot_h", co, (bnp > 0 ? sprintf("%.4f", t1np / (bnp / 3600)) : "nd"))
            } else {
                emit("turnins_ok", co, "nd"); emit("slots_changed", co, "nd"); emit("xp", co, "nd"); emit("skill_ups", co, "nd")
                emit("turnins_rep", co, "nd"); emit("turnins_first", co, "nd")
                emit("upgrades", co, "nd"); emit("equip_loops", co, "nd"); emit("deaths", co, "nd")
                emit("turnins_per_bot_h", co, "nd")
            }
        }
        # v0.2 (OB-40 diff v2): Σ[BotHour] / DB per cohort, both over the roster bots in both dumps. Not an equality: the DB spans
        # the whole run, [BotHour] the window, and the last hour before logout has no line (N1). Core xp counts 0 for a level drop
        # in an hour, DB xp is raw (db_xp_neg_bots > 0 = the xp ratio is not valid).
        if ("prepost2" in have) {
            np = 0; dx = 0; ds = 0; dc = 0; dt = 0; dd = 0; dtt = 0; neg = 0
            hx = 0; hs = 0; hc = 0; ht = 0; hd = 0; ho = 0
            for (g in roster) if ((c == 0 || cohort(g) == co) && (g in pp)) {
                np++; dx += ppxp[g]; ds += ppsu[g]; dc += ppsc[g]; dt += pptf[g]; dd += ppde[g]; dtt += pptt[g]
                if (ppxp[g] < 0) neg++
                hx += txp[g]; hs += sup[g]; hc += tfail[g]; ht += tok[g] - trep[g]; hd += dth[g]; ho += bho[g]
            }
            emit("db_bots", co, np); emit("db_xp_neg_bots", co, neg)
            emit("db_xp", co, dx); emit("db_skill_ups", co, ds); emit("db_slots_changed", co, dc)
            emit("db_turnins_first", co, dt); emit("db_deaths", co, dd); emit("db_totaltime_h", co, sprintf("%.3f", dtt / 3600))
            hb = ("bothour" in have) && (anyb > 0)
            emit("ratio_xp", co, (hb && dx > 0 ? sprintf("%.4f", hx / dx) : "nd"))
            emit("ratio_skill_ups", co, (hb && ds > 0 ? sprintf("%.4f", hs / ds) : "nd"))
            emit("ratio_slots_changed", co, (hb && dc > 0 ? sprintf("%.4f", hc / dc) : "nd"))
            emit("ratio_turnins_first", co, (hb && dt > 0 ? sprintf("%.4f", ht / dt) : "nd"))
            emit("ratio_deaths", co, (hb && dd > 0 ? sprintf("%.4f", hd / dd) : "nd"))
            emit("ratio_online", co, (hb && dtt > 0 ? sprintf("%.4f", ho / dtt) : "nd"))
        }
    }
}
