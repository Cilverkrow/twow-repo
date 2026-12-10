# TWoW – Turtle-WoW-1.18.1-Server mit organisch spielenden Bots

> **Projekt eingefroren seit 09.12.2026, Projektende 24.12.2026.** Letzter Stand ist **v0.1** („Planer-Release“, Hauptzug 10).
> Diese Datei ist der Einstieg für alle, die das Projekt verstehen oder fortsetzen wollen.
> Die lange Fassung mit allen Listen steht in [`docs/PROJECT-STATUS-v0.1.md`](docs/PROJECT-STATUS-v0.1.md).
>
> Schreibweise: `twow-repo#N` = Issue/PR in diesem Repo, `twow-core#N` = Issue/PR im Core-Repo.

> **Private, non-commercial hobby project.** Run privately for its owner and a few friends over a private VPN; no public server, no donations, no paid perks, and money is never taken. The repository contains only our own source, configuration templates and documentation — **no Blizzard or Turtle-WoW client files** (DBC/MPQ/models/textures) and no secrets. World of Warcraft is a trademark of Blizzard Entertainment; this project is not affiliated with Blizzard or Turtle-WoW.
>
> The previous English README (fork history, upstream relation, feature overview) is kept in [`docs/README-fork-overview.md`](docs/README-fork-overview.md).

## Projekt in einem Absatz

TWoW ist ein privater, nichtkommerzieller Hobby-Server für **Turtle WoW 1.18.1** (Client-Build 7272) für
einen Inhaber und ein paar Freunde. Es läuft auf einem CMaNGOS/VMaNGOS-Core mit Playerbots. Der Kern des
Projekts sind **persistente Bots, die organisch spielen**: Sie questen, reisen, lernen und nutzen Berufe,
rüsten sich passend aus, gehen mit dem Spieler in Dungeons und handeln. Zwei Regeln gelten dabei immer:
Es geht **nie ein Bot verloren**, und der **World-Thread wird nie blockiert** (ADR-0024, ADR-0031).
Gebaut wurde in zwei Repos (Plattform und Core), betrieben mit Docker auf Linux. Von August bis Dezember
2026 entstanden rund 1 300 gemergte Core-PRs und 374 gemergte Plattform-PRs. Zum Schluss liefen live 540 Bots.

## Status

