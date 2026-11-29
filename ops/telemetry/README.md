# ops/telemetry - per-hour ADR-0031 metrics of one test run (twow-repo#640 TELE-01)

`tele-hourly.sh` builds a per-hour metric table for one test run, using only the run's own files. It reads them and writes into `--out`; it needs no Docker, DB or network. Stage A needs no core change. Stage B adds the core line `[BotHour]` behind `AiPlayerbot.Telemetry.Enable` (default 0, log only). Until a run has it, the columns that depend on it read `nd`.

```
ops/telemetry/tele-hourly.sh --serverlog <run>/serverlog.log --perf <run>/perf-*.log --roster <roster.tsv> \
    --phases <run>/PHASES.tsv --conf <run>/aiplayerbot.rendered.conf [--pre <dir>] [--post <dir>] \
    [--xp-table player_xp_for_level-832.tsv] --out <dir>
```

- The server log is read **once**, through `grep` for the lines the tool uses. A kit log is 200-400 MB, so the run needs a DISKLOAD line, and nothing runs inside a measurement window.
- `--roster` takes the guid in column 1. Faction and role, if present in columns 2-3, go into the BOTHOUR strata. Example: OB-40 `DAUER180-STRATUM-guid-faction-role.tsv`.
- `--pre` / `--post` take the OB-40 dumps `DB-{CHARACTERS,QUESTSTATUS,SKILLS,INVENTORY}-{pre,post}-guid.tsv` (`ob40-predump.sh`, post-dump).
  - `--post` also reads `DB-PREPOST2-guid.tsv` there (`ob40-prepost-diff-v2.sh`), if it exists, for the `[BotHour]` / DB ratios.
- `--xp-table` (optional) takes the XP per level (`lvl`, `xp_for_next_level`) for the xp part of the N3 flag.

## Sources per ADR-0031 metric

