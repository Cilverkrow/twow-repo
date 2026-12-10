# TWoW – Projektstatus zum Abschluss (Stand v0.1)

Stand: 09.12.2026 (Freeze seit diesem Tag; Projektende 24.12.2026). Diese Datei ist die Langfassung zum
[README](../README.md). Sie fasst den GitHub-Tracker beider Repos, die Repo-Doku (ADRs, FOOTGUNS,
OPEN-THREADS) und die Abschlussberichte aller Arbeits-Chats zusammen.

Schreibweise und Kennzeichnungen:

- `twow-repo#N` ist ein Issue oder PR im Plattform-Repo, `twow-core#N` eins im Core-Repo. Bei Paaren wie
  „twow-core#1255/#1256“ gehören beide Nummern zu twow-core.
- „(unsicher)“ heißt: nicht durch eine Quelle belegt, nur abgeleitet.
- Issue-Titel sind sinngemäß auf Deutsch wiedergegeben, nicht wörtlich.

---

## 0. Lesehilfe: Begriffe

| Begriff | Bedeutung |
|---|---|
| Schalter / Default 0 | Fast jeder Fix hat einen Konfigurationsschlüssel. Standard ist 0 (aus). „Gemergt“ heißt deshalb nicht „wirksam“. |
| Flip | Ein eigener PR stellt den Standard eines Schalters nach der Abnahme auf 1. |
| PR-Paar / Zwilling | Dieselbe Änderung auf dem Release-Branch (`release/9.x` oder `release/0.1.x`) und auf `main`. Gemergt wird nur paarweise. |
| Zug | Release-Zug. Hauptzüge (8, 9, 10) bringen DB- und Client-Änderungen. Hotfix-Züge (x.1, x.2 …) kommen ohne DB-Änderung über `release/<zug>.x`. |
| v0.1 | Hauptzug 10, „Planer-Release“. Manifest twow-repo#586. |
| Pin | Der Commit, auf den das Submodul `core/` in twow-repo zeigt. Daraus wird das Image gebaut. |
| PREREG | Vorab eingefrorene Messregel eines Tests: Hypothese, Messgröße, Schätzer, Schwellen, Abbruchregeln, Gate für das effektive N. Mit Hash versioniert. |
| Crossover | Ein Lauf mit Arm A und B nacheinander in derselben Einheit (AB/BA). Nur dieses Design hat belastbar entschieden. |
| RESULT | Auswertung eines Laufs gegen die PREREG: ADOPT, NO_GO, FUTILE, INVALID, HARM usw. |
| KEYPROOF | Log-Zeile beim Serverstart, die belegt, dass ein Schlüssel wirklich mit dem erwarteten Wert wirkt. |
| ConfigEcho / Echo-Diff | Ausgabe aller wirksamen Schlüssel beim Start und Vergleich mit der Referenz. |
| Readout-Vertrag | Vorab festgelegt: Messgröße, Schlüssel samt KEYPROOF, Sammler, zuständiger Chat und Termin der ersten Zahl. |
| NODATA | Alarm eines Wächters, wenn erwartete Messzeilen ausbleiben. |
| Buchung Q/C/L | Eintrag in die zentrale Buchungsliste vor jedem Lauf. Q = Ruhe nötig, C = Mitlast erlaubt, L = Live-Ereignis (Regel Ä18). |
| Test-PC 2 | Zweiter Rechner für lange Verhaltensläufe (mehrere Test-Tracks). |
| Test-Realm | Test-Realms auf dem Hauptrechner, darunter einer für Gruppentests des Inhabers. |
| Chats | KI-gestützte Arbeitssitzungen mit fester Zuständigkeit (siehe Abschnitt 7). |

---

## 1. Eckdaten

| Punkt | Wert |
|---|---|
| Ziel | Turtle WoW 1.18.1 (Build 7272), privat, nichtkommerziell, persistente Bots, die organisch spielen |
| Laufzeit | August bis Dezember 2026; Freeze seit 09.12.2026, Projektende 24.12.2026 |
| Repos | twow-repo (Plattform), twow-core (Core), twow-client-addons (BotMenu-Quellen), InstanceJournal (Client-Addon), MissingCrafts (nicht ausgewertet) |
| Live-Roster | zuletzt 540 Bots (10.12.2026: 540 online); vorher 180, je Fraktion 10 Tanks, 20 Heiler, 60 Schaden |
| Verlorene Bots | 0 über die ganze Laufzeit; jeder Roster-Reset reproduzierbar, jede Nummer nur einmal vergeben |
| twow-repo | 399 Issues: 152 erledigt, 24 „not planned“, 223 offen. 374 gemergte PRs, 16 offene. |
| twow-core | 1 293 gemergte PRs (770 auf `main`, 465 auf `release/9.x`, 46 auf `release/8.x`, 5 auf `release/7.x`, 4 auf `release/0.1.x`, 3 auf frühen Feature-Branches). 24 offene PRs, 11 offene Issues. |
| Schalter | rund 208 Core-PRs mit Default 0, rund 32 Flips auf 1 nach Abnahme (Zählung über PR-Titel, näherungsweise) |

Hinweis zur Zählung „erledigt“: Etliche am 31.08.2026 geschlossene Issues sind Import-Duplikate mit
einem offenen Zwilling, z. B. twow-repo#49 (geschlossen) und twow-repo#11 (offen). Ebenso #53/#15,
#59/#21, #60/#22, #63/#25, #64/#26, #66/#28 und #68/#30. Sie gelten hier nicht als erledigt.

---

## 2. Release v0.1 im Detail

### 2.1 Anker