| Punkt | Stand |
|---|---|
| Projekt | **Freeze seit 09.12.2026** (keine neuen Läufe, Merges oder Builds); Projektende 24.12.2026 |
| Letzter Release | **v0.1** = Hauptzug 10, Manifest twow-repo#586; **live seit 10.12.2026** |
| Core-Stand v0.1 | twow-core, Tag `v0.1.0` (annotiert, 07.12.2026) auf Commit `fa4b1094` |
| Plattform-Stand v0.1 | twow-repo, Commit `e37139e6` (das Submodul `core/` zeigt auf `fa4b1094`) |
| Tag in twow-repo | `v0.1.0` (annotiert, 10.12.2026) auf `e37139e6`; GitHub-Release-Objekte gibt es in keinem Repo |
| Hotfix-Linie | `release/0.1.x` in twow-core, 4 Commits über dem Tag (0.1.1-Kandidat, nicht ausgerollt) |
| Server-Image v0.1 | in der GitHub Container Registry des Projekts, öffentlich per Digest abrufbar: `mangosd@sha256:3068191891263d8fa671a77e7d6238932b5f73352083a4bef00d3d7b6ffd2994` |
| Live-Deploy v0.1 | **10.12.2026 live, Smoke PASS.** Start 16:50 UTC; nach einem Honor-Neustart stabil: 540 Bots online, 1 197 Ticks/min im Mittel (Grenze ≥ 900), alle 127 Kartenkacheln geladen, Konfiguration per KEYPROOF belegt. Ein erster Versuch am 09.12. scheiterte an einem Portkonflikt mit einem anderen lokalen Server. |
| Weltdaten-Paket E1 (15 SQL-Dateien) | **Auf Live eingespielt am 10.12.2026, PASS** (Probelauf auf einer Live-Kopie mit geprüftem Rollback vorher ebenfalls PASS). |
| Live-Abnahme nach #586 F | Nicht durchgeführt: Die 24-h-Kriterien (0 verlorene Bots, Tick < 2000 ms, Abgaben, Desyncs, Startgebiet) wurden wegen des Projektendes nicht mehr ausgewertet. Belegt ist nur der Smoke. |
| Live-Daten | Live-Charaktere und Backups sind **privat archiviert** (DB-Dump vor und nach E1, Server-Image, Konfiguration ohne Secrets), nicht öffentlich |
| Nightly-Build | rot seit 07.11.2026: Boost 1.90 liefert keine `boost_system`-Config mehr (twow-repo#816) |
| Tracker (09.12.) | twow-repo: 223 offene Issues (p0: 2, p1: 30, p2: 66), 16 offene PRs. twow-core: 11 offene Issues, 24 offene PRs. |

Wichtig für Nachfolger: Auf `main` von **twow-core** liegt nach dem Tag schon Vorarbeit für v0.2
(Gildenmodell V2, Battleground-Füllung; alles mit Schalter 0). `main` von **twow-repo** war beim Freeze
identisch mit `e37139e6`. Als Anker deshalb immer den Commit nennen, nicht „main“.

## Ziel und Vision

Das Zielbild steht in **ADR-0031**. Es hat den Status „Proposed“, wurde aber durchgehend als Maßstab
verwendet. Die Prioritätsfrage bei jeder Entscheidung lautete: Bringt es uns diesem Ziel messbar näher?

- **Kernschleife:** organisches, selbst erarbeitetes Vorankommen. Bots questen, reisen, nutzen Berufe,
  stellen eigene Ausrüstung her, gehen mit dem Spieler in Dungeons und Raids, im Idealfall in seiner Gilde.
- **Funserver-Regeln:** feste Loot-Einheiten, verlässliche Rares, Bots spielen zuerst allein kompetent,
  Berufe sind Teil des Fortschritts.
- **Langfristiger Wunsch** (dritte Priorität): Bots antworten im Chat aus ihrem eigenen Charakterbogen.

**Messgrößen (ADR-0031, Entscheidungen D1–D4):**

| Messgröße | Grenze |
|---|---|
| Verlorene Bots | **0** (harte Grenze, Invariante 1) |
| Tick-Budget (D1) | max ≤ 3000 ms; Ziel p99 ≤ 1000 ms pro Tag |
| Leveln (D2) | Median-Level des Rosters steigt täglich; kein Bot ≥ 24 h online ohne XP |
| Schleifen (D3) | keine (≥ 10 Tode/h am selben Ort durch denselben Gegner, oder ≥ 5× „kein Ziel“ je Bot und Tag) |
| Quest-Abgaben | steigend, pro Tag und pro Bot-Stunde (gezählt aus der DB, nicht aus Bot-Logs) |
| Berufsskill | Anteil der Bots mit Beruf und Skill > 1 steigt |
| Ausrüstungs-Upgrades | werden berichtet; keine Ausrüstungs-Schleifen |
| Evidenz (D4) | tägliche CSV plus DB-Snapshot; ein fehlender Tag lässt das Urteil OPEN |

Für die Live-Abnahme von v0.1 galt zusätzlich: max. Tick < 2000 ms, Abgaben je Bot-Stunde nicht niedriger,
0 Transport-Desyncs und 0 Startgebiet-Hänger über 24 h.

**Invarianten (ADR-0024):** (1) Bots sind persistent und gehen nie verloren. (2) Upstream-Schemas werden
nur gelesen. (3) Migrationen gehen nur vorwärts, sind wiederholbar und tragen echte Inhalts-Hashes.
(4) Der Core läuft auch mit allen Features aus. (5) Keine Secrets, Binärdateien oder Clientdaten in Git.
(6) Im Zweifel geschlossen (fail closed).

## Was erreicht wurde

Kurzfassung nach Bereichen. „Gemergt“ heißt nicht automatisch „live wirksam“: Fast jeder Fix kam mit
einem Schalter auf 0 und wurde erst nach einer Abnahme auf 1 gestellt. Rund 208 Core-PRs sind solche
Default-0-Schalter, rund 32 wurden nach Abnahme auf 1 gestellt. Die vollständige Liste, getrennt nach
„live“, „aktiv ab v0.1“ und „Schalter aus“, steht in `docs/PROJECT-STATUS-v0.1.md`.

- **Bots und Roster:** festes, geordnetes GUID-Roster ohne automatischen Ersatz (ADR-0010/0011). Ausbau
  136 → 154 → 180 Bots live (je Fraktion 10 Tanks, 20 Heiler und 60 Schaden), zuletzt 540 Bots live
  (v0.1, 10.12.2026: 540 online).
  **Über die ganze Laufzeit ging kein Bot verloren.** Jeder Roster-Reset war reproduzierbar.
- **Wegfindung und Reisen:** Insel- und Transport-Wächter, Level-Wächter, Schiffsrouten, korrekte
  Flugrouten, Goblin-Flugmaschine, behobene vmap-ID-Kollisionen. Ab v0.1 (Standard 1, wirksam mit dem
  Deploy): Bots fallen nach einem Mapwechsel nicht mehr vom Schiff (MODELFIX, A/B: 0 von 101 gegen 10 von
  105 Abstürzen) und fliegen mit dem Spieler mit (FollowTaxi).
- **Questen:** Bots verlassen das Startgebiet. Es gibt Rettungs-Fixes für Starttäler und Questgeber.
  Veraltete Questziele werden gefiltert, Quests, die nur per Handwerk lösbar sind, übersprungen.
- **Planer (ADR-0041, Schritt A3):** Der neue Planer mit Supervisor und Arbiter ist gebaut. Sein Kern
  läuft über das Live-Profil; Kostenbremse und FixCohort kommen mit v0.1.
- **Kampf, Klassen, Talente:** viele Rotations-Fixes (unbekannte und nie mögliche Zauber, unerreichbare
  Ziele, Rast und Flucht), Premade-Talentpfade, Tank-Kits erst ab dem passenden Level.
- **Tod und Wiederbelebung:** keine gestrandeten Geister mehr, Wiederbelebung beim Geisterheiler mit voller
  Gesundheit, erneute Beschwörungsanfrage.
- **Berufe und Verbrauchsgüter:** Training ab Level 1, Tränke und Verbrauchsgüter richtig erkannt,
  Händlerkäufe. Zuteilung beim Start (GrantOnInit) ist gebaut, steht live aber bewusst auf 0.
- **Ausrüstung und Loot:** Wertetabelle v2 mit den Gewichten des Inhabers, bedarfsgerechter Raid-Loot
  (Tabelle v5), optionale Funserver-Loot-Regel.
- **Bot-Befehle und Addon:** nummerierte Gossip-Optionen, sichere Bot-Befehle für normale Spieler mit
  serverseitiger Rechteprüfung, Quest-Teilen mit Bots, vollständig gespeicherte Gruppen, BotMenu 1.9.
- **Stabilität und Threads:** viele Abstürze und Use-after-free-Fehler behoben. Thread-sicherer
  Teleport-Ack. Gruppen-Schreibvorgänge laufen über eine Op-Queue (Drain p99 ≤ 467 µs). Die Reihenfolge
  der Bot-Manager im Tick ist festgeschrieben. Regionen-Split der Kontinente.
- **Welt und Regeln:** Scarlet Citadel spielbar, Grim-Batol-Portal, Frostmane Hollow, Feiertags-Events aus
  (Jahrmarkt bleibt), Reiten in 4 Stufen gemergt, Zwerg-Schamane und Untoter Paladin als Bots.
- **Plattform und CI:** Trennung in zwei Repos, CTest, Linux-Compose-Laufzeit, Build einmal in der CI und
  danach nur befördern (Promote), schnelle Hotfix-Builds, Konfiguration als Code mit Provenienz-Test,
  Tick-Statistik.
- **Daten:** Migrationen mit Inhalts-Hashes statt „manual“, db-init-Fehler behoben, Client und Server auf
  einem Stand (Client-Patch v3), Werkzeuge für Pre- und Postdumps.

## Wo es noch hakt

Die wichtigsten offenen Probleme. Priorität und nächster Schritt je Issue stehen in der Langfassung.

1. **Live-Abnahme v0.1 fehlt:** v0.1 ist seit 10.12.2026 live (Smoke PASS, E1 PASS, Tag `v0.1.0` in
   beiden Repos). Die 24-h-Abnahme nach #586 F wurde nicht mehr ausgewertet; #586 bleibt deshalb offen.
2. **Nightly rot** (twow-repo#816, Boost 1.90) und **kein vollständiger Restore-Nachweis** für die
   Bot-Daten (twow-repo#38).
3. **Nie gemessen:** Die **7-Tage-Langzeitmessung** nach ADR-0031 wurde nie abgeschlossen, weil das
   Fenster bei jedem Roster-Schritt neu begann. Damit fehlt der zentrale Nachweis für das Projektziel.
4. **Quest-Stillstand ab Level 10** (twow-repo#601, #329, #581, #783, #786): Bots bleiben an Sperren hängen,
   nicht an fehlenden Quests. Teilweise behoben, die Messung (QFEAS-C) wurde nicht fertig.
5. **Dungeons mit reinen Bot-Gruppen funktionieren noch nicht belegt** (twow-repo#751, #752, #688):
   Die meisten Läufe scheitern an der Wiederbelebung. Fix A ist gemergt (Schalter 0), Fix B nur entworfen.
6. **Thread-Sicherheit** (twow-repo#560, #595, #600, #674, #698, #707, #710) und **Tick-Spitzen**
   (twow-repo#807: 989–1616 ms im Zellen-Update, Risiko für das Ziel max. < 2000 ms).
7. **Tod und Flucht:** 89–100 % der Fluchten enden tödlich, 25–37 % der Tode fallen in die ersten 60 s
   nach der Ankunft (twow-repo#607, #653, #277).
8. **Berufe:** Bots erreichen den Trainer zu selten. Kürschnern und Angeln funktionieren nicht
   (twow-repo#333, #471, #472).
9. **Schalter-Schuld:** rund 200 gemergte Schalter stehen auf 0, 138 Flip-Kandidaten sind in
   twow-repo#759 aufgelistet.
10. **Test-PC 2 instabil:** wiederholte Hardware-Fehler (Machine Check) auf einem CPU-Kern
    (twow-repo#775). Die Reset-Automatik dort ist gebaut, aber nicht abgenommen (twow-repo#671).

## Was die nächsten Ziele waren

- **v0.2** (twow-repo#813, nicht freigegeben): neue Rasse/Klasse-Paare für Bots und Spieler,
  Gildenmodell V2 (Bots in Gilden, Dungeon-Füllung nach Gilde), KI-Chat (Flüstern und Gruppe, Modell
  Haiku), Battleground-Füllung und Schurke als Tank (braucht ein Client-Update). Vorbereitete PRs mit
  HOLD: twow-core#1368, #1357, #1349, #802, #1124 und twow-repo#814.
- **Roadmap** (twow-repo#338): Release-Züge bis zu organischen Bots von Level 1 bis 60, danach Raids.
- **Skalierung:** über 180 Bots erst nach einer bestandenen 7-Tage-Messung; geplant war Welle 2 bis
  360 Bots. Weitere Pläne reichten bis 800 (twow-repo#518) und 1 200 (twow-repo#541).
- **Architektur:** Umsetzung von ADR-0041 zu Ende führen (Supervisor, Aktivitäts-Planer, Questbuch,
  Route, Kampfregel, Rettungsleiter, Gruppen/Dungeon). Jedes Modul ersetzt den Altpfad hinter einem eigenen
  Schalter.

**Empfohlene Reihenfolge bei einer Wiederaufnahme:**

1. Nightly grün machen (twow-repo#816).
2. Tag `v0.1.0` in twow-repo nachziehen und GitHub-Releases anlegen.
3. Backup und Restore nachweisen (twow-repo#38).
4. Eine ununterbrochene 7-Tage-Messung mit 180 Bots fahren.
5. Erst danach weitere Schalter umlegen und mit v0.2 beginnen.

## Repos und Aufbau

| Repo | Inhalt |
|---|---|
| **twow-repo** (dieses Repo) | Plattform: Submodul-Pin `core/` auf twow-core, eigene Module (`mod-bot-brain`, `mod-donation`, `mod-leech`, `mod-solo-dungeon`, `mod-worldbuff`), Dienste `bot-brain` (Go, externer Planer) und `llm-bridge`, `deploy/` (Docker, Compose, Helm), `config/` (Konfiguration als Code), `test/`, `ops/`, `docs/` (u. a. ADRs) und `runbooks/` (eingefrorene Evidenz) |
| **twow-core** | Fork des Upstream-Playerbots-Cores (CMaNGOS-Zero/VMaNGOS-Linie). Welt-Server `mangosd`, Anmelde-Server `realmd`, Weltdaten und -Migrationen, Module `mod-playerbots` (die Bots, inklusive BotMenu-Addon 1.9) und `mod-dungeon-clear`. Trägt den Tag `v0.1.0` und die Hotfix-Linie `release/0.1.x`. |
| **twow-client-addons** | Quellen des Client-Addons BotMenu mit Tags `BotMenu-v1.6` und `BotMenu-v1.8` sowie einer Hash-Prüfung in der CI |
| **InstanceJournal** | Client-Addon, im Projekt-Client installiert |
| **MissingCrafts** | weiteres öffentliches Repo des Projekts (in diesem Abschlussstand nicht ausgewertet) |

**Architektur in Kürze:**

- **Laufzeit:** `mangosd`, `realmd` und MariaDB 11.8 (ADR-0027) in Docker auf Linux/amd64 mit der
  Debian-trixie-Toolchain (ADR-0028). Windows/MSVC dient nur zur Diagnose.
- **Images:** werden einmal in der CI gebaut und dann nur befördert, nicht neu gebaut (ADR-0023).
- **Datenbanken:** Die Upstream-Schemas `tw_world`, `tw_char`, `tw_logon` und `tw_logs` behandelt das
  Projekt als nur lesbar. Eigene Daten liegen in eigenen Schemas (z. B. `cv_bots`).
- **Bots:** Ausführer ist die In-Process-Playerbot-Engine. Ziel ist ADR-0041: Module nach dem
  Strangler-Prinzip, jedes hinter eigenem Schalter (Standard 0), A/B-getestet mit einem Hebel pro Lauf.
- **Externes BotBrain:** (ADR-0039, Go-Dienst) plant seit 22.11.2026 keine Reisen mehr (twow-repo#754),
  in Test und Live ist es aus. Ersatz ist der Planer im Core.
- **Konfiguration:** als Code mit Provenienz (ADR-0038). Laufzeit-`.conf`-Dateien werden gerendert und
  nie von Hand bearbeitet.
- **Release-Muster:** Hauptzüge (z. B. 9, 10 = v0.1) tragen DB- und Client-Änderungen. Dazwischen kommen
  Hotfix-Züge ohne DB-Änderung über einen Release-Branch in twow-core (`release/<zug>.x`). Änderungen
  kommen meist als PR-Paar (Release-Branch + `main`).

## Weitermachen: Schnellstart

Das Repo allein ist **kein lauffähiger Server**. Es fehlen bewusst Clientdaten, Secrets und Live-Daten.
Diese Schritte führen zu einem eigenen Server auf dem Stand v0.1.

**1. Quellen holen**

```sh
git clone --recurse-submodules <url-von-twow-repo>
git -C twow-repo checkout e37139e6        # Plattform-Stand v0.1
git -C twow-repo submodule update --init  # core/ = twow-core fa4b1094 (Tag v0.1.0)
```

Für Hotfixes: twow-core `release/0.1.x`. Für Weiterentwicklung: `main` beider Repos.

**2. Bauen (maßgeblich: Linux/amd64, Debian trixie)**

- Der verbindliche Build ist in `.github/workflows/ci.yml`, `deploy/docker/Dockerfile.core`
  (Stufe `builder-base`) und `ops/ci/in-builder.sh` definiert. Am einfachsten baut man über die CI
  (GitHub Actions) oder lokal mit derselben Docker-Toolchain.
- Ein nativer Build läuft mit CMake und Ninja (Release, statische Module, Tests an).
  **Pflicht ist `-DALLOW_TURTLE_ADDONS=ON`.** Ohne die Option meldet der Client beim Betreten der Welt
  „interface corrupt“.
- Bekannt: Die Nightly mit clang bricht an Boost 1.90 ab (twow-repo#816). Der CI-Build des Freeze-Stands
  lief durch (Image per Promote-Lauf attestiert).

**3. Oder fertiges Image nutzen**

- Das v0.1-Image liegt öffentlich in der GitHub Container Registry des Projekts und ist per Digest
  abrufbar: `mangosd@sha256:3068191891263d8fa671a77e7d6238932b5f73352083a4bef00d3d7b6ffd2994`.
- `realmd` kommt aus demselben Image. Für einen spielbaren Server braucht man zusätzlich eine
  realmd-Datenbank in der Compose-Konfiguration.
- Der 0.1.1-Kandidat hat kein Registry-Image. Er muss über die CI aus `release/0.1.x` neu gebaut werden.

**4. Clientdaten extrahieren**

- Nötig sind `dbc`, `maps`, `vmaps` und `mmaps` aus einem Turtle-WoW-1.18.1-Client (Build 7272).
- Die Extraktoren (mapextractor, vmapextractor, vmap_assembler, MoveMapGen) baut man aus `core/tools/`.
  Die mmaps-Erzeugung dauert Stunden.
- Die Daten gehören nicht in Git (Invariante 5). Sie werden als Datenverzeichnis in den
  `mangosd`-Container eingebunden.
- Für den Client wird Client-Patch v3 gebraucht (twow-repo#409, #455). Die Patch-Dateien liegen nicht
  im Repo und müssen zum verwendeten Client passen.

**5. Konfiguration und Secrets selbst setzen**

- Eigene `deploy/compose/.env` mit DB-Zugangsdaten anlegen. Sie ist nicht im Repo und gehört nie ins Repo.
- Spielkonfiguration über `config/` (Profile, z. B. `funserver-test`) rendern lassen.
- Vor jedem Start prüfen, welche Schlüssel wirklich gelten: maßgeblich ist die gerenderte Konfiguration,
  Schlüssel für Schlüssel.
- Für einen Live-Zug mit dem Dungeon-Clear-Startfix (ab 0.1.1) müssen `DungeonClear.Gate.ActiveRunOnly = 0`
  und `AutoRun = 0` ausdrücklich gesetzt werden. `ProfessionTraining.GrantOnInit` bleibt live auf 0.

**6. Datenbank und Migrationen**

- Die Welt-DB entsteht aus `core/sql/base` und `core/sql/database_updates`.
- `make up` startet DB, Migrationen (db-init), `realmd` und `mangosd`. Weitere Ziele: `make smoke`,
  `make test`, `make down`.
- Migrationen gehen nur vorwärts und tragen Inhalts-Hashes im Ledger. Eingespielte Dateien bleiben
  byte-gleich.
- Weltdaten-Migrationen nur mit Guard, End-State-Prüfung, exaktem Rollback und einem Probelauf auf einer
  Wegwerf-DB. Vor jeder DDL ein geprüftes Backup (FG-036).

**7. Erst lesen, dann ändern**

1. diese Datei und `docs/PROJECT-STATUS-v0.1.md`
2. `AGENTS.md` (Arbeitsregeln für das Repo)
3. ADR-0024, ADR-0031 und ADR-0041 unter `docs/adr/`
4. `FOOTGUNS.md` (94 bekannte Fallen)
5. Manifest twow-repo#586, Roadmap twow-repo#338 und v0.2-Umfang twow-repo#813

Hinweis: Das README von twow-core ist teilweise veraltet. Es nennt noch „~1000 Bots“ und regelmäßige
Upstream-Merges (FG-004). Der Upstream-Fork, von dem twow-core stammt, wurde eingestellt.

## Arbeitsweise und Lehren

**Wie gearbeitet wurde.** Der Inhaber steuerte. Die Arbeit verteilten KI-gestützte Arbeitssitzungen
(„Chats“) nach Zuständigkeit: Leitstand (OB-00), Bot-Verhalten (OB-10), Bot-Befehle und Addon (OB-15),
Welt und Regeln (OB-20), Plattform und Betrieb (OB-30), Daten und Evidenz (OB-40), Recherche (OB-50),
Routine-Code und Tests (OB-60), dazu mehrere Fach-Sitzungen für Questen, Berufe, Wegfindung, Gruppen und
Rotationen. Merges liefen nur über eine einzige Merge-Spur bei grüner CI. Jeder Test und jedes
Live-Ereignis wurde vorher gebucht (Regel Ä18).

**Abnahmeweg eines Fixes.** Code mit Schalter 0 → eingefrorene PREREG (vorab festgelegte Messregel) →
Smoke → Crossover-Lauf (AB/BA in derselben Einheit) → RESULT → Default-1-PR-Paar → OK des Inhabers.
Details in der Langfassung.

**Die wichtigsten Lehren:**

1. **Erreichbarkeit vor Logik.** Bots scheitern an unerreichbaren Zielen, Transporten und Gelände, nicht
   an Entscheidungen. Schmale Filter und ein Gedächtnis für „unerreichbar“ bringen mehr als breite Pakete.
   „Stuck“ kommt fast immer aus dem Reisegraphen, nicht aus dem Navmesh.
2. **Schlüssel müssen nachweislich wirken.** Jeder Hebel braucht eine KEYPROOF-Zeile beim Start und einen
   Abgleich gegen die gerenderte Konfiguration. Ein Hook vor der Skript-Registrierung hat den Dungeon-Pfad
   wochenlang stillgelegt, ohne dass es jemand merkte.
3. **Nur Crossover entscheidet.** Todesraten streuen stark. Paralleles A/B im selben Realm war zu schwach
   und lieferte Fehlurteile, weil sich Gruppen mischen (FG-094). Tode pro XP oder pro Kampf messen, nicht
   pro Stunde. Quest-Abgaben aus der DB zählen (FG-092).
4. **Der Messaufbau kostet mehr Läufe als der Code.** Mitlast, falsches Roster, verschobene Fenster und
   fehlende Readout-Zeilen machten viele Läufe ungültig. Buchung, Messvertrag und NODATA-Wächter helfen.
5. **Threads:** nichts Schweres auf den World-Thread, fremde Map-Threads nie direkt anfassen,
   Schreibvorgänge über eine Op-Queue einreihen.
6. **Turtle ist nicht Vanilla/TBC.** Vor jedem Fix die Spell- und Questdaten der Turtle-Welt per
   DB-Abfrage prüfen. Der Basis-Dump hat Lücken.
7. **Abnahme war der Engpass, nicht der Code.** Ohne feste Testfenster und kurze Freigabewege stapelten
   sich ungetestete Schalter. Ausführer (z. B. Reset-Jobs) müssen stehen, bevor man Kapazität einplant.
8. **Prozess mit Augenmaß.** Die strengen Regeln machten Ergebnisse belastbar, kosteten aber oft mehr
   Zeit als die Messung selbst. Bewährt hätten sich Standard-Vorlagen und fertige Werkzeuge für PREREGs.

## Weiterlesen

- **[`docs/PROJECT-STATUS-v0.1.md`](docs/PROJECT-STATUS-v0.1.md)**: vollständige Liste des Erreichten
  (live, aktiv ab v0.1, Schalter aus), alle offenen Punkte nach Bereich mit Priorität und nächstem
  Schritt, ADR-Tabelle, Messmethoden, Lehren aus allen Chats, bekannte Fallen und alles, was nicht mehr
  umgesetzt wurde.
- `docs/adr/`: Architekturentscheidungen.
- `FOOTGUNS.md` und `OPEN-THREADS.md`: Fallen und offene Fäden. OPEN-THREADS ist seit Herbst 2026 nicht
  mehr gepflegt.
- GitHub-Issues: twow-repo#586 (v0.1), twow-repo#813 (v0.2), twow-repo#338 (Roadmap), twow-repo#759
  (Default-0-Schalter).
