# OPS-007 phase-A ordering and deadlock reproduction

## Result

`OPS007_PHASE_A_RESULT=PASS`

The current PlayerBot event-write mechanism was reproduced against a fresh,
isolated MariaDB 11.4.10 instance on `127.0.0.1:33307`. The production port
`3307`, production databases, Worldserver, and Realmserver were not used.

This phase is diagnostic only. It does not implement an atomic write, a unique
constraint, a `cv_bots` copy, or any other REF-018 change.

## Source contract inspected

- `RandomPlayerbotMgr::SetEventValue` submits an unconditional `DELETE` and,
  for nonzero values, a separate `INSERT` through `CharacterDatabase.PExecute`
  (`modules/mod-playerbots/src/playerbot/RandomPlayerbotMgr.cpp:3800-3818`).
- Without an active transaction, `Database::Execute` creates one independent
  `SqlPlainRequest` and places it on the shared delay queue
  (`src/shared/Database/Database.cpp:393-421`).
- Every `SqlDelayThread` drains that same shared queue before its private
  serial queue (`src/shared/Database/SqlDelayThread.cpp:92-112`).
- Serial routing exists only for operations with a nonzero serial ID
  (`src/shared/Database/Database.cpp:625-638`). The current event requests do
  not use it.
- The shipped Worldserver configuration selects four character-database
  workers (`src/mangosd/mangosd.conf.dist.in:79`).

The result is a submission-order relationship only. There is no transaction,
same-worker, same-connection, execution-order, or completion-order guarantee
between the two statements.

## Deterministic ordering reproduction

The test used the real `Database` shared queue with four `SqlDelayThread`
workers. It submitted the exact current-path statements in `DELETE`, then
`INSERT` order. A test-only gate paused the worker after it claimed the
`DELETE`, without changing either SQL statement. Another worker completed the
`INSERT`; the first worker then executed the earlier `DELETE`.

| Operation | Worker thread | Connection ID | Execute order | Finish order | Autocommit before/after | In transaction before/after |
| --- | ---: | ---: | ---: | ---: | --- | --- |
| `INSERT` | 44984 | 9 | 1 | 1 | 1 / 1 | 0 / 0 |
| `DELETE` | 57460 | 10 | 2 | 2 | 1 / 1 | 0 / 0 |

The final row count for the nonzero event was zero. This proves that the
existing two-operation path can persist a state that contradicts the caller's
last nonzero request when workers execute the pair out of order.

## Contention reproduction

The bounded contention run submitted 4,000 current-path pairs (8,000 exact
`DELETE`/`INSERT` operations) for 32 event keys through four workers.

- All 8,000 operations reached completion handling.
- Worker connection IDs were 9, 10, 11, and 12.
- MariaDB's `Innodb_deadlocks` counter increased from 0 to 1.
- Exactly one operation failed with MariaDB error 1213.
- The failed statement was an exact current-path `DELETE`.
- The complete `innodb_print_all_deadlocks` output is preserved in
  `mariadb-server.stderr.log`.

The deadlock report records:

- transaction 8163 / connection 12 deleting bot 910017;
- transaction 8160 / connection 11 deleting bot 910016;
- 1,761 and 1,753 row locks respectively;
- a wait involving the single-column `owner` index and the primary index;
- rollback of transaction 8163; and
- the client-visible error 1213 for the other concurrent `DELETE`.

The fixture included the current non-unique composite
`idx_owner_bot_event(owner,bot,event)` index. MariaDB nevertheless selected the
single-column `owner` index for the recorded delete path under the generated
duplicate-heavy contention state. Therefore the historical migration's
non-unique index is not, by itself, proof of a point lookup or deadlock
elimination.

## Bounded conclusion

An actual 1213 deadlock and independent worker reordering are both reproduced.
This establishes that the current split async write mechanism is capable of
the same error class observed by OPS-007. It does not establish that the
historical production incident had an identical lock graph; the historical
evidence lacks the original full InnoDB deadlock report and connection map.

The evidence supports proceeding to the separately reviewed atomic-write work
in REF-018, but this phase does not authorize or implement that work.

## Identity and safety

- Source basis: `a82415e7e21143a75e7527f9b4767dec9e156375`
- Test executable SHA-256:
  `0A9DAEE3EF1FB60C6D7DE65509ED539804D82D09AE8C5CAE0AE1B237EF55E6E7`
- MariaDB executable SHA-256:
  `FF99D2F64CC6E236BAA4257A905F27B15683DC2F4B52C003E4859D56558DFDC7`
- Test exit code: 0
- Controlled MariaDB shutdown: PASS
- Remaining MariaDB/Worldserver/Realmserver processes: 0
- Remaining listener on port 33307: 0
- Production port 3307 accessed: NO
- Schema or migration changes outside the disposable database: NO

The preceding harness-hardening attempts each stopped before the test binary
ran. They exposed, in order, Windows CLI TLS defaults, a PowerShell 5.1 scalar
`.Count` case, restricted `Get-NetTCPConnection`, and localized `netstat`
state text. Their distinct evidence directories were preserved. Only the
`20260901T164015Z` run reached the ordering and contention tests.

`ISSUE_119_IMPLEMENTATION_PERFORMED=NO`

`ISSUE_34_IMPLEMENTATION_PERFORMED=NO`

`NEXT_TASK_AUTHORIZED=NO`