| Element | Stand |
|---|---|
| twow-core | Tag `v0.1.0` (annotiert, 07.12.2026 21:43Z) auf `fa4b1094`. Der Tag-Text nennt „Smoke PASS“. |
| twow-repo | Commit `e37139e6` (Freeze-Pin, twow-repo#817), Submodul `core/` → `fa4b1094`. Tag `v0.1.0` (annotiert, 10.12.2026) auf genau diesem Commit. |
| Image | `mangosd` aus der CI, Promote-Lauf attestiert. Öffentlich in der GitHub Container Registry des Projekts, per Digest `sha256:3068191891263d8fa671a77e7d6238932b5f73352083a4bef00d3d7b6ffd2994`. `realmd` stammt aus demselben Image. |
| GitHub-Releases | keine, in keinem Repo |
| Freeze | Mo 07.12.2026, 12Z |
| v0.1-Smoke | auf einem Test-Realm am 07.12.2026, 15:37–21:37Z |
| Deploy | **10.12.2026 live, Smoke PASS.** Start 16:50 UTC, nach einem Honor-Neustart stabil: 540 Bots online, 1 197 Ticks/min im Mittel (Grenze ≥ 900), 127/127 Kartenkacheln, KEYPROOF PASS. Erster Versuch am 09.12. scheiterte an einem Portkonflikt (anderer lokaler Server auf 3724). |
| Weltdaten-Paket E1 | 15 Dateien, Ledger 827 → 842. Probelauf auf einer Live-Kopie: PASS, Rollback geprüft. Auf dem Gruppen-Test-Realm: PASS. **Auf Live eingespielt am 10.12.2026: PASS**, mit DB-Dump davor und danach (privat archiviert). |
| Live-Abnahme | Kriterien aus #586 F: 0 verlorene Bots, max. Tick < 2000 ms, Abgaben je Bot-Stunde nicht niedriger, 0 Transport-Desyncs, 0 Startgebiet-Hänger über 24 h. **Nicht mehr ausgewertet** (Projektende); belegt ist nur der Smoke. |
| Live-Daten | Live-Charaktere und Backups sind privat archiviert, nicht öffentlich. |

### 2.2 Hotfix-Linie `release/0.1.x` (0.1.1-Kandidat, nicht ausgerollt)

4 Commits über dem Tag, alle als Paar mit `main`:

| PR (twow-core) | Inhalt | Standard |
|---|---|---|
| #1358 (main: #1356) | Supervisor YieldPlayerMaster: Bot gibt einen echten Spieler-Master frei | 0 |
| #1360 (main: #1359) | Path.SharedUnreach: gemeinsames Gedächtnis für unerreichbare Ziele (twow-repo#703) | 0 |
| #1362 (main: #1361) | Rescue.StayInInstance („Fix A“): Unstuck lässt lebende Bots in der Instanz (twow-repo#752) | 0 |
| #1364 (main: #1363) | Dungeon-Clear-Startfix: AutoRun und Gate.ActiveRunOnly werden beim Start angewendet (twow-repo#751) | Fix ohne eigenen Schalter |

**Live-Bedingung:** `DungeonClear.Gate.ActiveRunOnly` war seit twow-core#652 nie wirksam. Mit dem
Startfix greift der Schlüssel erstmals. Ein Live-Zug ab 0.1.1 muss deshalb `Gate.ActiveRunOnly = 0` und
`AutoRun = 0` ausdrücklich setzen, jeweils mit KEYPROOF. Wert 1 erst nach Abnahme und OK des Inhabers.

Für den 0.1.1-Kandidaten gibt es kein Registry-Image. Er muss über die CI aus `release/0.1.x` neu gebaut
werden.

### 2.3 Auf twow-core `main` nach dem Tag (nicht in v0.1)

- die vier `main`-Zwillinge aus 2.2;
- twow-core#1355: Battleground-Füllung, Gates V4 D1/D2 (hinter `BG.Enable 0`, twow-repo#517);
- twow-core#1365, #1366, #1367: Gildenmodell V2 (RosterGuild.MaxGuilds, QuestGroups.Manager.GuildForm,
  DungeonRun.GuildFill; alle 0, twow-repo#548).

twow-repo `main` war beim Freeze identisch mit `e37139e6`. Dort liegt keine v0.2-Vorarbeit.

### 2.4 Umfang laut Manifest twow-repo#586

| Block | Anzahl | Bedeutung |
|---|---|---|
| A | 12 (+12 vermutlich, unbelegt) | war schon vor v0.1 live (Zug 9, Live-Pin „3s“) |
| B | 31 Zeilen | Inhalt von v0.1 |
| C | 12 (+C13) | optional |
| D | 22 | ausdrücklich nicht in v0.1 (meist v0.2) |
| E | 13 | Entscheidungen des Inhabers: E1–E9 beantwortet; E11 (Gruppentest des Inhabers) ausstehend; E10 (Flips Park/StrangerReply), E12 (Einzelentscheidung, siehe #586), E13 (Deploy-OK) offen |

Nicht in v0.1: kein Client-Patch, keine Roster-Änderung, keine neuen Rasse/Klasse-Paare.

### 2.5 B-Zeilen (Inhalt von v0.1)

| Zeile | Inhalt | Stand |
|---|---|---|
| B1 | Feiertags-Events und ihre Quests aus, Jahrmarkt bleibt | twow-core#1106 gemergt; wirkt mit E1 |
| B2–B5 | Argur Rustbrand (BRD), eigene Questgeber, Sackgassen-Quests, Gowlfang-Linie (Wetlands), Quest 42054 nur für Priester | twow-core#459, #885, #1117 (twow-repo#579); wirkt mit E1 |
| B6 | Lehrer-Quests (RewSpellCast) | Weltpaket (twow-repo#578) |
| B7 | 33 Turtle-Begleiter-Zauberlisten | Weltpaket (twow-repo#583) |
| B8 | Geister-Eingänge Gilneas und Karazhan-Turm | twow-core#1184; GM-Prüfung im Spiel offen (twow-repo#638) |
| B9 | Kill-Credit für die Balor-Quests | twow-core#1302 (twow-repo#441); GM-Prüfung offen |
| B10 | Wochenrhythmus des Jahrmarkts | **nicht gemergt** (twow-core#1124, HOLD), nicht in v0.1 |
| B11 | Kheyna erneut beschwören | **gestrichen**; twow-core#1186 offen |
| B12 | BotLogout.NonInstantFix | twow-core#1224, Schalter 0 |
| B13 | Schiffsrouten Sturmwind–Auberdine und Windrunner | twow-core#1118, bereits live |
| B14 | Geisterheiler am Friedhof (F-b) | gemergt (welche PR: unsicher) |
| B15 | entfällt | „v3.2“ ist seit 21.11. live |
| B16 | MODELFIX für Transporte | twow-core#1255/#1256, Standard 1 (A/B ADOPT) |
| B17 | HearthFromBotNode und RouteFailDetail | twow-core#1286, Schalter 0 |
| B18 | Wertetabelle v2 mit den Zeilen des Inhabers | twow-core#1288, #1327 (twow-repo#308) |
| B19 | FollowTaxi: Bots fliegen mit | twow-core#1319 (twow-repo#779), Standard 1 nach OK des Inhabers |
| B20 | StrangerReply: Bots antworten auch Fremden | twow-core#1309, Schalter 0 |
| B21 | Planer-Fix-Trio und FixCohort | twow-core#1295 (twow-repo#776), Standard 1 |
| B22 | ROT-01-Kampffixes | mehrere PRs, meist Schalter 0 (twow-repo#602) |
| B23 | Hebel gegen den Fortschritts-Stillstand | twow-repo#601, Schalter 0 |
| B24 | Schalter für Tod und Wiederbelebung (U1) | z. B. twow-core#1282, Schalter 0 |
| B25 | Berufe F1 GrantFollowRanks | twow-core#1296 (twow-repo#333), Schalter 0 |
| B26 | Diagnosen DeathContext, CellsSlow, BotCostTrace | twow-core#1260, #1268, #1270, Schalter 0 |
| B27–B29 | Park.PlayerCommand, Gruppenquesten LeadReach/KeepTogether, MoveFailSuppress | twow-core#1315, #1317, #1254, #1312, alle Schalter 0 |
| B30 | Zonen-Level des Inhabers (Wetlands, Dustwallow, Feralas) | PR twow-repo#734 **offen** |
| B31 | Rested-Rate 2 → 1,5 | twow-repo#733, gemergt am 05.12.2026 |

---

## 3. Was fertig ist

### 3.1 Live seit Zug 9 (Manifest-Block A)

- A1: Flugverbindungen (TaxiPath-Fix), ein fehlerhaftes Schiff aus dem Bot-Reisegraphen genommen.
- A2: Goblin-Flugmaschine (Warten, TaxiCancelForm).
- A3: Pfad-Wächter TransportSameMap, Island, HomeHubs, LevelGuard u. a.
- A4: 13 Bugfix-Schlüssel auf 1, u. a. StaleObjectiveFilter, LevelGuard, Loot.MoveGiveUp,
  QuestGiver.MaxLevelZeroFix, QuestRescue.StartValleyFix und QuestFeasibility.CraftOnlySkip.
- A5: Planer-Kern (twow-repo#726) und Planner.ModeGuard 15 über das Live-Profil.
- A6: viele Schalter mit Default 0, darunter GrantOnInit (live 0).
- A7: Fixes ohne Schlüssel (twow-repo#563, #697, Follower, Questlog).
- A8: Regionen-Split `Continents.Instanciate = 1`.
- A9: serverseitige Bot-Nachnamen und BotMenu 1.9.
- A10: bedarfsgerechte Loot-Tabelle v5 für Raids und Dungeons.
- A11: Feiertags-NPCs aus, Lehrer-Zauber bereinigt.
- A12: Zwerg-Schamane und Untoter Paladin als Bots, 8+8 im Roster.

### 3.2 Mit Standard 1 in v0.1, wirksam erst nach dem Deploy

| Schlüssel / Paket | PRs (twow-core) | Beleg |
|---|---|---|
| Transport.ModelRelocateOnMapChange (MODELFIX) | #1255/#1256 | A/B ADOPT: 0/101 gegen 10/105 Abstürze, p = 0,00095 (twow-repo#790) |
| FollowTaxi.Enable | #1319 | OK des Inhabers (twow-repo#779) |
| Planner.FixCohort und Planer-Fix-Trio | #1295 | twow-repo#776 |
| Rotation.UnreachableGiveUp/Lock (UGL-C) | #1341/#1342 | OK des Inhabers 06.12.; 24-h-Live-Abnahme steht aus |
| Weltdaten B1–B9 | E1-Paket | wirkt erst mit dem Einspielen auf Live |

Sonderfall: `ProfessionTraining.GrantOnInit` steht im Code auf 1 (twow-core#1251/#1252), **live bleibt
es ausdrücklich 0**, mit KEYPROOF, bis die Messung GOI-B abgeschlossen ist.

### 3.3 Weitere Schalter mit Standard ungleich 0 (nach Abnahme oder Ausnahme)

Ob ein einzelner Flip schon mit Zug 9 live war oder erst mit v0.1 wirkt, zeigt nur die gerenderte
Live-Konfiguration.

- Wegfindung: Path.IslandGuard (#977), Path.TransportSameMapGuard (#1015), LevelGuard (#1085),
  Travel.RpgAreaLevelFromSpawn (#1109/#1110), LevelFloor, Questgeber-Fix.
- Questen: QuestRescue.StartValleyFix (#1198), QuestRescue.NoTargetFreeSlot (#1077),
  QuestGiver.MaxLevelZeroFix (#1175), StaleObjectiveFilter (#1120/#1121, ADOPT: Primärmaß 0,854
  [0,768; 0,950], Tode an markierten Zielen 0,39×), Loot.MoveGiveUp (#1087),
  StartZoneMinLevel 0 → 5 mit `.Complete = 1` und `QuestRescue.HomeHubs = 1` (#988/#989, ADOPT),
  QuestFeasibility.CraftOnlySkip (#1195/#1196).
- Kampf: Rotation.KnownSpellNodes (#951), Rotation.RestGate.StaleGiveBack (#1179), DS6-Bündel B mit
  10 Schaltern (#1133).
- Tod: Revive.SpiritHealerFull (#742/#743, Ausnahme des Inhabers).
- Berufe und Verbrauchsgüter: Buy.VendorTemplateItems (#822), PotionFind.BySpell (#1072/#1073),
  Consumables.KindFromSpell (#1070/#1071).
- Threads und Gruppen: ThreadSafeTeleportAck (#831/#832, Flip #883/#884; behebt die
  Dungeon-Wipe-Abstürze), Gruppen-Op-Queue BOT-12 (#845/#846, Flip #956/#957: Drain p99 ≤ 467 µs,
  Tick +0,40 ms, 0 von 465 Ops gescheitert).
- Planer: Planner.ModeGuard = 15 (#1247/#1248), Arbiter = 2 (#1050/#1051).
- Profil: Shim.IdSets = 1 (#626/#627).

### 3.4 Gemergt, aber Schalter 0 (ohne Wirkung bis zum Flip)

Inventar mit Abnahmestand: twow-repo#759 (138 Kandidaten).

| Bereich | Schalter / PR (twow-core) |
|---|---|
| Planer und Supervisor | YieldPlayerMaster (#1356/#1358), KeepPlayerMaster (#1335/#1336), MaxHoldQuality (#1279/#1280) |
| Wegfindung | Path.SharedUnreach (#1359/#1360), HearthFromBotNode und RouteFailDetail (#1286), MoveFailSuppress (#1312), Path.PosStuck |
| Questen | QuestTurnIn.BagSpaceGuard (#1220), B23-Hebel gegen den L10-Stillstand, BOT-16 RepeatableAutoComplete (Abnahme FAIL) |
| Kampf | Magier und Hexenmeister: Rotation.ArcanePowerManaGuard (#1298), Rotation.MageWarlockTriggerFix (#1308), Rotation.SpecMage/SpecWarlock (#1314); Grind.CrowdPenalty |
| Tod und Rettung | Death.AcceptResurrectFirst (#1282), Food.EatAtCritical (#1284), Rescue.StayInInstance (#1361/#1362), RescueHub.LevelFloor-Variante (twow-repo#767, geparkt) |
| Gruppen und Dungeons | BotGroups.Manager, LeadReach/KeepTogether (#1317, #1254), DungeonRun.Enable, RezCapableOnly, Gildenmodell V2 (#1365–#1367) |
| Battlegrounds | Füllung Stufen a–c (#509, #511, #518) und Gates V4 D1/D2 (#1355) hinter `BG.Enable 0` (für #509–#518 unsicher, der Titel nennt keinen Schalter) |
| Berufe | F1 GrantFollowRanks (#1296) |
| Ausrüstung | Equip.AfterRollWon (#675) |
| Befehle | StrangerReply (#1309), Park.PlayerCommand (#1315) |
| Betrieb und Diagnose | World.ForcedLogoutOnWorldThread (#1222), MapUpdate.UpdateCellsMaxDiff (#1274), Telemetry.Enable (#1236, Stufe B [BotHour] #1235/#1236), DeathContext, CellsSlow, BotCostTrace (#1260, #1268, #1270), BotLogout.NonInstantFix (#1224) |

### 3.5 Erledigte Issues nach Bereich (vollständig, ohne die Import-Duplikate vom 31.08.2026)

**Bot-Befehle und Addon (OB-15):** nummerierte Gossip-Wahl führt die angezeigte Option aus
(twow-repo#275); sichere Bot-Befehle für normale Spieler (#292); Singleton-Gruppe lässt sich verlassen
(#301); Quest-Teilen mit Bots über den normalen Knopf (#340); serverseitige Rechteprüfung für
Bot-Admin-Befehle (#354); Gruppen werden vollständig gespeichert, nicht nur der Leader (#798). Das
Befehlsinventar ist als Doku gemergt (twow-repo#812).

**Bot-Verhalten (OB-10 und Fach-Chats):**
- Stabilität: Logout bei getrenntem Master (#99), Iterator in removeStrategy (#100), Gruppenauswertung
  über Map-Grenzen (#101), Use-after-free im Pfad-Logger (#102), alter Eluna-Block (#103), drei
  Detached-Threads mit Use-after-free (#202), Navmesh-Assert bei `mmap.enabled=0` (#218),
  Gruppen-Scan über Kontinent-Regionen (#697), Tick-Reihenfolge der Bot-Manager (#708).
- Core-Fehler: Sichtbarkeitsliste fremder Map-Threads (#105), nie ausgelöste Skript-Hooks (#106),
  Fall- und Sprungbewegung (#107), portabler Tokenizer (#137), fehlende Feldtypen (#110).
- Reisen und Questen: Bots verlassen das Startgebiet (#287, #421), Todesschleife an einem steilen Pfad
  bei Eisenschmiede (#335), Ertrinken an Sammelzielen im Wasser (#414), Wegsuche ohne Einheit
  (#592), Quest-Vorbedingungen korrekt ausgewertet (#616).
- Klassen: fünf fehlende Premade-Talentpfade (#219), Talentpfade für Rate.Talent = 2 (#226),
  Talent-Wirkung sichtbar (#484), Strategie-Diät (tote Knoten, nie feuernde Trigger, #568).
- Tod: keine gestrandeten Geister, keine unplausibel fernen Friedhöfe (#276).
- Berufe: Training ab Level 1 (#306).
- Betrieb: `.perfmon` liefert Daten (#384), Speicherwachstum geklärt (#452), Client-Patch-Prozess (#409).
- Architektur: Split in zwei Repos (#81), Module mit eigenen Schemas (#82), Bot-Baum als eigenes Modul
  (#89), einheitliche Makros für die Bot-Module (#90), BotBrain steuert nachweislich einen Bot (#155).

**Welt und Regeln (OB-20):** Scarlet Citadel spielbar (#427), Grim-Batol-Portal mit eigener Raid-Map
(#440), Audit Frostmane Hollow (#459), Alterac-Event-Items bereinigt (#511), Tauren-Racial nachgegeben
(#527), optionale Funserver-Loot-Regel (#288), mod-donation als einzige Timer-Implementierung (#278),
Konfigurationspfade nach dem Split korrigiert (#167). Der Freeze-Pin-PR twow-repo#817 enthält zusätzlich
einen Katalog-Fix: 2 Quests sind machbar statt gesperrt (live erst zusammen mit oder nach E1).

**Plattform und CI (OB-30):** Linux-Compose-Laufzeit mit Clientdaten nachgewiesen (#177), Tick-Statistik
für das Skalierungs-Gate (#351), schnelle Hotfix-Builds und Promote (#486; #507 und #515 über OB-60), Zug 9
(#537), alte Nightly-Fehler (#316, #565), Test-Flakes unter CPU-Last (#241), CTest für beide Suiten
(#79), Compiler-Warnungen (#83), `revision.h` nicht mehr im Quellbaum (#84), Debug-Symbol-Regel (#93),
CI klont das Core-Submodul (#97), Fehlermeldung bei kaputter Modul-Konfig (#109), Provenienz-Test in der
CI (#221, #230), Laufzeit-Overrides kanonisiert (#321), BotBrain-Schalter beim Kaltstart (#250).

**Daten (OB-40):** Inhalts-Hashes statt „manual“ (#34), db-init-Fehler (#123, #205, #207, #210),
Bot-Zustand in `cv_bots` mit atomaren Schreibvorgängen (#119), Roster-Reset auf L1 (#334), Client und
Server auf einem Stand mit Patch v3 (#455).

**Leitstand (OB-00):** Recherche zu OctoWoW als Referenz (#437), Windows-Referenzserver bleibt, Linux
ist Ziel (#294), Herkunft der Vendor-Dateien korrigiert (#115).

**Weitere erledigte Issues (twow-repo), nach Bereich:**
- Bot-Verhalten: Freigabe der Roster-Hashes (#3), Roster-Adapter-Tests auf Abruf (#7), zwei Quellfehler
  vor festen Klasse/Rasse-Zahlen (#24), bot-bewusste Berufsgrenze (#32), langsame Planung hinter einem
  Snapshot/Intent-Vertrag (#42), Entscheidung zur LFT-Bot-Füllung (#87), veralteter Debug-Patch (#91),
  25 nicht eigenständige Header (#92), WardenActions im Plattform-Repo (#94; Core-Gegenstück
  twow-core#27 offen), Eluna-Entscheidung (#111), zwei Roster-Gate-Fallen (#201), Vorbedingungen für das
  Löschen der Modulkopien (#203), LLMEnabled-Standard im Code (#223), Stub in AuctionEntry::itemCount
  (#224), Analyse Quest-Teilen mit Begleitern (#274), mod-leech als einzige Implementierung (#279),
  LLM-Antworten auf Flüstern und Gruppenchat (#283).
- BotBrain/LLM: Überwachung des Token-Budget-Latch (#16), Begründung für den HTTP-Client im
  World-Server (#118).
- Welt und Regeln: TLS-Lücke der lokalen MariaDB dokumentiert (#5), lesende DB-Erfassung für die
  Bot-Matrix (#23), Entscheidung über Inhalte eines verwandten Projekts (#112), Entscheidung zu
  LoadSpellsFromSql (#113).
- Plattform und Betrieb: Windows-Shutdown-Helfer (#4), Docker-Aufräum-Trockenlauf (#479), Beförderung des
  reproduzierbaren Build-Kandidaten (#18), Smoke-Harness rotationsfest (#36), Detour- und
  MySQL-Header-Schnittstellen (#136, #138), CI-Pipeline nach Lauf 106 (#168), alte Action-Logs auf
  Test-PC 2 gelöscht (#773).
- Daten und Evidenz: Aufbewahrung der Runbook-Evidenz entschieden (#19).
- Leitstand: Chat-Umbenennungen (#37), twow-core ohne eigenes AGENTS.md geklärt (#353), vier
  ungeklärte Fork-Änderungen entschieden (#88).
- Recherche und Routine: Inventur der Core- und Bot-Fähigkeiten (#543), Inventur alter Worktrees (#564).
- Ohne Bereichslabel: vier Fixes der Parallel-Linie übernommen (#144), Absturz-Gerüst in Player.cpp und
  WorldSession.cpp entfernt (#145).
- Ergänzt (frühe Entscheidungen und Altpunkte): Berufe-Paarung Sammeln/Herstellen entschieden (#27),
  ungeklärte Konfig-Änderung während einer Migration erklärt (#31), Trainer-Zauber vor dem Bezahlen
  prüfen (#35; Core-Gegenstück twow-core#31 offen), Evidenz-Import automatisiert (#77), lose
  Runbook-Skripte dedupliziert und gepinnt (#78), plattformabhängige Prüfung im Roster behoben (#80).
  #77, #78 und #80 wurden am 31.08.2026 geschlossen; ihre Zwillinge (#40, #41, #86) sind „not planned“.

### 3.6 Studien ohne Übernahme (nicht wiederholen)

- QuestBook QB-K und QBK2: kein Effekt; QBK2 brachte +6 % Abgaben, aber +28 % Tode.
- Escort/Timed: kein Effekt, unterpowert (N 40 statt 90).
- Rpg.TurnInFirst: kein Effekt. StaleKeepZone: nicht übernommen (Idle ×1,12).
- BOT-16 RepeatableAutoComplete: FAIL, geparkt. Turn-in-Hold (twow-repo#778): nur Schaden, geparkt.
- S1-Paket R01 P1: Veto (Idle ×1,31, Tode ×1,53). Kandidat v466: Veto (Idle bei L1 ×1,59).
- Gruppenquesten mit Manager (L20–30): NO_GO. share_base 0,163 bei Schwelle 0,30; Abgaben je Bot-Stunde
  0,419 mit Manager gegen 0,490 ohne.
- Gruppenhilfe beim Questen (twow-repo#627): A/B mit STOP-HARM abgebrochen.
- RezCapableOnly (twow-repo#688): HARM, bleibt 0. LevelFloor (twow-repo#767): ohne Wirkung, unterpowert.
- Hebel 2 im Schattenmodus (twow-repo#772): nicht übernommen.
- AckReplace für twow-repo#790: im A/B durchgefallen. Erst die Ursachendiagnose führte zu MODELFIX.

---

## 4. Was offen ist

Zählung nach dem ersten Bereichslabel (ob-xx vor ws-xx): Bot-Verhalten 127 offene Issues (ws-10: 122,
ws-70: 5), Welt und Regeln 29, Plattform und Betrieb 17, Bot-Befehle 14, Daten und Evidenz 10,
Leitstand 7, Routine 6, ohne Label 13. Andere Zählweisen (jedes Label statt nur des ersten) ergeben
z. B. 142 offene Verhaltens-Issues.

Prio-Spalte: GitHub-Label (p0, p1, p2), sonst „–“. „hoch“ steht für Punkte ohne Label, die eine
Wiederaufnahme zuerst angehen sollte.

### 4.1 Release und Basis (zuerst)

| Punkt | Prio | Stand | Nächster Schritt |
|---|---|---|---|
| Live-Abnahme v0.1 (24 h, #586 F) | hoch | Deploy und E1 am 10.12.2026 PASS; die 24-h-Abnahme wurde nicht mehr ausgewertet | Readout gegen #586 F; danach twow-repo#319, #726 und #586 schließen |
| Tag `v0.1.0` in twow-repo, GitHub-Releases | hoch | fehlt | Tag auf `e37139e6`, Releases in beiden Repos |
| twow-repo#816 Nightly rot (Boost 1.90 ohne `boost_system`-Config) | hoch | rot seit 07.11.2026 | Build-Fix; Regel: rote Nightly > 2 Tage braucht ein Eigentümer-Issue |
| twow-repo#38 Backup/Restore der Bot-Daten | p2 (wieder geöffnet) | Teilbelege, E1-Probe mit Backup/Rollback; volle Restore-Übung nie gelaufen | Restore-Übung |
| 7-Tage-Langzeitmessung (ADR-0031) | hoch | nie abgeschlossen; `docs/measurements/` hat nur die Vorlage | 7 Tage ununterbrochen mit 180 Bots |
| twow-repo#628 Ad-hoc-Gruppen auf Map-Threads ohne Lock | p0 | laut Gruppen-Chat über die Op-Queue (Standard 1) behoben; Issue offen | prüfen und schließen |
| twow-repo#11 LLM-Bridge-Adapter | p0 | faktisch geparkt, BotBrain aus | neu priorisieren oder schließen |

### 4.2 Plattform und Betrieb (OB-30)

| Issue (twow-repo) | Prio | Stand | Nächster Schritt |
|---|---|---|---|
| #775 Stabilität Test-PC 2 | – | wiederholte Hardware-Fehler (Machine Check) auf einem CPU-Kern: 22.11., 25.11., 09.12. | Hardware prüfen oder Rechner tauschen |
| #671 Test-PC 2: Tracks und Reset-Automatik „Phase 2“ | p1 | Reset-Job im Container gebaut, nicht abgenommen; E2E-Test nie gelaufen | Dienst starten, E2E-Test, abnehmen; erst danach lange Läufe |
| #810 Kernel-Speicherleck durch Windows-Prozessstarts | – | Watcher laufen jetzt in Linux-Containern | Leck-Messung nachholen |
| #770 Schutzregeln für alle Test-Kits | p1 | teilweise umgesetzt | für alle Kits fertigstellen |
| #728 Live-Render mit dist-Schlüsseln | – | Branch gepusht, kein PR | PR öffnen und prüfen |
| #620 Messregeln und Test-Harness | – | Rahmen steht | Doku schreiben |
| #618 Live loggt jede synchrone SQL-Abfrage | – | – | Konfig-Änderung |
| #614 Einrichtung Test-PC 2 | – | nur die OOM-Ursache vom November offen | mit Verweis auf #671 schließen |
| #541 Map-Skalierung bis 1 200 Bots | – | Analyse | Messung |
| #506 Tick-Kriterium beim ersten Live-Start | – | – | Deploy-Smoke-Kriterium festlegen |
| #483 RealmID 1 im Server, realmlist kennt nur id 2 | – | nur Analyse | Auswirkungen prüfen |
| #382 gerenderte Wartungsvariante der Konfig | p2 | Wartungs-Configs von Hand gerendert | Rendering bauen |
| #319 Release-Zug-Sammel-Issue | p1 | hängt am v0.1-Deploy | danach schließen |
| #310 Startlatenz des Compose-Smokes | p2 | – | – |
| #229 Helm-Chart mit statischen Modulen | p2 | – | niedrige Priorität |
| #771 import-issues.sh ohne Host-jq | p2 | klein | umsetzen |
| #788 Windows-Update-Fenster | – | Betriebsnotiz | schließen |
| PR #680 nofile-Ulimit für realmd/mangosd | – | offen | mit #682 zusammen entscheiden |
| PR #641 neun ungelesene Traces aus | – | offen | mit Telemetrie v1 entscheiden |

twow-core: #1128 MSVC rot (nur Diagnose, Fix #1130 gemergt, Issue offen); #28 Absturz-Gerüst entfernen
(p2); #27 WardenActions nicht definiert (p2); #1156 acht Schlüssel mit abweichendem Standard zwischen
`conf.dist` und Code (Teilfix #1158 gemergt); #1167 fehlende ConfigEcho-Einträge für drei Schlüssel.

### 4.3 Stabilität, Threads und Tick

| Issue (twow-repo) | Prio | Stand | Nächster Schritt |
|---|---|---|---|
| #563 Bot-Zustand aus fremden Region-Threads geändert | – | im Code behoben (Thread-Fix X5); Einstufung strittig, siehe Abschnitt 10 | prüfen und schließen |
| #676 Far-Teleport-Ack auf dem falschen Map-Thread | p1 | im Code behoben (twow-core#877/#878) | schließen |
| #560 MMapManager liest Map-Tabellen ohne Lock | – | – | Core-Fix |
| #595 Async-Jobs laden Terrain/Navmesh aus fremden Threads | – | – | TSAN-Build oder Lock-Audit |
| #600 Spielerliste ohne Lock von Map-Threads gelesen | – | – | wie #595 |
| #674 Master-Holder ändert Bots auf fremden Maps | p2 | – | Härtung |
| #698, #707, #710 weitere HARM-RACE-Funde (Rosterliste, Quest-Teilen, Gruppen-Kopie) | – | nach den Guards kein gemessener Fall | Lock-Audit |
| #722 Assertion in der Quest-Rettung | – | ein Absturz auf Test-PC 2 | Repro |
| #673, #675, #678 leerer MotionMaster | p2 | nicht gebaut; #678 ist Duplikat von #675 | Härtung bauen |
| #791 Alt-Bot bleibt nach Logout in der Spielerliste | – | statischer Fund, Manifest C2 | Fix |
| #807 Tick-Spitzen im Zellen-Update (989–1616 ms, steigend) | – | Diagnose CellsSlow gemergt (Schalter 0) | messen; Risiko für max. < 2000 ms |
| #808 Tick-Kosten je Bot und Subsystem | – | BotCostTrace gemergt (Schalter 0) | Inventur |
| #809 Live-Detektor für verlorene oder eingefrorene Bots | – | Entwurf | bauen |
| #416 21-s-Stall auf Map 0, #596, #597 Tick-Ausreißer | – | Analysen | je Gruppe beheben |
| #682 ACE-Handler-Tabelle nach RLIMIT_NOFILE | p2 | – | Obergrenze setzen |
| #474 Bot-QueuePacket wird nie verarbeitet (Objekt- und Item-Nutzung, Bewegung, Chat) | – | Analyse | Fix |
| #477 Nicht-Sofort-Logout von Bots hängt | – | BotLogout.NonInstantFix gemergt (Schalter 0, B12) | Abnahme, Flip |

### 4.4 Questen (L1–30)

| Issue (twow-repo) | Prio | Stand | Nächster Schritt |
|---|---|---|---|
| #601 Stillstand ab L10 (Grind-Fallback endet nie) | – | teils behoben (S2+S4, StaleObjectiveFilter, B23 mit Schalter 0) | QFEAS-C (siehe 9) zu Ende führen |
| #329 Bots binden sich nicht an machbare Quests | p1 | – | nach #601 neu bewerten |
| #581 Schleife an leeren Quest-Camps | – | Teil-Code | QFEAS-C |
| #594 L1–3 ohne Questroute, Backoff bis 10 min | – | Paar twow-core#635/#636 seit 25.10. CONFLICTING | ohne Merge schließen |
| #703 Rückstau aus der Wegfindungs-Analyse | – | weitgehend behoben (no_target-Rettung, L5-Tal, Loot-Schleife, UGL-C) | Rest prüfen, schließen |
| #716 0-XP-Quests (Blood Shard) | – | Hebel Schalter 0, Abnahme FAIL | geparkt |
| #724 wiederholbare Quests als „dropped“ geloggt | – | Code gemergt (twow-core#1078/#1079) | schließen |
| #738 Questgeber mit MaxLevel 0 verworfen | – | Fix MaxLevelZeroFix live | prüfen, schließen |
| #750 Questobjekte nur per Handwerk | p2 | Bots überspringen sie (CraftOnlySkip) | Herstellen bleibt offen |
| #783 L5–10 ohne Ziel nach StartValleyFix | – | keine Abnahme | messen |
| #786 volle Taschen: Questbelohnung geht verloren | – | nur vorgeschlagen | bauen |
| #806 66 skriptabhängige Quests L1–30 | – | Auswertung eines Smokes offen | auswerten, dann Hebel |
| #405 Questitems als Gameobjekte in der Welt | – | – | Analyse |
| #753, #755 Grind-Ziele (Horde L21–25, L2-Startgebiete) | p2 | geparkt | – |
| twow-core#1182 Eskort-/Zeitquests trotz Solo-Skip angenommen | – | geparkt | – |
| NeedPerObjective (H5) | – | Smoke PASS, Lauf u4 nicht belegt (unsicher) | Lauf und Auswertung |

### 4.5 Reisen und Wege

| Issue (twow-repo) | Prio | Stand | Nächster Schritt |
|---|---|---|---|
| #575 Wegfindung und Turtle-Gebiete, Phase 1 | needs-decision | Analyse und die meisten Fixes gemergt | als erledigt schließen, mit Verweis |
| #790 Fall vom Schiff nach Mapwechsel | – | MODELFIX Standard 1 | Live-Abnahme mit v0.1 |
| #717 Tiefenbahn: Bots warten endlos | – | – | Transport-Kante prüfen |
| #497 Zeppelinturm Tirisfal | – | – | Boarding in Cross-Map-Route |
| #501 Turtle-Zonen ohne Weg | – | – | Reiseknoten ergänzen |
| #532 Goblin-Flugmaschine Blackstone Island | – | – | Skript-Gossip-Taxi für Bots |
| #587 Zonenwechsel passend zum Level | – | – | Bandtabelle, Rettung ohne Kontinentwechsel |
| #342 Kontinentreisen mit Flug, Schiff, Zeppelin | p2 | – | – |
| #603, #792 Transport- und Flugkosten im Graphen | – | geparkt | Kostenterm |
| #731 Fraktionstor für Transport-Kanten | – | – | Fix in getCost |
| #730 RPG-Teleport-Cache ohne Map-Filter | – | – | Filter |
| #744 Reaktion zwischen Fraktionen wie im Core berechnen | p2 | Audit-Fund | Fix |
| #745 Spawn-Index: weitere Creature-IDs und Pool-Gameobjekte | p2 | Audit-Fund | Fix |
| #758 Turtle-Inhalt L1–30, den Bots nicht nutzen (Hubs, Flugmeister, Dungeons, Lehrer) | p2 | Bestandsliste | Reiseknoten und Ziele ergänzen |
| #777 Bots stoppen an der Greifenrampe Sturmwind | – | betrifft nur einen Test-Realm | an Plattform übergeben |
| Questabgeber Entry 248 (Map 0) | – | 27 von 48 near_stall-Abbrüchen im v0.1-Smoke | Daten/Position prüfen |
| B17 fix-(b) schlechter Startknoten | – | 3108 RouteFailDetail-Zeilen als Datenbasis | Fix bauen |

### 4.6 Kampf, Rotationen, Klassen

| Issue (twow-repo) | Prio | Stand | Nächster Schritt |
|---|---|---|---|
| #602 Klassen-Rotationen Turtle 1.18 | needs-decision | Code gemergt; ROTRETEST-Smoke S2–S5 PASS, S1 FAIL (Soul Link ist auf Turtle passiv) | Lauf ROTRETEST (Cold Snap, Arcane Power), dann Flip MageWarlockTriggerFix mit OK |
| #653, #656 Multi-Pulls an Grind-Camps | – | Grind.SafePull gemergt; Übernahme unsicher | Live-Profil prüfen |
| #607 Flucht und Adds | – | teilweise behoben | Stelle „possible ads“ in der PullStrategy |
| #610 Rast | – | größtenteils behoben | Distanz-Schwellwert |
| #588, #420 Buff-Spam | – | – | Buff-Ziele begrenzen |
| #356 Klassenfähigkeiten aus Quests für Roster-Bots | p1 | – | mit v0.2 V1 |
| #357 Verstärker-Schamane als Tank | – | Tank-Gewichte als PRs twow-core#1350/#1351 offen, OK liegt vor | nach dem Tag auf `release/0.1.x` neu öffnen |
| #367, #654 Schurke als Tank, Shadow-Dance-Haltung | – | Core #800/#801 gemergt; twow-core#802 + twow-repo#814 nur paarweise, Client-Update nötig | mit v0.2 |
| #293, #741 kleinere Spell-Fragen | p2 | – | – |
| #583 Begleiter-Trainingsfenster: leere Einträge, Client-Fehler | – | Teil des Weltpakets (B7) | mit E1 prüfen |

### 4.7 Tod, Wiederbelebung, Folgen

| Issue (twow-repo) | Prio | Stand | Nächster Schritt |
|---|---|---|---|
| #277 Desync im Totzustand blockiert den Leichenlauf | p1 | teils über Fix A und YieldPlayerMaster | Abnahme mit echtem Client |
| #303 Bots jagen veralteten Master-Koordinaten nach | p1 | Prüfschritt geplant | durchführen |
| #705 Wiederbelebung angenommen, aber nicht ausgeführt | – | – | Messung |
| #422 Todesserien auf Abgaberouten über dem Bot-Level | – | – | Gefahrenkarte/Level-Wächter prüfen |
| #550 Umweltschutz (Fall, Atem, Lava) und Wiederbelebung je Lage | – | – | – |
| #784 statische Funde aus dem Upstream-Abgleich (Gedränge, Fluchtring, Questlog-Zähler, Reisesuche) | – | teils in B24 (Schalter 0) | einzeln abnehmen |

### 4.8 Berufe und Ausrüstung

| Issue | Prio | Stand | Nächster Schritt |
|---|---|---|---|
| twow-repo#333 Bots sammeln und stellen her | p1 | F1 GrantFollowRanks gemergt (Schalter 0); Smokes am 09.12. PASS (kein Freeze-OK); GOI-B R1 gelaufen | GOI-B R2–R6, F1 v1.0 einfrieren und messen, dann GrantOnInit live |
| twow-repo#471 Kürschnern | – | kein Fix | Ursache suchen |
| twow-repo#472 Angeln (Skill bleibt 1) | – | kein Fix | Ursache suchen |
| twow-repo#318 bewusste Berufsphase ab L30 | p2 | – | – |
| twow-repo#524 zentrale Material-Reservierung | – | – | Herstellen, Verbrauchen und Questbedarf gemeinsam planen |
| twow-repo#735, #743, #746 Werkzeugkauf, Rezept- und Herstellprüfung | p2 | – | – |
| twow-repo#308 rollenbewusste Ausrüstung | p2 | Wertetabelle v2 live; Inhaber am 05.12.: 2 Kampfprofile, spec-optimale Fähigkeiten | Gewichte v2 reviewen |
| twow-repo#363 Händlerausrüstung bis L30 | p1 | keine Abnahme | messen |
| twow-repo#341 Need/Greed/Pass nach Rolle | p2 | – | – |
| twow-repo#339 Auktionshaus wieder einschalten | p2 | Vorbedingungen gesammelt | – |
| twow-repo#742 Klassenmaske in Item-Prüfungen | p2 | – | Fix |
| twow-core#31 Trainer erst nach erfolgreichem Lernen bezahlen | p2 | twow-repo#35 geschlossen, Core-Issue offen (unsicher, ob erledigt) | prüfen |
| twow-core#30 Berufsgrenze vor Anhebung des Spielerlimits | p2 | – | – |

### 4.9 Gruppen, Dungeons, Gilden

| Issue (twow-repo) | Prio | Stand | Nächster Schritt |
|---|---|---|---|
| #751 Dungeon-Pfad für reine Bot-Gruppen (T34) | p2 | Teil A, Teil B (`DungeonRun.Enable 0`) und Startfix gemergt; Lauf T34-C u1 INVALID (Hebel nicht live) | Rerun mit AutoRun = 1, dann Default-1-Paar |
| #752 fehlende Dungeon-Events ≤ L30 | p2 | Ursache: Unstuck holte lebende Bots aus der Instanz. Fix A gemergt (Schalter 0) | Messlauf Fix A; Fix B bauen (kein Bosspull ohne Heiler in Reichweite, Teleport zum Tank, mit Leader-Wait) |
| #688 Dungeon-Rez wählt Bots, die nicht wiederbeleben können | p1 | F1 und F3 gemergt; RezCapableOnly HARM | F2 und F5 (Rez-Budget je Leiche) |
| #629 Roster-Schutz in claim() | p1 | behoben, Abnahme-Smoke nicht belegt | Smoke, schließen |
| #630 kein Abbruch unerreichbarer Ziele in Spielergruppen | p2 | teilweise (Schurkin in Stealth bleibt stehen) | Repro für Folgefix |
| #677 Ad-hoc-Mitglied folgt dem Leader über Map-Grenzen | p1 | Kern über die Op-Queue erfüllt | Fix für Map-Grenzen belegen |
| #627 Gruppenhilfe beim Questen | p1 | STOP-HARM, Manager bleibt 0 | Questitem-Loot-Regel (Inhaber, #780), dann Questwahl nach Restbedarf |
| #780 Bots mit Spieler-Master looten keine Questitems | – | Code gemergt, Codepfad feuert | Abnahme des Inhabers |
| #548 Gildenmodell V2 | – | Code auf twow-core `main`, Schalter 0, ungemessen | mit v0.2; Thread-Race-Issue anlegen (siehe 9) |
| #800 Bot-Gruppen nach Restart aufgelöst | – | geparkt (Neubildung ~22–23 min) | – |
| #667 Shadowfang Keep: geschlossenes Hoftor | p2 | nicht bearbeitet | – |
| #343 Dungeon-Modus | p2 | – | – |
| #365 Bot-Gruppen mit Gruppen-Questlog | p1 | – | – |
| #324 levelgerechte Gruppen | p2 | – | – |
| #453 Leader setzt Instanz nach Clear zurück | – | – | – |
| #542 Bot-Rotation online/offline | – | Manifest D6 | v0.2 oder später |
| #551 Stadt-Rast | – | Idee | – |
| #485 Bot-Social: Gruppen für Gruppen-, Elite-, Eskort- und Dungeonquests, Gilden | – | Analyse und Entwurf (Manifest D19/D22) | mit v0.2 |
| twow-core#32 LFT-Bot-Füllung als Modul? | needs-decision | – | Entscheidung |
| #517 Battleground-Füllung | – | bis Stufe c gemergt, Schalter 0 | Smoke Schritt 2; Perf-Messung nur mit Go |
| #1, #28 Gruppen-Persistenz und Gruppen-Lebenszyklus | p1 / p2 | – | – |

### 4.10 Planer und A3 (ADR-0041)

| Issue (twow-repo) | Prio | Stand | Nächster Schritt |
|---|---|---|---|
| #726 A3-Planer: Schatten- und Schreibpfad | – | gebaut und gemergt; Live-Einsatz mit v0.1 | nach Deploy schließen |
| #776 Kostenbremse der Questgeber-Stufe | – | Code fertig, P3-AB2 ADOPT; Ziel over_budget ≤ 1 % nicht als PASS belegt | messen |
| #748 vorzeichenbehaftete Lesungen und Klammern | p2 | nicht gebaut | bauen |
| #761, #762 Planer-Zähler im Schattenlauf | p2 | Code-Prüfung offen | prüfen |
| #729 Entschärfen für geparkte Bots, BG, echten Master | – | Teil „echter Master“ gemergt (Abnahme HOLD) | Park/BG-Teil bauen |
| #640 Telemetrie v1 / PR #796 Stundentabelle | – | einziger offener Planer-PR, seit 29.11. ohne Review | Review, Merge oder Ablehnung |
| #679 Schalter-Aufräumen nach dem A2-Audit | – | Umsetzung bei anderen Chats; acht Core-PRs verwaist | neu aufsetzen oder schließen |
| #759 138 Default-0-Kandidaten | p2 | Inventar | Flips einzeln abnehmen |
| Planer-FIX3 | – | PREREG v0.4 als Entwurf, nicht eingefroren | einfrieren, laufen lassen |
| Wertmodell W2 / Todeskosten W3 | – | als Branches gepusht, kein PR | PR und Review |

### 4.11 Bot-Befehle und Addon (OB-15)

| Issue (twow-repo) | Prio | Stand | Nächster Schritt |
|---|---|---|---|
| #290 Befehlsleiste und Befehlsinventar | p1 | Inventar gemergt | Addon-Design |
| #389 Formationen für bis zu 40 Bots | p1 | – | Backlog |
| #779 FollowTaxi | – | Standard 1 | Abnahmetest |
| #778 StrangerReply | – | Schalter 0 | Flip und Abnahme (E10) |
| #561 Bots parken/wecken aus dem BotMenu | – | Code gemergt, Schalter 0 | Abnahme |
| #419 alle Bots in der Who-Liste (> 50) | – | – | Backlog |
| #423 Gruppenbefehle (tank kite, secure tank) | – | – | Backlog |
| #478 Bot-Chat in Say/Yell/Gruppe/Gilde | – | Schalter BotChat.Direct, Standard aus | Entscheidung des Inhabers |
| #593 Schalter für die Namensprüfung (Bots mit gesperrten Namen) | – | – | – |
| #360 VoiceOver-Addon, #362 Grafikpaket | p2 | Ideen | – |
| #355 Befehl `train` mit eigenem Laufweg zum Klassenlehrer | p2 | – | – |

### 4.12 Welt und Regeln (OB-20)

| Issue | Prio | Stand | Nächster Schritt |
|---|---|---|---|
| twow-repo#295 Reiten in 4 Stufen | p1 | über twow-core#275 gemergt | Abnahme, schließen |
| twow-repo#298, #322 Rares aktiv halten, Rare-Zensus | p1 | – | Design |
| twow-repo#330, #345 Bonus-Loot für Bosse und Truhen | p1 | – | – |
| twow-repo#291, twow-core#115 Karazhan 40 | p1 | – | Portal und Spawnkette wiederherstellen |
| twow-repo#482 Raid-Loot nach Bedarf | needs-decision | Tabelle v5 über twow-core#312 gemergt | Abnahme; Stufe 2 |
| twow-repo#348 34 Quests ohne Abschluss-Skript | p2 | Daten und Analyse liegen vor | Fix entwerfen |
| twow-repo#441 Kill-Credit „Not Alone“ | – | twow-core#1302 gemergt | GM-Prüfung |
| twow-repo#638 Geister-Eingänge | – | twow-core#1184 gemergt | GM-Prüfung |
| twow-repo#694 Kheyna | – | twow-core#1186 offen | nächster Zug |
| twow-repo#727 Jahrmarkt-Wochenrhythmus | – | twow-core#1124 HOLD | Hauptzug |
| twow-repo#443, #439 Timbermaw/Karrsh, Defiler-Belohnung | – | twow-core#237 CONFLICTING seit Zug 9 | Inhaber-Entscheidung, Merge in einem Zug |
| twow-repo#747 Moro'gai-Lehrer ohne trainer_type | – | Daten geliefert | trainer_type ergänzen |
| twow-repo#461 116 Spawns ohne Terrain | – | abgeschaltet (twow-core#252) | Wiedereinfügen braucht Client-Terrain |
| twow-repo#379, #813 V1 Klassenlehrer und Klassenquests | – | drei PRs auf HOLD (twow-core#1349, #1357, #1368) | GPS-Prüfung der 9 Trainer, D4-Abfrage, v0.2-Zug |
| twow-repo#408 Inhalte ohne Ziel | – | teilweise (twow-core#232, #234) | Audit-Rest |
| twow-repo#734 (PR) Zonen-Level-Overrides | – | offen | Inhaber-Entscheidung |
| twow-repo#346, #347 Ragnaros-Questitem, Thunderaan feindlich | p2 | – | Fix |
| twow-repo#309, #370, #412, #426, #429, #434, #553, #695, #20 | p2 / – | Design, Backlog oder Inhaber | im Issue |
| twow-core#33 Inhalte aus einem verwandten Projekt übernehmen | needs-decision | – | – |

### 4.13 Daten und Evidenz (OB-40)

| Issue (twow-repo) | Prio | Stand | Nächster Schritt |
|---|---|---|---|
| #366 Roster-Ausbau auf 272 | p2 | überholt durch 154/180 | als überholt schließen |
| #518 Roster bis 800 | – | wartet auf das Skalierungs-Gate | – |
| #578, #579, #580 Lehrer-Zauber, Quest-NPC-Spawns, Feiertage aus | – | Daten vorhanden; Fixes sind Weltmigrationen (E1) | mit E1 erledigt prüfen |
| #569 GM-Testkonto übersteht Test-Resets | – | Evidenz vorhanden | schließen |
| #570 Rollenspiel-Gildennamen | – | Spielentscheidung | – |
| #30 Spendenpunkte härten | p2 | – | – |
| #388 Videos des Inhabers als Evidenz | – | – | – |
| #9 SQL-Änderungen am Roster außerhalb des Prozesses erkennen | p2 | – | – |

### 4.14 BotBrain, LLM und KI-Chat

BotBrain ist in Test und Live aus (twow-repo#754, p1). Der Planer im Core ersetzt die Reiseplanung.

| Issue (twow-repo) | Prio | Stand | Nächster Schritt |
|---|---|---|---|
| #757 Ersatzplan für das abgeschaltete BotBrain | p2 | Planer aus v0.1 ist der Ersatz | Persönlichkeit und Dialog neu planen |
| #574 KI-Chat Stufe 1 (Flüstern und Gruppe) | – | entschieden: Modell Haiku, Flüstern und Gruppe; Kappung und Schlüssel offen | Design, dann Code |
| #664 Bot-Dialog über die Claude-API | – | Plan und Testplan | – |
| #11, #15, #21, #22 LLM-Bridge-Integration und Live-Test | p0 / p1 / p2 | geparkt | neu bewerten |
| #13, #14, #44 LLM-Konfig, Kanal-Blockliste, Rate-Limits | p2 | – | – |
| #20, #43, #282 Persönlichkeit, Gedächtnis, RPG-Kontext | p1 / p2 | – | – |
| #45, #46, #47 WASM-Sandbox, Headless-Clients, Zeichenfehler im Chat | p2, deferred | – | – |
| #8 tote Konfig-Schlüssel | p2 | blockiert auf BotBrain | – |

### 4.15 Roster, Architektur, Leitstand

| Issue (twow-repo) | Prio | Stand | Nächster Schritt |
|---|---|---|---|
| #338 Roadmap und Release-Züge | p1 | Leitdokument der Planung | mit dem Abschlussstand aktualisieren |
| #813 Umfang v0.2 | – | nicht freigegeben | Freigabe durch den Inhaber |
| #586 Manifest v0.1 | – | offen bis zur Live-Abnahme | nach dem Readout schließen |
| #787 kombinierter Demo-Schlüsselsatz vor den letzten Flips | – | nicht begonnen | – |
| #544 priorisierter Optimierungsplan für Bots | – | Plan (Manifest D18) | gegen den Abschlussstand abgleichen |
| #25, #26 Kohorten-Zuordnung, Rollen ab L10 | p1 / p2 | teils durch das 180er-Roster überholt (unsicher) | prüfen, ggf. schließen |
| #95 dynamische Module | p2 | – | – |
| #104 Roster-Gate-Regressionstests | p2 | – | Tests in twow-core |
| #117, #468 Upstream beobachten | p2 / – | Upstream-Fork eingestellt | schließen oder neu ausrichten |
| #391, #540, #591 Startphase, Reisestau, ActionBudget | – | Analysen | – |
| #510, #613 Shim-Grenzen, Gossip-Hook | p2 | Teil A behoben, Teil B offen | Gossip-Hook anbinden |

### 4.16 Offene PRs

**twow-core (24):**
- HOLD für den Hauptzug v0.2: #1368 (Off-Faction-Klassenlehrer), #1357 (Klassen-Grants, Schalter 0),
  #1349 (Bot-Paare Tauren-Paladin, Nachtelf-/Hochelf-Schamane), #1124 (Jahrmarkt), #802
  (Shadow-Dance-Spellzeilen), #1353 (Retest-Traces, `main`-Zwilling des gemergten #1352).
- aktuell ohne Hold: #1351/#1350 (Tank-Gewichte, OK liegt vor; nach dem Tag auf `release/0.1.x` neu
  öffnen), #1186 (Kheyna).
- verwaiste Schalter-Aufräum-PRs vom 04.11.: #853, #854, #857, #858, #873, #874, #875, #876.
- Altlasten älter als 6 Wochen: #237 (Karrsh, CONFLICTING), #352 (Agenten-Richtlinien), #355
  (Hotfix 8.36, vermutlich obsolet), #635/#636 (PosStuck, schließen), #646/#647 (Telemetrie-Formate).

**twow-repo (16):**
- Entwürfe: #487 (Bot-Social v2), #489 (Hotfix-Builds Phase A), #639 (Bootstrap-Test, nicht mergen).
- offen: #549 (Agenten-Richtlinien), #641 (Traces aus), #662 (FOOTGUNS FG-095), #670 (Doku Test-PC 2),
  #680 (nofile-Ulimit), #734 (Zonen-Level), #796 (Telemetrie-Stundentabelle), #814 (Client-Patch
  Schurken-Tank, HOLD, nur mit twow-core#802).
- Test-Pins, die nie gemergt werden sollen: #815, #818, #819, #820, #821.

### 4.17 Tracker-Aufräumen

- Offene Zwillinge der Import-Duplikate (Abschnitt 1) prüfen und zusammenführen.
- Test-Pin-PRs schließen; verwaiste Core-PRs schließen oder neu aufsetzen.
- Im Code behobene, aber offene Issues schließen: z. B. twow-repo#563, #676, #628, #724; dazu #575 und
  #366 als erledigt bzw. überholt.
- Veraltete Doku: Das twow-core-README nennt „~1000 Bots“ und regelmäßige Upstream-Merges (FG-004,
  OT-022). OPEN-THREADS ist seit Herbst nicht gepflegt. ADR-0031 spricht von „1.12“ statt Turtle 1.18.1.

---

## 5. Architekturentscheidungen (ADRs)

Status wie in der jeweiligen Datei unter `docs/adr/`. ADR-0032 bis 0037 gibt es nicht. Daneben liegen dort
`DECISION-REGISTER.md`, `README.md` und `SOURCES.md`.

| ADR | Inhalt | Status |
|---|---|---|
| 0001 | Neun Workstreams mit stabilen IDs | Accepted; ergänzt 05.09. (Hub-Gate entfällt) |
| 0002 | Evidenz-Hoheit und ausdrückliche Änderungs-Gates | Accepted; ergänzt 05.09. |
| 0003 | Historische Chats nur per Querverweis | Accepted |
| 0004 | Eigenes Quell-Repo mit strenger Inhaltsgrenze | Accepted |
| 0005 | Upstream-Historie erhalten, schrittweise modularisieren | Superseded (durch 0020/0021) |
| 0006 | Betriebsverantwortung, geordnetes Herunterfahren (World, realmd, DB) | Accepted |
| 0007 | Migrationen nur vorwärts, mit geprüftem Backup und Rollback | Accepted; ergänzt |
| 0008 | Baselines brauchen sauberen Quellstand und Build-Provenienz | Accepted; ergänzt |
| 0009 | Matrix aus 52 Rasse/Klasse-Kombinationen für Bots | Grenze akzeptiert, Zuteilung offen |
| 0010 | Persistentes, geordnetes GUID-Roster ohne automatischen Ersatz | Accepted |
| 0011 | Versionierte, transaktionale Roster-Verwaltung | Accepted |
| 0012 | Externer LLM-Kindprozess, fail closed | Accepted; ergänzt |
| 0013 | Strenger LLM-Draht- und Lebenszyklus-Vertrag | Transport-Teil ersetzt |
| 0014 | Deterministische, gespeicherte Bot-Persönlichkeiten | Accepted, Integration offen |
| 0015 | Persönlichkeits-Regeln getrennt von der LLM-Bridge | Accepted |
| 0016 | Teilfortschritt der Spendenpunkte in `tw_logon` | Accepted und migriert |
| 0017 | Berufe-Aufteilung Spieler/Bot, frühes Reiten | Accepted, Reiten teils durch twow-repo#295 ersetzt |
| 0018 | Bereinigte Runbook-Evidenz im Haupt-Repo | Accepted |
| 0019 | Binäre Windows-Build-Eingaben extern und gepinnt | Superseded |
| 0020 | Zwei-Repo-Split gegen Upstream | Proposed (gelebt) |
| 0021 | Modulgrenzen, Schema je Modul | Proposed |
| 0022 | Teststrategie (fünf Ebenen, CTest) | Proposed |
| 0023 | Container, Ein-Befehl-Vertrag, Images befördern | Proposed (gelebt) |
| 0024 | Invarianten 1–6 | Proposed, aber überall als bindend zitiert |
| 0025 | Repo- und Projektstruktur | für `core/` Accepted, sonst Proposed |
| 0026 | Herkunft und Provenienz | Accepted; Upstream of record entfällt |
| 0027 | MariaDB als einzige Datenbank | Proposed |
| 0028 | Linux + Docker als Ziel, Windows nur Compile | Accepted |
| 0029 | Arbeitsverfolgung: ADRs, Footguns, generierte Issues | Proposed |
| 0030 | Lokale MariaDB über Loopback ohne TLS | Accepted |
| 0031 | Zweck des Projekts mit Messgrößen D1–D4 | **Proposed, nie angenommen** |
| 0038 | Konfiguration als Code mit Provenienz | Accepted |
| 0039 | Externe Bot-Planung, UUID-Identität, Gedächtnis | Accepted (in der Praxis abgeschaltet) |
| 0040 | Modul-Zuständigkeit und Core-Grenze | Accepted |
| 0041 | Zielarchitektur Bot-Verhalten (Strangler) | Accepted 04.11.2026, Umsetzung läuft |

Offene Punkte zu den ADRs:
- ADR-0031 sagt „planned out of process“. Das widerspricht der Praxis, denn skaliert wurde im Core. Die
  vorgeschlagene Umformulierung wurde nie entschieden.
- ADR-0024 und ADR-0031 tragen Gates und Invarianten, stehen aber auf „Proposed“.
- DECISION-REGISTER nennt als offen: Berufe-Rollout, Reittier-Abdeckung (twow-repo#295), Nachweis für
  250/500 Bots, Spendenregel, alte „manual“-Migrations-Hashes, späteres Evidenz-Repo.

---

## 6. Test- und Messmethoden

### 6.1 Abnahmeweg eines Hebels

1. Code mit eigenem Schlüssel, Standard 0, als PR-Paar.
2. Erreichbarkeit belegen: Gate mit Datei und Zeile, Smoke-Zählung, effektives N.
3. PREREG schreiben, reviewen lassen, einfrieren (Hash).
4. Buchung (Q/C/L) und Readout-Vertrag.
5. Smoke, dann Lauf als Crossover (AB/BA in derselben Einheit).
6. RESULT gegen die eingefrorenen Schwellen.
7. Bei ADOPT: Default-1-PR-Paar, OK des Inhabers, Live-Zug mit KEYPROOF und Readout.

### 6.2 PREREG – Pflichtinhalte

- Hypothese, Primärmaß und Schutzgrößen. Abgaben je Bot-Stunde dürfen höchstens 5 % fallen.
- Schätzer und Schwellen, vorab gerechnet: Placebo- und Power-Rechnung mit dem eingefrorenen Schätzer.
- Effektives N mit Gate. Das Start-Roster muss zur Hypothese passen (z. B. Ruhestein-Rückfall erst ab
  L11 messbar).
- Metrik je Exposition: Tode pro XP oder pro Kampf, nicht pro Bot-Stunde. Letzteres bestraft gerade die
  Fixes, die Bots wiederbeleben oder befreien.
- Exposition nur in ganzen Uhrstunden zählen.
- Abbruchregeln (STOP-HARM), NODATA-Regel, Mitlast als Kovariate.
- Vor jedem Arm: KEYPROOF aller Schlüssel und Echo-Diff gegen die Referenz.

### 6.3 Statistische Lehren

- Todesraten sind überdispers. Poisson-Grenzen waren 1,6- bis 2,6-mal zu eng.
- Paralleles A/B im selben Realm hatte eine Power von nur 0,2–0,4 und lieferte einen falschen FUTILE und
  einen falschen INVALID. Kohorten im selben Realm sind nicht unabhängig, weil sich Gruppen mischen
  (FG-094).
- Bootstrap-Urteile kippten nahe der Schwelle je nach Reihenfolge und Seed.
- „Keine Zeile“ in einem Top-N-Trace heißt nicht „0 Casts“.
- Ein Gate vor dem Login liest 0; maßgeblich ist der Messpunkt nach +10 min.
- Quest-Abgaben aus der DB zählen, nicht aus Bot-Logs (FG-092).
- DB-Gruppenzählungen immer auf Roster-GUIDs filtern.

### 6.4 Regel Ä18: Buchungs- und Messpflicht (ab 07.12.2026)

- **Buchung:** Jeder Testlauf, jeder Build-Slot und jedes Live-Ereignis steht vor dem Scharfschalten in
  einer zentralen Buchungsliste. Felder: Realm/Rechner, von–bis, Klasse Q (Ruhe nötig), C (Mitlast ok)
  oder L (Live-Ereignis), Ressourcen, Chat und PREREG-Hash.
- **Konflikte:** Überschneidet sich eine Q-Buchung mit einer anderen auf demselben Rechner, oder L mit Q,
  oder passt der Realm nicht zur PREREG, wird nicht gestartet.
- **Readout-Vertrag:** Messgröße, Schlüssel und KEYPROOF, Sammler, zuständiger Chat, Termin der ersten
  Zahl. Ein Live-Zug ohne Vertrag ist ein Alarm. Ein Wächter meldet NODATA, wenn Zeilen ausbleiben.
- **Werkzeuge:** Spezifikation v1.0 mit Nachtrag, Prüfskript (awk) mit 29 grünen Fixtures, Build-Slot
  v2.8, NODATA-Wächter. Ein Audit am 09.12. lief fehlerfrei. Die Scharfschaltung war für den 10.12.
  geplant und entfiel mit dem Freeze (unsicher).

### 6.5 Betriebsregeln für Messungen

- Lange Verhaltensläufe gehören auf einen eigenen Testrechner, nicht auf den Arbeitsrechner.
- Watcher laufen in Linux-Containern, nie als Windows-Schleifen (Kernel-Leck, twow-repo#810).
- Secrets nie lesen, nur sourcen.
- Live-Fenster: Ports und fremde Prozesse 24 h vorher prüfen, nicht 15 min vorher; Ersatztermin vorab
  vereinbaren.
- Jeder Status nennt die Auslastung je Rechner pro 24 h. 0 h ist ein Alarm.

### 6.6 Langzeitmessung nach ADR-0031

Gemessen wird über tägliche CSV-Dateien (`perf.log` mit TickStats, `deaths.csv`, `bot_events.csv`) und
einen DB-Snapshot. Ein fehlender Tag lässt das Urteil OPEN. Über 180 Bots erst nach mindestens 7 Tagen
bei 180 mit allen Gates grün und OK des Inhabers. Diese Messung wurde nie abgeschlossen. Ein Live-Sammler
(botcollect v0.2) lief zuletzt als Health-Container und lieferte Live-Zahlen.

---

## 7. Lehren aus allen Chats

**Struktur der Arbeit.** Ein Leitstand (OB-00) koordinierte, der Inhaber entschied. Fach-Chats: OB-10
Bot-Verhalten (Review), OB-15 Bot-Befehle und Addon, OB-20 Welt und Regeln, OB-30 Plattform und Betrieb,
OB-40 Daten und Evidenz, OB-50 Recherche, OB-60 Routine-Code und Tests. Dazu Fach-Sitzungen für Questen,
Berufe, Wegfindung, Gruppen, Rotationen und das Projekt A3 (Planer). Gemergt wurde nur über eine
Merge-Spur bei grüner CI, nach OK-Zeile eines Reviewers.

**OB-10 Bot-Verhalten**
- Engpass ist der Weg, nicht die Entscheidung. Hebel, die Unerreichbares überspringen (SharedUnreach,
  QuestFeasibility, UnreachableGiveUp), bringen mehr als neue Planerlogik.
- Mehrere „wirkt nicht“-Befunde waren Schlüssel, die live nie griffen: Hook vor der Skript-Registrierung,
  Overlay-Konfig, fehlender Reload.
- Messungen scheitern öfter am Aufbau als am Code.

**Questen**
- Ab L10 stoppt Questen an Sperren, nicht an fehlenden Quests. Ein Quest-Latch ab Login erklärt 86 % der
  Stillstände. Der Grind-Fallback senkt Quest-Anfragen von 3,42 auf 0,02 je Bot-Stunde, obwohl 6–14
  passende Quests offen sind. Er prüft nie, ob eine Quest abgegeben werden kann.
- Die Langsamkeit bei L11–20 kommt aus der XP-Kurve, nicht aus weniger XP pro Stunde.
- Breite „mehr Quest“-Pakete scheitern an den Vetos. Schmale Filter gegen schlechte Ziele wirken.
- 89–100 % der Fluchten enden tödlich; 25–37 % der Tode fallen in die ersten 60 s nach der Ankunft.
- Unabgebbare Wiederholungsquests machen rund 66 % der „complete_stale“-Fälle aus.

**Berufe**
- Bots erreichen den Trainer zu selten: 278 Trainingskandidaten führten zu nur 43 Trainings. Zuteilen
  schlägt Hinlaufen (GrantOnInit, F1, FreeForPersistentRoster).
- Erst die Erreichbarkeit des Codepfads belegen, dann messen. Verbrauchsgüter laufen nur über die
  Strategie „consumables“ (nur Roster-Bots allein, nicht im BG).
- Herstellen, Verbrauchen und Questbedarf konkurrieren (wer verbraucht, stellt weniger her:
  0,950 [0,914; 0,989]). Ein Nachfolger sollte alle drei gemeinsam planen.

**Wegfindung**
- „Stuck“ kommt fast immer aus dem Reisegraphen. Routenfehler sind schlechte Start- oder Endknoten. Abhilfe:
  mehr Knoten an Questgebern und Startgebieten, schlechte Knoten ausschließen. A* ist nicht das Problem.
- Lange Routen scheitern bei L1–10 fast nie (1 von 1 156). Die Probleme sind lokal.
- Erst die Ursache messen, dann fixen (Beispiel MODELFIX).

**Gruppen und Dungeons**
- Quest-Gruppen des Managers bilden sich, schaffen die Gruppenquest aber nie für alle: Questitems fallen
  je Leiche nur einmal, Gruppen leben zu kurz, Partner sind außer Reichweite für den Kill-Credit.
- Für 5er-Dungeons gibt es noch keinen belegt funktionierenden Zustand: 30 Läufe mit 5 Clears und
  55 Toden, 8 von 9 Läufen enden an der Wiederbelebung. Ein Druide wird als Rezzer gewählt, kann aber
  nicht wiederbeleben.
- Gruppen-Operationen nicht als ganzen Pass auf den World-Thread legen; Join/Leave kostet 9–14 ms je
  Ereignis. Sicher ist nur das schmale Einreihen über Op-Queue oder WritePath.

**Rotationen**
- Turtle-Daten zuerst prüfen. Vor jedem Rotationsfix die `spell_template`-Zeile der Turtle-Welt lesen und
  per Log-only-Trace zeigen, dass der Knoten überhaupt ausgewertet wird.
- Gruppen- und Dungeonläufe starben an Thread-Grenzen, nicht an Rotationen.

**Befehle, Welt, Recherche, Routine (OB-15, OB-20, OB-50, OB-60)**
- Engpass war die Abnahme, nicht der Code. Ohne feste Testfenster stapeln sich ungetestete Schalter.
- DB-Abfrage statt Annahme: Im Basis-Dump fehlen Turtle-Quests. Textcontracts prüfen kopierte Datenzeilen
  nicht.
- Rettungslogik (Unstuck, Repop, Ruhestein, Quest-Rettung) braucht eine Instanz- und Gruppen-Schranke.
- Weltdaten-Migrationen nur mit dem vollen Satz: Guard, End-State-Prüfung, exakter Rollback, Contract mit
  Negativproben, Probelauf auf einer Wegwerf-DB.
- Tests mit echtem Client brauchen exakte Anleitungen (Kontoanlage, Questmodus, Stufe, Teleport).
- Ein neuer ConfigEcho-Schlüssel muss alle Source-Contracts der Nachbarn mitziehen.
- Beim Vergleich mit anderen Bot-Projekten war der Gewinn meist ein Schalter, kein Fremdcode. Lizenzen
  pro Datei und Autor prüfen, nie aus dem Repo-Etikett schließen.

**Plattform, Daten, Planer (OB-30, OB-40, A3)**
- Kapazität ist Planung: Ein fehlender Ausführer (Reset-Job) ist ein Stop-the-line-Signal. Test-PC 2
  stand deshalb tagelang still. Zwischen 02.–04.12. und 09.12. lief dort kein echter Testlauf, am 09.12.
  nur Smoke-Läufe.
- Freigabe- und Buchungslogik kosteten mehr Zeit als die DB-Arbeit. E1 war ab 05.12. fertig und war bis
  zum Freeze am 09.12. nicht live eingespielt.
- Bewährt: Evidenz vor dem Reset, Werkzeuge mit Hash-Pin, atomare DONE-Zeilen.
- Der Prozess hat den Durchsatz überholt. Besser: Standard-PREREG-Vorlagen mit fertigen Werkzeugen,
  parallel auf allen Rechnern; Inhaberfenster nur, wenn ein echter Client nötig ist.

**Übergreifend**
1. Erreichbarkeit vor Logik.
2. Schlüssel müssen nachweislich wirken.
3. Nur Crossover in einer Einheit entscheidet.
4. Der Messaufbau kostet mehr Läufe als der Code.
5. Nichts Schweres auf den World-Thread; fremde Map-Threads nie direkt anfassen.
6. Turtle ist nicht Vanilla oder TBC.
7. Tod und Flucht sind das Querschnittsproblem, an dem ein Folgeprojekt ansetzen sollte.
8. Die Arbeit mit vielen parallelen Sitzungen erzeugte rund 1 000 Branches in twow-core und Hunderte
   Worktrees. Weniger Parallelität und frühes Aufräumen sparen viel Pflege.

---

## 8. Bekannte Fallen (Auswahl aus FOOTGUNS.md, FG-001 bis FG-094)

| Nr. | Falle |
|---|---|
| FG-001/002 | Ein Clone ist nicht der Live-Server und ohne Clientdaten und Secrets nicht lauffähig. |
| FG-004 | Botzahlen im twow-core-README („~1000 dauerhaft online“) sind nicht aktuell. |
| FG-005/006 | Nie zum Upstream pushen, nie Historie umschreiben. |
| FG-034 | Keine Zugangsdaten in Befehlen oder Berichten. |
| FG-036 | Vor jeder DDL ein geprüftes Backup. |
| FG-044 | Kein automatischer Ersatz im Roster. |
| FG-073 | Keine kompletten Evidenz-Ordner nach Git kopieren. |
| FG-080 | Generierte Laufzeit-`.conf` nie von Hand bearbeiten. |
| FG-092 | Quest-Abgaben aus der DB zählen, nicht aus Bot-Logs. |
| FG-094 | A/B-Kohorten im selben Realm sind nicht unabhängig. |
| FG-095 (PR twow-repo#662) | Ein T0-Gate, das seinen eigenen Abfragefehler verschluckt. |

Weitere Fallen aus der Praxis:
- `-DALLOW_TURTLE_ADDONS=ON` vergessen: Der Client meldet „interface corrupt“.
- Schlüssel in `OnAfterConfigLoad` setzen: Das feuert vor der Skript-Registrierung, der Schlüssel wirkt nie.
  So war der Dungeon-Pfad (T34) in keiner Messung live.
- `DungeonClear.Gate.ActiveRunOnly` wirkt erst mit dem Startfix (0.1.1); vorher war er wirkungslos.
- Das persistente Roster ignoriert die Min/Max-Werte der Zufalls-Bots.
- Overlay- und Profilschlüssel können einen Hebel in beiden Armen stilllegen. Was gilt, zeigt nur die
  gerenderte Konfiguration.
- Den twow-repo-Tag auf `main` setzen statt auf `e37139e6`: Er landet dann auf einem späteren Commit.
- Upstream-Annahmen aus TBC übernehmen (z. B. Soul Link ist auf Turtle passiv; Druiden können in 1.12
  nicht wiederbeleben).
- Commits, die nur über PR-Referenzen auf GitHub liegen, holt ein normaler Clone nicht.

---

## 9. Was nicht mehr umgesetzt wurde

**Eingefrorene Läufe** (PREREG fertig, wegen des Freezes nicht gelaufen oder nicht ausgewertet):

| Lauf | Zweck | Stand |
|---|---|---|
| QFEAS-C | Crossover der Quest-Blocklist (QuestFeasibility) | u1 am 09.12. gestartet, nur deskriptiv auswertbar; u2 nicht gelaufen |
| SharedUnreach-Lauf | gemeinsames „unerreichbar“-Gedächtnis | PREREG eingefroren, nicht gelaufen |
| ROTRETEST | Cold Snap, Arcane Power | PREREG eingefroren, nicht gelaufen |
| YieldPlayerMaster + KeepPlayerMaster | Abnahme mit echtem Client | PREREGs fertig, Inhaberfenster entfallen |
| T34-C u2 | Dungeon-Pfad reiner Bot-Gruppen mit AutoRun = 1 | Rerun nicht mehr gelaufen |
| F42 HearthFromBotNode | Ruhestein als Rückfallweg | nicht gelaufen |
| UGL-C 24 h live | Live-Abnahme nach v0.1-Deploy | hängt am Deploy |
| GOI-B R2–R6 | GrantOnInit A/B | R1 gelaufen (3 gültige Einheiten), Auswertung versiegelt |
| F1 v1.0 | Folge-Ränge bei Berufen | Smokes PASS, Freeze offen |
| Planer-FIX3 | Planerkorrektur | PREREG nur Entwurf |
| B8-Apply | Klassenlehrer auf dem Test-Realm | Paket fertig, nicht ausgeführt |

**Nicht gebaute oder nicht angelegte Teile:**
- Fix B für twow-repo#752 (Boss-Pull nur mit Heiler in Reichweite, Teleport zum Tank, Leader-Wait);
  das Design ist nur in den Abschlussnotizen beschrieben.
- Issue „GuildFill: Leader-Lesung racet mit Guild::SetLeader“ (Entwurf fertig, nicht angelegt; bei
  Schalter 0 ohne Wirkung).
- Reset-Automatik Phase 2 auf Test-PC 2 abnehmen (twow-repo#671).
- Wertmodell W2 und Todeskosten W3 als PR (nur Branches).
- Telemetrie Stufe A (PR twow-repo#796) nicht entschieden.
- Live-Diff mit dem Snapshot-Kit (nie ein echter Live-Diff).
- Tech-Tree-Befüllung für die Planung.
- Live-Readout nach dem v0.1-Deploy (hängt am Deploy) und die Rückkehr des Gruppen-Test-Realms auf Roster v8.
- Die Ä18-Prüfung als automatischer Check.

**Nicht mehr begonnen:**
- v0.2 insgesamt (twow-repo#813): Rasse/Klasse-Paare, Gildenmodell live, KI-Chat, Battlegrounds,
  Schurken-Tank mit Client-Update.
- Skalierung über 180 Bots (Welle 2 bis 360, Pläne bis 800 und 1 200).
- Raids mit Bots, Bot-Rotation, Auktionshaus für Bots.
- Upstream-taugliche Fixes aus dem großen Sammel-Commit (102 Dateien, rund 33 Fixes) wurden nie
  einzeln herausgelöst. Der Upstream-Fork ist inzwischen eingestellt.
- Queue der Questen-Arbeit: Abnahme QuestScriptCredit, Upstream-Port, B4-Ausschluss einzelner Quests,
  Re-Death-Guard im Questbuch, QFEAS-C auf Test-PC 2 wiederholen.

---

## 10. Widersprüche und Unsicherheiten

- **twow-repo#563:** Ein Chat führt das Issue als offene Thread-Race mit Crashrisiko, ein anderer als im
  Code behoben (Thread-Fix X5). Nicht entschieden.
- **twow-repo#548 (Gildenmodell V2):** Angaben zu den gemergten Stufen weichen ab (G1/G3/G4 bzw. G1–G3).
- **NeedPerObjective (H5):** Ob Lauf u4 und die Endauswertung stattfanden, ist nicht belegt.
- **Grind.SafePull:** Ob die Übernahme abgeschlossen ist, zeigt nur das Live-Profil.
- **twow-core#1368:** CI-Status und OK-Zeile vor einem Merge neu prüfen; die Angaben widersprechen sich.
- **B14:** Welche PR B14 umsetzt, ist nicht belegt. (B31: twow-repo#733 ist am 05.12.2026 gemergt.)
- **Trainer-Bezahlung:** twow-repo#35 ist geschlossen, twow-core#31 offen.
- **Manifest A:** 12 weitere A-Zeilen gelten als „vermutlich erledigt“, ohne Beleg.
- **ADR-0031** nennt „WoW 1.12“; gemeint ist Turtle WoW 1.18.1.

---

## 11. Was nicht auf GitHub liegt

- **Mess- und Arbeitsunterlagen:** PREREGs, RESULTs, Kits, Auswerter, Smoke-Blätter und Journale aller
  Chats liegen gehasht in einer lokalen Evidenzablage. Sie enthalten teils GUIDs, Namen und lokale
  Konfiguration und werden deshalb nicht veröffentlicht. Die Ergebnisse stehen zusammengefasst in dieser
  Datei und in den Issue-Kommentaren.
- **Live-Daten:** Live-Charaktere, Live-Backups und der bereinigte Datenexport für Testdatenbanken sind
  **privat archiviert**. Sie enthalten Konto- und Charakterdaten und gehören nie in ein öffentliches Repo.
- **Clientdaten und Client-Patch-Dateien:** nicht in Git (Invariante 5). Sie müssen zum verwendeten
  Client passen.
- **Secrets und Zugangsdaten:** nie in Git. Wer weitermacht, legt eigene an.
