---
id: WS10-PORTABLE-TOKENIZER-001
title: Replace non-portable PlayerBots strtok_r tokenizer
workstream: WS-10
priority: p1
existing_ot: none
source: runbooks/workstreams/WS-10-ssc-analyse-entwicklung/ws10-dungeon-clear-msvc-baseline-recovery-01-20260901-193018
superseded_by: none
body: |
  Replace the non-portable `strtok_r` use in
  `modules/mod-playerbots/src/playerbot/Helpers.cpp` with a thread-safe,
  standard-C++ tokenizer that preserves the existing delimiter-set and
  non-empty-token semantics.

  Verify empty, leading, repeated, trailing, mixed-delimiter and UTF-8 byte
  inputs, preserve existing destination entries, and exercise concurrent
  calls repeatedly. Build `mod_mod_playerbots` with MSVC Release and verify
  the fix in the cross-repository combined gate.
---
id: WS50-MYSQL-PUBLIC-HEADER-001
title: Export MySQL includes through the Core public header interface
workstream: WS-50
priority: p1
existing_ot: none
source: runbooks/workstreams/WS-10-ssc-analyse-entwicklung/ws10-dungeon-clear-msvc-baseline-recovery-01-20260901-193018
superseded_by: none
body: |
  Make the Core target that publishes `QueryResultMysql.h` expose the MySQL
  include directory as a target usage requirement. External Core-header
  consumers must receive `mysql.h` transitively through their real target
  dependencies, without global include paths or per-module workarounds.

  Prove the current failure through the generated target graph, preserve the
  existing FindMySQL/Linux contract and dynamic-module configurability, then
  build Core `shared` and `game` plus the affected static module consumers in
  the cross-repository combined gate.