| Metric | Per hour | Per run |
|---|---|---|
| Lost bots (G1) | `silent` = roster bots without a `[BotActivity]` line in a complete hour; `frozen` = a line with < 600 credited seconds | `lost_post` = roster bots missing from DB characters; `roster_fail_closed_lines` (SNAPSHOT_HASH_MISMATCH / INVALID_FAIL_CLOSED) |
| Tick budget (D1) | perf `Tick stats`: `tick_max` (up + 300 s excluded), `tick_p99_max` (an **upper bound** of the hourly p99, not the p99), minutes with p99 > 1000, over100/over200 | - |
| Level progress (D2) | `level_p50` of the reporting bots, `level_ups` (level steps between a bot's reported hours), per active bot-hour; `bots_noxp24` (Stage B xp) | `level_p50_pre/post` (DB) |
| Quest turn-ins | `turnins_ok` per active bot-hour (Stage B) | `rewarded_delta` (DB; a lower bound: a repeatable keeps one row) vs the hourly sum |
| Profession skill | `prof_share_learned` / `prof_share_gt1` of the `[BotHour]` bots, `skill_ups` (Stage B) | shares over the roster pre/post, `primary_skill_points_delta` (DB) |
| Equipment | `slots_changed`, `upgrades`, `equip_loops`, `gs_mean`, `ilvl_avg_mean`, `empty_slots_mean` (Stage B) | `equipped_slots_changed`, `equipped_slots_mean` (DB) |
| Loops (D3) | `deaths` per active bot-hour only (Stage B); the D3 rule needs deaths with a killer (#640 T6) | - |

Primary professions: 164 165 171 182 186 197 202 333 393 755 (Jewelcrafting is learnable on this realm, OB-40 28.11.2026). Secondary: 129 142 185 356.

## Outputs

- `HOURLY.tsv`: one row per clock hour and cohort (`all`, `A` = even guid, `B` = odd guid).
  - `state` = `ok`, `partial` (the hour crosses `from=` / `stop_plan=`), `settle` (the log ends before hour end + 300 s; the `[BotActivity]` line of hour h is written in h+1), or `restart` (a second server start in that hour).
  - Tick columns are filled on the `all` row only.
- `BOTHOUR.tsv`: one row per bot and hour (cohort, faction, role, level, level_up, online/parked seconds, the `[BotHour]` fields). It is the input for a cluster bootstrap.
  - v0.2 columns at the end: `bh_online_s` and `partial` from the `[BotHour]` line; `last_h` = 1 on the bot's last reported hour (N1: the hour after it has no line); `flag_n3` (see below).
- `RUN.tsv`: `metric / cohort / value` run totals and DB deltas.
  - `turnins_first` = `turnins_ok - turnins_rep` (comparable to `rewarded_delta`); `bot_h_nonpartial`; `bothours_flag_n3`.
  - With `DB-PREPOST2`: `db_*` sums and `ratio_*` = Σ`[BotHour]` / DB for xp, skill_ups, slots_changed, turnins_first, deaths and online (`bh_online_s` / `d_totaltime`), over the roster bots in both dumps. A ratio is not an equality: the DB spans the whole run, the hourly lines only the window, and the last hour before logout has no line. `db_xp_neg_bots` > 0 means a bot lost levels; core xp counts 0 for that hour, so `ratio_xp` is then not valid.

### v0.2 rules (OB-40 28.11.2026)

- Rates per bot-hour (`turnins_per_bot_h`, `deaths_per_bot_h`, `skill_ups_per_bot_h`, `upgrades_per_bot_h`, and RUN `turnins_per_bot_h`) leave out `partial=1` bot-hours (the first hour after login), in the numerator and the denominator. The raw sums keep them. HOURLY `bothour_partial` counts them.
- `flag_n3` = 1 when a bot gains ≥ 2 levels in one hour, or (with `--xp-table`) its `[BotHour]` xp exceeds the XP of one whole level at the hour's start. This is the N3 check for factory / LevelFloor jumps. Only the DB cross-check decides. HOURLY `bots_flag_n3` counts flagged bots.
  - Both rules apply only from start level `N3_MIN_LEVEL` on (environment variable, default 10; recorded in PARAMS as `n3_min_level`). Lower bot-hours read 0 (OB-40 (a') 28.11.2026).
  - Why the cut: below level 10, +2 levels an hour is normal levelling. The xp rule fires on every such hour too, because XP per level rises with the level. In the shadow2 smoke (25.11.), the level rule without the cut flagged 106 of 1080 bot-hours, all at start level 2-8; with the cut it flags 0.
- `upgrades` is a log-only metric: the DB cannot check it.

### Using the outputs (OB-40 review of Stage B, core#1235/#1236, 29.11.2026)

- **`xp=` is the change of the cumulative (level, XP) total.** Level jumps that XP did not cause also count as XP: LevelFloor or LevelGuard raising a bot, a GM `.level`, a roster restore inside the hour.
  - An XP endpoint (median or sum) of a PREREG therefore leaves out the `flag_n3` bot-hours and names how many it left out.
  - The tool keeps the raw sums.
- **Guids:** `BOTHOUR.tsv` and the `bot` column are per guid, as input for a cluster bootstrap in the run dir. They are never sent to peers or quoted in reports. Reports give counts and aggregates only (`HOURLY.tsv`, `RUN.tsv`).
- **`turnins_rep=`:** the core `[BotHour]` line carries it after `turnins_ok=`, and the tool reads it (`turnins_first` = ok − rep). The core's conf.dist format comment misses it; a core follow-up adds it.
- `VALID.tsv`: window, server starts / segments, line counts, and the state of each source (`on`, `off`, `absent`, `no_lines`), plus fail-closed lines.
- `PARAMS.tsv`: tool version, window, keys, and inputs with size and sha256 (inputs ≥ 50 MB are not hashed).

## NODATA rules

- A column whose source is missing reads `nd`, never 0.
  - Example: `Telemetry.Enable=0` puts `nd` in every `[BotHour]` column.
  - With the key on, an hour without a single `[BotHour]` line shows `bothour_bots=0` and `nd` values.
- `silent` is `nd` in incomplete hours, in restart hours and without a roster.
- Hours are taken from the lines' `hour=` (UTC epoch / 3600), never from the log timestamp. Kit server logs are UTC: the first line equals PHASES `up=`.
- Exit 2 when the window holds no hour.

## Tests

`test/contract/tele-hourly.contract.sh` runs on fixtures with the runner's awk (mawk) and gawk. On a host without mawk, a `mawk` wrapper on PATH that runs `gawk --posix` catches gawk-only syntax.
