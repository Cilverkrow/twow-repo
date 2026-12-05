# Funserver test profile

This optional, versioned profile is selected only with
`CONFIG_PROFILE=funserver-test`. It is a configuration input for a future
authorized image or runtime test, not a deployment action.

It applies the separately approved XP, talent, item-quality, and
`Rate.Drop.Money = 3` test rates, and extends the existing random-bot cheat
set from `repair,breath,item`
to `repair,breath,item,taxi`. It neither adds a taxi mechanic nor changes bot
roster, bags, database state, loot tables, deployment scripts, or the default
profile. XP is 1/1/1 (`Rate.XP.Kill`, `Rate.XP.Quest`, `Rate.XP.Explore`) for
the test phase, by owner decision on 2026-09-24 (#321).

The item multipliers affect existing eligible chance rolls only. They do not
create additional independent boss or rare selections, guarantee four useful
items, promise an epic-to-blue ratio, or alter duplicate suppression.
`Rate.Drop.Item.Referenced = 1` applies to referenced loot tables and is not a
quest-item control. Those Core loot semantics remain in issue #288.

No recipe-drop key is rendered. The optional recipe-rate contract is
`BLOCKED_BY_CORE_CONTRACT` until WS-10 lands and documents its exact Core key;
only then may this profile set that key to `0.65`.

Boss and rare bonus loot is enabled only in this profile. Eligible rares and
registered dungeon, raid, and world bosses get their safe selection rounds with
`SelectionMultiplier = 8` (owner decision 2026-09-24, #321; the mechanism is
reworked in #323) and a 0.25 duplicate-weight decay. Protected quest, key, reference,
recipe, condition, uniqueness, and ownership semantics remain in the Core.

Persistent roster profession training (#306) is enabled only in this profile:
free for roster bots, from level 1, trainers within 120 yards, with a
throttled trace (300 s). Core trainer rank and level rules still apply.

Audited open-world rares (#298) respawn faster and spawn outside their pools
only in this profile. Both switches need the `creature_rare_respawn_registry`
migration; with an empty registry they change nothing.

The operating switches that used to be hand-edited into the live runtime
config after rendering are rendered from here since #321: persistent roster,
quest-first progression and its travel trace, `RandomBotGroupNearby = 0`, and
the `BotBrain.*` keys in `mangosd.conf` (mod-bot-brain reads them through
`sConfig`, not from `mod_bot_brain.conf`). No hand edits after rendering.

Release train 2 pins the new bot-death keys at their core defaults (quest
turn-in death-route cap, graveyard bound, bounded master wait) and switches the
equip-decision trace (#308) on for a 24-hour diagnostics window.

Release train 3 switches the bots' auction-house use off
(`AiPlayerbot.AuctionHouse.Enabled = 0`, owner decision 2026-09-25): items are
no longer kept for the auction house, and there are no AH trips or bids. Vendor
buying and selling are unchanged.

Release train 4 pins three quest-routing keys at their core defaults: no
cross-continent quest routes below level 10, quest areas at most five levels
above the bot, and progress-aware quest objectives (0 restores the old time
budget). It also pins the per-destination death rule (a travel target where a
bot died twice is avoided for an hour). Bonus loot is extended to the
reviewed boss reward chests (`Funserver.Loot.Bonus.BossChest = 1`, owner
decision 2026-09-26, #345).

Release train 5 switches on the shared danger map for travel targets,
profession use (gathering within 40 yards, crafting), role- and
profession-aware group rolls, leaving zones clearly above the bot's level and
the follow diagnostics, each with its trace where there is one. The
roster-control keys for player commands are pinned at their code defaults.
Bots also learn their class trainer spells automatically
(`AiPlayerbot.AutoLearnTrainerSpells = 1`, owner decision 2026-09-26, #356).

Release train 6 switches boss and rare loot to fixed loot units with quality
weights, diminishing duplicates and a BoE fill-up pool (`Funserver.Loot.Units.Enabled = 1`,
legendary weight 5 for rares and dungeon bosses; owner decisions 2026-09-26, #323).
It also turns on the aggregated tick statistics (`PerformanceLog.TickStats = 1`,
one line per 60 s in perf.log): the D1 source of the scaling gate (#351), since
the slow-update lines alone give no percentile. Every quest becomes sharable
(`Funserver.Quests.AllSharable = 1`); low-level roster bots grind within reach
and avoid repeated killers; zone escape reads corrected zone levels
(`AiPlayerbot.AreaLevelOverrides`; owner 20.11.2026: Wetlands 26, Dustwallow
Marsh 39, Feralas 46, i.e. the owner's lower bound plus the 5-level margin) and
retries; far follow to a real player is
capped at 400 yards.

Release train 7 (wave 1, 180 bots) adds login waves after an L1 reset (24 bots
per 15 min), class quest tools, death-loop evacuation, vendor gear up to level 30,
ammunition stock by count (hunter tiers 400/800/1200, 200 thrown weapons), ad-hoc
quest groups of up to 5 bots, skipping quest objectives that keep timing out, and
talent auras for the shaman and rogue tank paths. Zone escape retries after 600 s.
The `[AutoLearn]`, `[VendorGear]` and `[BotGroup]` traces are for the first 24 hours.

Roster guilds (train 9, #485, core#281/#309): guilds of 45 bots, 7 tanks / 10 healers / 28
damage, at least one healer class each, tank classes and rare class/race pairs spread. Members
come only from the plan file `/opt/turtle/etc/roster-guilds.tsv`, built and mounted read-only
in the train-9 window (founding needs `AiPlayerbot.RandomBotFormGuild = 1`, see below).

Bot chat and guild charters (#485, owner decision 2026-10-02): bots no longer /say to other
bots (`AiPlayerbot.InviteChat = 0`, `AiPlayerbot.RandomBotSayWithoutMaster = 0`, no
`custom::say` in the non-combat strategies); guild chat while a real member is online follows
with #478. Roster bots buy guild charters only on the roster path (names and plan below);
random guild founding outside the plan stays off.

Release train 9 (#295, owner decisions 2026-10-02) switches on riding in four
stages for players and bots (`Funserver.Riding.Stages.Enabled = 1`: riding
75/150/225/300 from level 10/20/40/60, mount speed by rank and mount family) and
makes slows of player-controlled casters 40 % stronger (cap 90 %) and their roots
40 % longer. NPC spells stay unchanged. The keys need the train-9 core pin with
its migrations and client patch 8.

Roster guild names (train 9, #485 point 3, owner 2026-10-03): the 24 proposed names form the pool
roster bots found their guilds from (`AiPlayerbot.RosterGuild.NamesAlliance`, `NamesHorde`); the
roster path also needs `AiPlayerbot.RandomBotFormGuild = 1`.

Hotfix 9.3 (#518, owner 2026-10-07): bot surnames, display only (`Funserver.BotSurnames.File`). The
name query shows "Name Surname" from the roster table `deploy/roster/names-518/addon-surnames-810.tsv`,
mounted read-only as `/opt/turtle/etc/bot-surnames.tsv` and read once at startup (no DB change);
the full display name maps back on whispers, `/r`, invites and mail.

All two hundred and seventy-two deviations are classified in `semantic-profile.tsv`.

Organic questing S3a (#601) adds the two quest-feasibility lists: 87 quest ids a roster
bot on its own neither accepts nor keeps while open, and 7 ids that apply only while
`AiPlayerbot.CustomRaceStartZones = 0`. They are inert in this profile:
`AiPlayerbot.QuestFeasibility.Enable` keeps its core default 0 until the A/B arm A3 and
an OB-00 go switch it on.

cand4 + guards (#601, owner 2026-11-04 after the cand4G crossover, RESULT ADOPT): the organic
questing candidate cand4 for every bot (S1 failure classes and parking, quest-first order, hub band
ladder with the S5a F1/F2 steps, the quest-loop fixes, precomputed-path dispatch) plus the two
guards `AiPlayerbot.QuestFirstProgression.StaleObjectiveFilter` and `AiPlayerbot.RosterFarMove.LevelGuard`.
The band ladder reads the hub ladder file rev3a (sha256 83723b7b), mounted read-only as
`/opt/turtle/etc/hub-ladder.tsv`; without the file the band step stays off.
