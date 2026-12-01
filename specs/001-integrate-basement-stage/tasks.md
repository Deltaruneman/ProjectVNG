---
description: "Reviewable tasks for continuous B1/B2 integration in existing Prototype 1"
---

# Tasks: Continuous B1/B2 Basement Stage Integration

**Input**: Approved spec.md, plan.md, research.md, data-model.md,
contracts/stage-progress.md, quickstart.md, and constitution v1.0.0.
**Branch**: `basement-split-floors` | **Created**: 2026-11-05
**Status**: T001-T009 complete; T010 partial (prior headless checks passed; Lam reports
testing basement_b1, basement_b2 and basement_full with no major issues observed;
detailed acceptance checks remain unverified). T011 partial, Quan sign-off pending.
T012 complete under Lam's explicit slice authorization/review decision; no Quan/Bao agreement
claimed. T014-T021 implemented and independently checked; T013 partial (current-slice suites
pass; N86 combat-room waves are source-updated but runtime-unverified; Spawn Room has no waves). T025/T026 partial: isolated runtime checks pass but
visual/HUD issue BUG-003 and manual checks remain; Lam reports successful manual activation.
T034 baseline measurements partial; BUG-004 reproduced/open. Later ceiling/parkour
construction, the separate T022-T024 checkpoint/reset handshake, and actual wave playtesting
remain NOT RUN. N86 records the new Level 1 encounter slice separately. See validation.md.
**Sprint**: Nov 4-7 map scope; final build deadline 2026-12-15.

## Format: `[ID] [P?] [Story] Description`

Each task gives candidate files, owner/reviewer, dependencies, acceptance criteria (AC),
and verification (V). Paths are repository-relative. Proposed filenames/APIs are not existing
implementations. [P] permits different-file work after listed prerequisites, not automatic agents.

## Path Conventions and Ownership

Use existing levels/, scripts/, scenes/, ui/, tests/, assets/ structures. Lam implements
map integration with Quan's collaborative review. Shared manager/input/save work requires an
identified maintainer/reviewer before editing. Bao's player systems and Duy's enemy/wave
systems are outside Lam's implementation tasks. Coordination requests are not assigned
teammate commitments. Reuse assets; preserve all existing changes, docs and tracked caches.
No generators, unrelated libraries/art, branch changes, commits, pushes or automatic implement.

## Independent Result Semantics

Record each check as PASSED, FAILED, BLOCKED, or NOT RUN with evidence/reason. PASSED requires
execution meeting criteria; FAILED requires an observed violation. BLOCKED means that check's
own dependency/policy prevents execution or interpretation; NOT RUN means no attempt.
Separate structural, isolated scene, interaction, valid/legacy recovery, old-B3 recovery,
actual-wave and subsequent-map results. An unrelated blocked B3 fixture cannot invalidate
structural passes or fail that suite's exit status. Real structural failures still fail it.
Whole-feature acceptance stays incomplete while required checks remain blocked/failed/unrun.
This separation refines earlier quickstart combined-run wording; no all-pass aggregate may
hide blocked checks. Static findings, hypotheses and runtime observations remain distinct.

## Phase 1: Setup — existing-project review only

No new-project initialization, branches, dependency installation or generic scaffolding.

- [X] T001 Record the working-tree baseline in `specs/001-integrate-basement-stage/validation.md`, including hashes of `levels/level_1/basement_b3.tscn` and existing modified files.
  - Owner/reviewer: Lam / Quan. Dependencies: none.
  - AC: preserve current project.godot, KKD_library.tres, uid_cache.bin and all docs; identify pre-existing changes without cleanup.
  - V: structural Git status/diff/hashes; no gameplay launch.

- [X] T002 Record first-group scope/review boundaries in `specs/001-integrate-basement-stage/validation.md` against `plan.md`, `spec.md` and `contracts/stage-progress.md`.
  - Owner/reviewer: Lam / Quan. Dependencies: T001.
  - AC: confirm allowed scene-foundation scope and protected systems. Do not require old-B3 policy or Duy interfaces for independent scene preparation.
  - V: document review against FR-001-006/010/011/013/014; no tests.

## Phase 2: Foundational — safe validation prerequisite only

This phase gates launches, not static scene preparation after T002.

- [X] T003 Establish isolated validation conditions in `specs/001-integrate-basement-stage/validation.md`, following `quickstart.md` and inspecting `scripts/autoload/save_system.gd` read-only.
  - Owner/reviewer: Lam / Quan. Dependencies: T001-T002.
  - AC: locate compatible installed Godot/build and verify test-only state/path isolation before writes or saved continuation. No production startup/save changes, real-save deletion, F9 or compatibility blanket reset.
  - V: inspect harness lifecycle/isolation; unavailable engine blocks launch-dependent checks only. Do not run gameplay during task generation.

## Phase 3: US1 — Scene Foundation (P1)

### FIRST IMPLEMENTATION GROUP — T004-T011 ONLY

**Goal/MVP slice**: correctly named Stage retaining B1/B2/Hidden, excluding integrated
B3/GroundExit, valid references and terminal containment only where necessary.
**Allowed implementation paths**: levels/level_1/basement_full.tscn,
proposed tests/basement_integration_check.gd, and evidence in this feature's validation.md.
**Excluded changes**: startup/main scene, input, checkpoints/spawn repositioning, saves,
enemy/wave systems, player systems, ceiling repairs, completion gates and final/completed
parkour. Scripts/resources/separate B3 are read-only references. No project.godot/cache edits.
**Independent test**: structural suite and isolated no-save F6 smoke. No F5, death/recovery,
checkpoint or real-wave acceptance here. Later route obstruction is reported, not fixed here.

- [X] T004 [P] [US1] Define scene-only checks in proposed `tests/basement_integration_check.gd` for `levels/level_1/basement_full.tscn` before scene edits.
  - Owner/reviewer: Lam / Quan. Dependencies: T002; T003 before runtime.
  - AC: assert Stage/inheritance, direct singleton nodes, retained floors/Hidden, absent B3/GroundExit, valid resources/NodePaths/non-null obstacles, unchanged separate B3. No checkpoint/startup/recovery fixtures.
  - V: review expected current failures; later isolated structural execution. Missing engine is BLOCKED, not a fabricated failure/pass. Preserve historical test scripts.

- [X] T005 [P] [US1] Rename root Basement to Stage in `levels/level_1/basement_full.tscn` only.
  - Owner/reviewer: Lam / Quan. Dependencies: T002.
  - AC: retain Stage subclass and direct Player/CameraRig/Hud/Bullets/Spawn/transforms/resources; satisfy Node3DFactory ancestry without nested Stage roots.
  - V: structural root/path diff; runtime factory/singletons in T010. No spawn repositioning.

- [X] T006 [US1] Remove integrated B3/GroundExit from `levels/level_1/basement_full.tscn`, preserving `levels/level_1/basement_b3.tscn` unchanged.
  - Owner/reviewer: Lam / Quan. Dependencies: T005.
  - AC: retain B1/B2/B1_5/HiddenGate_B1_5/parkour content; remove only orphaned dependencies. No standalone active Stage composition or future-B3 door edits.
  - V: scoped scene/resource diff and separate-B3 hash; T009 assertions.

- [X] T007 [US1] Repair null Pathfinder obstacles and verify retained references in `levels/level_1/basement_full.tscn`.
  - Owner/reviewer: Lam / Quan. Dependencies: T006.
  - AC: remove null B1/B1_5 obstacle entries; resolve relative paths before repairs. Preserve Hidden geometry/wall/collision/behavior/connections; document necessary reference repairs. Inspect nested B1 map coverage, without shared Pathfinder/enemy rewrite.
  - V: structural node/resource/cell comparison and path resolution; navigation smoke T010. Report coverage defects rather than broadening scope.

- [X] T008 [US1] Inspect exposed terminal edge and add B2/SprintBoundary only where necessary in `levels/level_1/basement_full.tscn`.
  - Owner/reviewer: Lam / Quan. Dependencies: T006-T007.
  - AC: smallest local StaticBody3D/CollisionShape3D/existing-resource containment; no Door/load target, damage, hazard, completion gate, ceiling or parkour tuning. If existing containment suffices, document evidence without unnecessary edits.
  - V: structural collider/resource diff; T010 Godot containment with current abilities. Hidden/shared libraries unchanged.

- [X] T009 [US1] Execute focused structural checks in `tests/basement_integration_check.gd`, recording `specs/001-integrate-basement-stage/validation.md`.
  - Owner/reviewer: Lam / Quan. Dependencies: T004-T008; T003 for engine checks.
  - AC: per-assertion reference/singleton/Hidden/B3 preservation results; no old-B3 fixture in this suite and no dependency on its policy.
  - V: static checks and isolated headless scene checks when available; separately report PASSED/FAILED/BLOCKED/NOT RUN. Headless results are not playtests.

- [ ] T010 [US1] Perform isolated no-save F6 Godot validation of `levels/level_1/basement_full.tscn`, recording `specs/001-integrate-basement-stage/validation.md`.
  - Resume evidence (2026-11-05): Lam reports reviewing expected scene changes and testing basement_b1, basement_b2 and basement_full with no major issues observed. These are Lam's observations, not per-case acceptance; detailed camera/movement/factory/navigation/containment checks remain unverified. Prior headless passes retained.
  - Owner/reviewer: Lam / Quan. Dependencies: T003, T009 applicable structural failures resolved.
  - AC: scene load, one Player/CameraRig/Hud/registration, camera/visibility, existing factory/navigation smoke, terminal containment; no new load/spawn/navigation errors in exercised scope. No F5, deaths, checkpoints or wave implementation.
  - V: Godot build/steps/results. Record pre-existing/regression/unknown route blockers separately; blocked traversal does not authorize player/ceiling/parkour edits here.

- [ ] T011 [US1] Review first-group diff and evidence in `specs/001-integrate-basement-stage/validation.md`, then stop at the group boundary.
  - Resume evidence (2026-11-05): partial handoff updated with Lam's observations and existing preservation evidence. No Quan review/sign-off supplied; user authorizes the next bounded slice subject to documented shared-file agreement.
  - Owner/reviewer: Lam / Quan. Dependencies: T005-T010 attempted with honest statuses.
  - AC: only allowed files changed; preserved separate B3/Hidden/libraries/caches/pre-existing work. Independent structural passes survive unrelated blocked checks. No full-feature/US1 completion claim from this partial foundation.
  - V: Git diff/hashes, result ledger and reviewer sign-off or explicit blockers; no automatic continuation to T012.

## Phase 4: US2 — B1/B2 Spawns and Checkpoints (P1)

**Goal**: nearby-F interaction, forward-only progress, narrow legacy compatibility and supported
startup/recovery. Independent interaction/valid fixtures do not depend on old-B3 policy;
actual rounds require coordinated interfaces. This phase is outside the first group.

### Shared review and focused test preparation

Current slice review decision supersedes older missing-reviewer/task-specific gates:
Lam explicitly authorizes and will review T012-T021 shared-file changes. No Quan/Bao
agreement or completed teammate code review is implied. Constitution I still protects
their owned systems, which are unchanged. See current authorization/evidence in validation.md.

- [X] T012 [US2] Identify shared manager/input/save reviewer and boundaries in `specs/001-integrate-basement-stage/validation.md` for `project.godot` and `scripts/autoload/game_manager.gd`.
  - Current evidence: Lam is named reviewer and explicitly authorizes this bounded phase; earlier BLOCKED disposition below is historical. No protected owner-system edits required.
  - Resume disposition (2026-11-05): attempted/BLOCKED. No named shared maintainer or actual shared-reviewer/Quan/Bao agreement recorded. Exact proposed boundary and outstanding decision recorded in validation.md; no dependent edits begun.
  - Owner/reviewer: Lam coordinates / Quan and named shared maintainer; Bao input-impact review. Dependencies: T011 handoff.
  - AC: actual reviewer agreement before shared edits; no inferred ownership or authorization to modify protected systems. Old-B3 policy not needed for independent review.
  - V: documented file-impact review; shared edits BLOCKED until reviewer identified.

- [ ] T013 [P] [US2] Prepare independent suites in proposed `tests/basement_checkpoint_check.gd` from `data-model.md` and `contracts/stage-progress.md`.
  - Current evidence: partial; fixture/interaction/recovery suites implemented and executed in disposable copy. 55 fixture checks, 24 headless interaction checks (26 with captures), 55 damage/dead-state recovery checks pass. Old-B3 recovery remains separately BLOCKED; real-wave coverage waits for T022-T024 and was not implemented.
  - Owner/reviewer: Lam / Quan/shared reviewer. Dependencies: T012; T003 before runtime.
  - AC: separate interaction/rank, supported recovery, legacy B1/B2, old-B3 refusal/recovery and real-wave results; sentinel unrelated fields. Verify "b1_start -> b1/1, b2_start -> b2/2; not trusted from arbitrary saved rank" and "B2 -> B1 is rejected without saving or success feedback."
  - V: review before implementation; no real-save writes or invented fallback; blocked old-B3 recovery cannot fail independent suites.

- [X] T014 [P] [US2] Add narrow basement checkpoint acceptance/rank boundary in `scripts/autoload/game_manager.gd`.
  - Current evidence: identity/rank, UID idempotence, lower/foreign/duplicate/wrong-owner rejection, no-save rejection and stock-setter bypass/unrelated-stage fixtures pass.
  - Owner/reviewer: Lam within agreed boundary / shared reviewer/Quan. Dependencies: T012.
  - AC: canonical stage/declared IDs; "b1_start -> b1/1, b2_start -> b2/2; not trusted from arbitrary saved rank"; "B2 -> B1 is rejected without saving or success feedback." Foreign requests rejected, same-current idempotent; unrelated stages unchanged.
  - V: T013 identity/rank fixtures. Proposed request API is not existing until implemented/verified; no player/enemy changes.

### Local checkpoint placement and interaction

- [X] T015 [US2] Create proposed `levels/objects/checkpoint/basement_checkpoint.tscn` and `levels/objects/checkpoint/basement_checkpoint.gd` using existing visuals and InteractiveArea3D.
  - Current evidence: local variant implemented; real input dispatch/physics overlap, acceptance-only exact feedback/tint and no-arrival behavior pass; rendered captures inspected. T025 whole visual/HUD acceptance remains partial.
  - Owner/reviewer: Lam / Quan; Bao input consultation. Dependencies: T014.
  - AC: local variant replaces stock auto-contact behavior; reuses helm/detector/Spawn. Nearby F prompt, eligible request, then local tint and exact "Checkpoint activated." Label3D only after acceptance. Guard dead/dialogue eligibility locally; no Player API/second HUD/final art.
  - V: structural no-auto-activation connection review, T013 fixtures, T025 playtests. Do not trust helper's absent can_interact assumption.

- [X] T016 [US2] Establish B1 default placement and B1/B2 checkpoint instances in `levels/level_1/basement_full.tscn`.
  - Current evidence: Stage ownership/group/unique IDs verified; B1 default/B1 Spawn (-3,1.2,14), B2 Spawn (49,7.2,5). Downward physics rays, capsule settling, startup/death placement and camera snap pass in copied scene.
  - Owner/reviewer: Lam / Quan. Dependencies: T015, T011.
  - AC: reconcile root Player/Spawn on supported B1 surface; b1_start/b2_start "unique in active Stage"; owner "Active Stage, not an inherited visual's foreign floor root." Supported child Spawn/group; validate transforms instead of blindly copying split coordinates. No B3 checkpoint.
  - V: structural ownership/IDs/transforms; Godot support/camera T025-T026. Player scripts/colliders unchanged.

- [X] T017 [US2] Add only missing interact-to-physical-F binding in `project.godot`.
  - Current evidence: one physical-F mapping added; existing plugin/input edits retained. Real F dispatch, echo/repeated F, synthetic dialogue/dead and overlapping-checkpoint cases pass; other live dialogue/interactable cases remain manual T025 checks.
  - Owner/reviewer: Lam within approved shared scope / shared reviewer/Bao input review. Dependencies: T012, T015.
  - AC: one interact/F mapping; preserve other input/plugin edits; main-scene change only in T021. No remapping of approved F or other player actions.
  - V: input-map diff and T025 repeated-F/dialogue/overlap playtests; static no-direct-conflict finding is not runtime proof.

### Save and recovery integration — separate result lanes

- [X] T018 [US2] Preserve unrelated loaded payload at `scripts/autoload/game_manager.gd` save boundary, reusing `scripts/autoload/save_system.gd` unchanged.
  - Current evidence: nested sentinel, unknown fields and unrelated/earned flags survive synthetic activation and compatibility round trips; serializer/version unchanged. BUG-001 recorded as fixed in scope.
  - Owner/reviewer: Lam within approved scope / shared reviewer/Quan. Dependencies: T014, T013.
  - AC: merge owned fields/flags, retain unknown top-level values/unrelated flags; keep version 1/serializer. "Do not serialize enemy health, partial-wave indices/counts, or individual enemies."
  - V: sentinel-field round-trip fixtures/diff; no save rewrite, version bump, deletion or blanket reset.

- [X] T019 [US2] Add explicit narrow legacy B1/B2 checkpoint reset in `scripts/autoload/game_manager.gd`.
  - Current evidence: four exact path/UID plus known-ID pairs reset only the checkpoint pair; valid continuous IDs retained, wrong-ID/lookalike/missing/B3 negatives not reset. Synthetic main-scene launches restore legacy B1/B2 at B1 default.
  - Owner/reviewer: Lam within approved scope / shared reviewer/Quan. Dependencies: T018.
  - AC: exact research R4 standalone paths/UIDs; only old test checkpoint pair -> continuous B1/default empty ID. "Do not apply substring/basename matching or reset valid continuous-stage B1/B2 IDs." Preserve unrelated data/clears/unlocks. B3/unknown references excluded.
  - V: path/UID positives and valid-new/sentinel negatives in T013. Old-B3 recovery policy is not a dependency for this classifier.

- [X] T020 [US2] Add B3 load refusal at existing boundary in `scripts/autoload/game_manager.gd`.
  - Current evidence: direct path/UID, startup and respawn callers refuse with zero B3 loads and preserved state/file; no success/fallback continuation registration. BUG-002 refusal fixed; T027 recovery policy remains BLOCKED, not a pass.
  - Owner/reviewer: Lam within approved scope / shared reviewer/Quan. Dependencies: T012, T013.
  - AC: reject known B3 path/UID before load-state mutation; cover startup/death/interaction callers. Preserve save/data; no fallback, remap, deletion or new user policy; unrelated supported flows intact.
  - V: refusal/unchanged-data fixtures independent of recovery; zero-load check PASSED/FAILED, recovery outcome separately BLOCKED in T027.

- [X] T021 [US2] Align supported startup/recovery in `project.godot` and `scripts/autoload/game_manager.gd` to continuous stage.
  - Current evidence: main scene/FIRST_STAGE agree; actual main-scene launches with synthetic no-save/B1/B2/legacy fixtures and six independent damage/dead-state recovery cases pass placement/camera/health checks. T026 visual/manual acceptance remains partial (BUG-003); no actual-wave reset claim.
  - Owner/reviewer: Lam within approved scope / shared reviewer/Quan. Dependencies: T016-T020; serialize shared edits.
  - AC: main scene/FIRST_STAGE agree; no-save/B1/B2/approved legacy restore correct spawn, preserve deferred loading/health/camera behavior. No implicit old-B3-to-default redirect.
  - V: structural path/UID and supported F5/respawn checks T026. B3-specific recovery remains T027; its blocked fixture does not invalidate supported results.

### Coordination dependencies and actual round-state integration

- [ ] T022 [US2] Record proposed completion/reset/persistence handshake and review status in `specs/001-integrate-basement-stage/contracts/stage-progress.md` and `validation.md`.
  - Owner/reviewer: Lam coordinates / Quan, Duy for interface agreement, shared reviewer. Dependencies: T012; independent of checkpoint implementation.
  - AC: distinguish existing flags/EnemyZone timer from proposed completion/restore/restart/readiness APIs. Agree pre-child-spawn initialization, durable keys and once-only reset. Missing agreement/provider is BLOCKED, not an existing API or teammate commitment.
  - V: joint contract record; no edits to Duy's producer files, wave counts/composition/defeat definitions or enemy behavior.

- [ ] T023 [US2] Add map-side proposed `levels/level_1/basement_progress_bridge.gd`, its Stage child in `levels/level_1/basement_full.tscn`, and narrow `scripts/autoload/game_manager.gd` flag adaptation.
  - Owner/reviewer: Lam consumer only / Quan, Duy interface review, shared reviewer. Dependencies: T018, T022 agreed interface; provider availability before production connection; scene edits after T016.
  - AC: genuine b1/b2 notifications; restore clears/unlocks before provider starts; approved unfinished-round reset once. "B1 clear and parkour unlocked advance together and remain true across death/restart." Key/API names stay proposed until agreed. No alive_count-clear inference, timer suppression, wave manager or producer edits.
  - V: explicitly synthetic adapter fixtures may pass independently; actual lifecycle T028 waits for provider. No dummy production wave implementation.

- [ ] T024 [US2] Extend `tests/basement_checkpoint_check.gd` with durable-state/reset-request checks, recording `specs/001-integrate-basement-stage/validation.md`.
  - Owner/reviewer: Lam / Quan, Duy contract review, shared reviewer. Dependencies: T013, T023 agreed consumer implementation; real provider unnecessary for isolated fixtures.
  - AC: approved death/restart matrix, persistent clears/unlocks, once-only requests, no saved enemy health/partial waves. Test doubles never prove genuine gameplay completion.
  - V: fixture PASSED/FAILED separate from provider-dependent BLOCKED checks; no enemy/wave logic in adapter tests.

- [ ] T025 [US2] Playtest nearby-F interaction in `levels/level_1/basement_full.tscn`, recording `specs/001-integrate-basement-stage/validation.md`.
  - Commit handoff observation: Lam reports successful manual checkpoint activation. Floor-specific steps/build/isolation details were not supplied; this does not establish recovery/HUD acceptance or close BUG-003. Task remains partial/unchecked.
  - Current evidence: partial; automated isolated headless and rendered input/physics playtests pass, captures inspected. BUG-003 flags missing rendered B2 health bar; human-controlled approach/camera/real dialogue/other-interactable overlap checks remain unverified.
  - Owner/reviewer: Lam / Quan; Bao consulted for input/player issues. Dependencies: T003, T014-T017 and applicable structural checks.
  - AC: supported ownership/spawn, prompt/F/tint/exact message; no arrival activation; B1 cannot replace B2. Repeated F/overlap/dialogue/dead cases cause no unintended action; one HUD.
  - V: isolated Godot interaction/camera evidence. No real-wave provider or B3 policy prerequisite for this lane; report limitations independently.

- [ ] T026 [US2] Validate supported no-save/B1/B2/legacy continuation/recovery using `tests/basement_checkpoint_check.gd` and Godot, recording `specs/001-integrate-basement-stage/validation.md`.
  - Current evidence: partial; supported fixtures, actual main-scene process launches and damage/dead-state reloads pass. Rendered B2 player/marker/support captured but health bar absent (BUG-003); manual visual recovery checks remain pending. Separate T027/T028 are not passed.
  - Owner/reviewer: Lam / Quan/shared reviewer. Dependencies: T003, T016-T021.
  - AC: F5/death/restart use correct continuous-stage location; valid checkpoints/unrelated data preserved; legacy reset narrow. Stage/location success does not claim wave resets or old-B3 recovery.
  - V: isolated supported fixture suites and Godot respawn/camera; separate PASSED/FAILED/BLOCKED results from T027/T028.

- [ ] T027 [US2] Validate old-B3-save recovery only after explicit user policy is recorded in `specs/001-integrate-basement-stage/validation.md`, using `tests/basement_checkpoint_check.gd` and `scripts/autoload/game_manager.gd` as scoped candidates.
  - Owner/reviewer: Lam records/validates / user decides policy, shared reviewer/Quan. Dependencies: policy NOT YET PROVIDED, T020, separately reviewed policy-sized change if needed.
  - AC: currently BLOCKED; preserve/report valid B3-save conflict. Choose no fallback/reset/migration now. Once approved, verify only that policy with zero B3 loads; unknown out-of-set cases need separate decisions.
  - V: isolated old-B3 lane; missing policy is BLOCKED, not a structural failure. No edge from this task to independent scene, valid-fixture or geometry completion.

- [ ] T028 [US2] Verify actual approved death/reset/persistence in `levels/level_1/basement_full.tscn`, recording `specs/001-integrate-basement-stage/validation.md`.
  - Owner/reviewer: Lam map validation / Quan and Duy interface review, not producer assignment. Dependencies: T022 agreed/available provider, T023-T026.
  - AC: pre-B1-clear death -> B1/restart B1; B2 before activation -> B1/restart unfinished B2, retain B1 clear/unlock; after activation -> B2/restart unfinished B2. Restart retains checkpoint/clears/unlocks, restarts unfinished floors, not saved health/partial waves; cleared floors remain clear.
  - V: actual Godot gameplay/restart evidence, BLOCKED without finite-wave/readiness support. Mocks cannot satisfy this task; T027 is not a prerequisite.

## Phase 5: US3 — Subsequent B2 Gate and Safe Terminal (P1)

**Goal/independent test**: containment and zero loads can be checked without real B2 waves;
actual completion gate opening needs provider support. Separate B3 stays preserved; no B3
checkpoint/round-trip acceptance. This phase is outside the first group.

- [ ] T029 [P] [US3] Define gate/containment checks in proposed `tests/basement_gate_check.gd` from `contracts/stage-progress.md`.
  - Owner/reviewer: Lam / Quan. Dependencies: T011; T022 agreement before interface-binding assertions.
  - AC: closed/open gate and always-effective independent boundary, no loading Door/target, idempotent restored state, separate-B3 preservation; mark synthetic callbacks explicitly.
  - V: pre-implementation test review; keep structural/zero-load fixtures separate from real-wave gating and old-B3 recovery.

- [ ] T030 [P] [US3] Create map-only gate consumer in proposed `levels/level_1/basement_progress_gate.gd`.
  - Owner/reviewer: Lam / Quan; Duy agreed interface review. Dependencies: T022 interface agreement, not producer commitment.
  - AC: only agreed clear/snapshot-driven local gate visibility/collision; never change_stage or wave logic. Reusable for B1 access/B2 placeholder without global bus.
  - V: T029 isolated state checks; production binding remains T032. Different-file work may overlap T029 after prerequisites.

- [ ] T031 [US3] Add B2/CompletionGate separately from B2/SprintBoundary in `levels/level_1/basement_full.tscn`.
  - Owner/reviewer: Lam / Quan. Dependencies: T011, T030; serialize all scene writes.
  - AC: reuse visuals/local resources; gate closed while unfinished, boundary independent in both states. No B3 Door/destination, Hidden or shared-library change.
  - V: structural collider/resource diff and T029 fixtures; actual containment in T033.

- [ ] T032 [US3] Connect B2 completion/restored state via `levels/level_1/basement_progress_bridge.gd` and `levels/level_1/basement_full.tscn`.
  - Owner/reviewer: Lam consumer / Quan, Duy interface review. Dependencies: T023 actual provider connection, T031.
  - AC: genuine B2 clear opens placeholder; persisted clear restores gate; boundary remains effective; zero B3 loads. Missing provider blocks connection, not independent placeholder preparation.
  - V: fixture contract checks and actual event trace; no wave producer modifications.

- [ ] T033 [US3] Playtest terminal gate/containment in `levels/level_1/basement_full.tscn`, recording `specs/001-integrate-basement-stage/validation.md`.
  - Owner/reviewer: Lam / Quan; Duy real-completion review. Dependencies: T003, T029-T032 for real gate cases; boundary-only checks after T031 can run without provider.
  - AC: before/after genuine clear/restart, boundary resists traversal/repeated F/push/jump; no B3 load and separate scene unchanged. Blocked real gate checks do not erase containment passes.
  - V: separate structural, boundary, synthetic-gate, real-gate and restart Godot results. No B3 travel/player changes/hazards.

## Phase 6: US4 — Subsequent Ceiling and Safe Parkour (P1)

**Current planning-only replan (2026-11-05):** see `third-implementation-plan.md`,
`clearance-measurements.md` and `clearance-candidates.svg`. Two passes: first safe
ceilings/containment and ceiling-contact recovery; then a separately chosen parkour
opening/route/landing/retry. Lam/Quan must choose the route before construction.
No scene/script edits authorized by this replan; no geometry task marked complete.

**Goal/independent test**: measured clearance, completed safe route and misses/retries can be
validated separately; genuine clear/death/restart gates need Duy interfaces. Geometry tasks
do not assign Bao or Duy implementation. This phase is outside the first group.

- [ ] T034 [P] [US4] Measure route clearance in `levels/level_1/basement_full.tscn`, recording `specs/001-integrate-basement-stage/clearance-measurements.md`; inspect `scenes/player/player.tscn` and jump/fall states read-only.
  - Replan evidence: partial; four under-B2 softlocks reproduced plus B1/B2 controls and rendered repeat; floor/backface/collider bounds, headroom and candidate references measured. Full ceiling/route sweep and Lam/Quan review remain pending.
  - Owner/reviewer: Lam / Quan; Bao state interpretation consultation. Dependencies: T011; T003 for runtime measurements.
  - AC: obstruction node/cell/item/transform, underside, takeoff/landing/body sweep/screenshots. Body ~1.698/.800, jump12/gravity24/ideal rise3 are static/inference, not wall multiplier or verified target. Measure actual second-jump timing.
  - V: distinguish dimensions/inference from Godot observations. Missing engine blocks runtime measurements only; no B3 policy dependency.

- [ ] T035 [US4] After review, implement pass-1 measured local B1/B2 ceiling/underside and perimeter containment in `levels/level_1/basement_full.tscn`, following `third-implementation-plan.md`.
  - Owner/reviewer: Lam / Quan. Dependencies: T034 measured evidence/review.
  - AC: smallest scene-local solid underside/roof/boundary volumes over verified walking footprints; no floor-spacing change, opening or route selection. Avoid insufficient headroom over upper prototype crate; any temporary guard needs explicit reviewed footprint. Preserve Hidden/dependencies/libraries/checkpoints; no height multiplier or player edits. Player-rooted blocker requires Bao coordination, not Lam edits.
  - V: before/after geometry/resource/navigation review; actual clearance T038 before any fixed claim.

- [ ] T036 [US4] Complete route and safe missed-jump landing/retry surfaces in `levels/level_1/basement_full.tscn` B1/World/B2-Parkour and necessary B1/B2 route cells.
  - Owner/reviewer: Lam / Quan. Dependencies: recorded Lam/Quan opening/route decision, focused T034 route measurements and T038 pass-1 recovery acceptance; serialize scene writes with T031-T032/T037.
  - AC: separate approach through chosen deliberate opening, full supported B2 landing outside rim, intact B1 catch floor and walkable safe retry. Current abilities suffice; misses introduce no fall damage/lethal falls/new hazards. No assumed teleport, Hidden entrance/final art/player edits. Candidates A/B are proposals, not approved construction.
  - V: structural route/collider diff and T039 Godot miss/retry evidence; player/timing changes need Bao approval outside these tasks.

- [ ] T037 [US4] Add B1 parkour-access gate in `levels/level_1/basement_full.tscn`, reusing `levels/level_1/basement_progress_gate.gd` and `basement_progress_bridge.gd`.
  - Owner/reviewer: Lam consumer / Quan, Duy interface review. Dependencies: T030, T036; real binding requires T023 provider.
  - AC: closed before B1 clear, open after genuine/restored clear; "B1 clear and parkour unlocked advance together and remain true across death/restart." No wave logic, Hidden wall changes or new ability.
  - V: synthetic consumer fixtures separate from production completion/persistence in T040; BLOCKED if provider missing.

- [ ] T038 [US4] Playtest ceiling/clearance in `levels/level_1/basement_full.tscn`, recording `specs/001-integrate-basement-stage/clearance-measurements.md` and `validation.md`.
  - Owner/reviewer: Lam / Quan; Bao player-behavior consultation. Dependencies: T003, T035 reviewed pass-1 changes; no dependency on T036 route construction.
  - AC: ordinary/eligible second-jump and genuine ceiling contact -> fall away -> supported landing -> normal walk/jump again without teleport/death/reload/FSM reset. Check seams/high ground, all movement directions, repeated jumps and perimeter containment with unchanged player; record health/camera/navigation/spawn results and distinguish baseline issues. No fixed claim until this passes.
  - V: actual Godot measurements/steps. Blocking player bugs are reported, not changed without Bao approval.

- [ ] T039 [US4] Validate intentional misses and safe retries in `levels/level_1/basement_full.tscn`, recording `specs/001-integrate-basement-stage/validation.md`.
  - Owner/reviewer: Lam / Quan. Dependencies: T003, T036, T038 for affected segments.
  - AC: miss each gap; observe landing/retry and unchanged health from falling; no trap/lethal fall/new hazard. Distinguish enemy damage without enemy/player edits; unknown damage source blocks that claim.
  - V: Godot health/screenshots/route evidence; synthetic access may isolate geometry but cannot prove genuine B1 completion.

- [ ] T040 [US4] Validate genuine B1 access/unlock persistence and completed continuous route in `levels/level_1/basement_full.tscn`, recording `specs/001-integrate-basement-stage/validation.md`.
  - Owner/reviewer: Lam map validation / Quan and Duy interface review. Dependencies: T023/T028 provider/lifecycle evidence, T037-T039.
  - AC: before clear locked, genuine clear unlocks, B2 death before/after activation and restart preserve clear/unlock; B1/parkour/B2 traversal has zero load/re-registration, one runtime player/camera/Hud/stage, no new navigation errors.
  - V: actual Godot clear/death/restart/traversal, not synthetic wave success; missing provider blocks these cases only.

## Phase 7: Polish & Cross-Cutting Concerns — Evidence Only

No unrelated art, optimization, cleanup, generic tests, commits or deployment.

- [ ] T041 Consolidate requirement coverage and check statuses in `specs/001-integrate-basement-stage/validation.md` against `spec.md` and `quickstart.md`.
  - Owner/reviewer: Lam / Quan/relevant shared/interface reviewers. Dependencies: T011 and available later evidence; reporting can proceed with blocked tasks open.
  - AC: map FR-001-020/SC-001-011 to evidence or explicit FAILED/BLOCKED/NOT RUN. B3 policy/wave/map blockers never erase independent passes or disappear into all-pass.
  - V: evidence/document review with separate suite summaries/exit semantics; no redundant broad gameplay rerun.

- [ ] T042 Review final scoped diff/preservation ledger in `specs/001-integrate-basement-stage/validation.md` and `tasks.md`, then report without commit/push.
  - Owner/reviewer: Lam / Quan/shared reviewer where affected. Dependencies: T041 and slices being handed off.
  - AC: preserve existing modifications/Hidden/separate B3/libraries/caches/protected systems; check off only verified tasks and leave blocked tasks open. Foundation handoff is not whole-sprint acceptance.
  - V: Git diff/hashes/evidence review; no generators, branches, automatic implement, commits or pushes.

## Dependencies & Execution Order

```text
T001 -> T002 -> T004/T005 -> T006 -> T007 -> T008 -> T009
         T003 isolation -----------------> T009(runtime)/T010 -> T011 STOP
T011 -> T012 -> T013/T014 -> T015-T017 local checkpoints/spawns/input
                       -> T018-T021 payload/legacy/routing -> T026 supported recovery
T022 agreement + provider -> T023 consumer -> T024 fixtures / T028 actual rounds
explicit old-B3 policy -> T027 ONLY; no edge to independent structural/valid/geometry lanes
T011 + T022 -> T029/T030 -> T031 -> T032(provider) -> T033 actual gate checks
T011 -> T034 -> review -> T035 -> T038 (pass 1, independent of route choice)
T038 + recorded Lam/Quan route/opening decision -> T036 -> T039 (pass 2)
T030 + T036 + T023 provider -> T037 -> T040(actual lifecycle T028)
available evidence -> T041 -> T042; required blocked tasks remain open
```

T001-T003 are review/isolation, not project initialization. T003 gates runtime only.
Shared review gates shared edits only. T022 coordinates, never promises teammate implementation.
US1 foundation is independently checkable; complete physical-route acceptance also needs US4.
US2 interaction/valid fixtures do not depend on old B3 recovery. US3 containment is independent
of real B2 completion; genuine gate opening is not. US4 measurements/geometry are independent
of waves, but genuine gate/reset proof is not. Later task IDs do not fabricate dependencies.

## Parallel Examples and File Conflicts

- US1: after T002, T004 test definition and T005 root edit use different files. Serialize
  T005-T008 scene edits; checks run against a stable scene.
- US2: after T012, T013 tests and T014 manager boundary use different files. T022 coordination
  can proceed alongside local work; serialize GameManager/project.godot edits and review jointly.
- US3: after contract prerequisites, T029 test definition and T030 controller use different
  files. T031/T032 share scene/bridge with other stories; do not race those edits.
- US4: T034 measurement documentation can accompany US3 test/controller preparation on a
  stable scene. Serialize T035/T036/T037; run T038/T039 only against stable geometry. No safe
  independent parallel scene-edit pair exists within US4.

[P] requires named prerequisites and owners; it is not permission to launch agents or bypass
review. Never have simultaneous writers to basement_full.tscn.

## Implementation Strategy

1. Review/isolate, then prepare only FIRST IMPLEMENTATION GROUP T004-T011 and stop/report.
   Preserve separate passed, failed, blocked and unrun results. No automatic next group.
2. Later reviewed increments add checkpoint/spawn interaction, then narrow input/save/startup
   changes. Hold only old-B3 recovery for policy; supported fixtures remain independently useful.
3. Subsequent Nov 4-7 map work covers measured ceiling/route completion/safe retries and
   wave-gated consumers. No unsupported wall scaling or player/enemy implementation.
4. Genuine wave/reset/persistence/gate acceptance waits for coordinated provider availability;
   no synthetic callback closes those tasks. Report incomplete sprint work honestly.

**Totals**: 73 tasks: setup/foundational 3; US1 8; US2 17; US3 5; final review 2; F6 startup follow-up 1; camera visibility follow-up 1; Skill Tree HUD follow-up 1; Dark Fairy HUD follow-up 1; player stair traversal follow-up 1; player sword/status FX follow-up 1; floating player sword follow-up 1; player dash trail follow-up 1; dash trail visibility tuning 1; dash afterimage alpha blending fix 1; Dark Fairy health-bar style follow-up 1; player ultimate cinematic follow-up 1; front-facing ultimate cut-in pose follow-up 1; ultimate camera zoom-only follow-up 1; Skill Tree size follow-up 1; lightning enemy status VFX follow-up 1; player HUD feedback follow-up 1; player HUD presentation polish follow-up 1; HUD readability/menu layer follow-up 1; Wind ultimate redesign follow-up 1; Skill Tree alignment/status chip/ultimate glow follow-up 1; ultimate cast impact VFX follow-up 1; ice skill PVFX trial 1; Wind/Fire/Lightning active skill PVFX trial 1; Dark Fairy intro/defeat cut-in follow-up 1; Dark Fairy full-screen focus VFX follow-up 1; Lightning SFX differentiation follow-up 1; Dark Fairy camera focus follow-up 1; Skill Tree confirmation/scale restoration follow-up 1; Player skill speed and gravity follow-up 1.
**First group**: T004-T011, 8 scene-foundation/check tasks only.
**Current state**: T012 and T014-T021 are implemented; T013/T025/T026 remain partial and
T022-T042 remain open as recorded above. T043 is the focused F6 startup follow-up below;
T044 is a focused basement camera visibility follow-up. T045 is implemented with runtime visual/input verification pending. T047 has a player-only step-up implementation; required stair and movement regression checks remain unverified, so T047 stays open. T048 is implemented; Godot visual/skill checks remain NOT RUN, so T048 stays open. T049 is implemented; the floating sword animation remains visually unverified in Godot, so T049 stays open. T050 is implemented; the dash trail remains visually and directionally unverified in Godot, so T050 stays open. T051 increases trail opacity/density; visual tuning remains unverified in Godot, so T051 stays open. T052 corrects afterimage alpha blending; runtime visibility remains unverified, so T052 stays open. T053 applies the regular enemy health-bar styling to the Dark Fairy; runtime visual verification remains open. T054 is implemented with static review complete; camera/title/cast behavior remains unverified in Godot, so T054 stays open. T055 adds a front-facing idle pose during the ultimate cut-in; animation framing and restoration remain unverified in Godot, so T055 stays open. T056 removes camera orbit/translation; zoom framing and camera stability remain unverified in Godot, so T056 stays open. T057 expands the Skill Tree, and T058 changes lightning control effects to electricity; static implementation is recorded below, but Godot visual/input/status checks remain NOT RUN. T059 adds combat readiness/status feedback to the Player HUD; Godot visual and input checks remain NOT RUN.

**HUD follow-ups**: T060 is implemented with runtime visual review pending. T061 reduces buff/rage typography and puts the Skill Tree on the shared topmost menu layer; runtime menu stacking and readability remain NOT RUN, so T061 stays open.
**Wind ultimate follow-up**: T062 implements `ultimate_wind_2` as the 10-SP “Trăng Tối”; Godot runtime verification remains NOT RUN, so acceptance is still open.
**Presentation follow-up**: T063 implements the Skill Tree graph offset, compact buff chips and temporary element-colored screen/player glow after ultimate cut-ins; runtime visual verification remains NOT RUN, so acceptance stays open.
**Ultimate impact follow-up**: T064 adds stronger cast/impact effects to Wind, Fire and Lightning ultimates using the existing PVFX sheets; cinematic and gameplay values remain unchanged. Godot runtime visual review remains NOT RUN, so acceptance stays open.
**Ice PVFX trial**: T065 replaces only the active Ice cone and storm visuals with the local PVFX frost breath and ice spikes. Preserve Ice shield and Ice ultimate FX; visual compatibility remains to be checked in game.
**Other-element PVFX trial**: T066 replaces selected active Wind, Fire and Lightning cast effects with element-specific PVFX; combat behavior remains unchanged. Visual fit remains to be checked in game.
**Boss presentation follow-up**: T067-T068 and T070 are implemented with user-reported Duy approval; static review and git diff --check pass. Godot parse/import and visual/camera checks were not run, so T067-T070 remain open for in-game review.
**Lightning audio follow-up**: T069 assigns distinct existing sound clips and pitch/volume profiles to Lightning skills. Static path/route review is complete; runtime listening remains pending.

## Focused startup follow-up

- [ ] T043 Restore standalone F6 behavior for `levels/level_1/basement_full.tscn` when it is also `FIRST_STAGE`.
  - Current evidence: startup branch now checks for Godot's explicit `--scene` launch argument before attempting saved checkpoint continuation or checkpoint spawn placement. Runtime acceptance has not been verified.
  - Owner/reviewer: GameManager shared boundary / Lam, under the recorded T012-T021 startup/recovery review scope. Preserve distinction between implemented behavior, runtime verification, and reviewer agreement.
  - Scope: `scripts/autoload/game_manager.gd` and this task's validation/changelog record only. A Godot editor launch with an explicit `--scene` must skip saved-checkpoint continuation and saved spawn placement for that run; normal F5 startup must continue to restore the saved checkpoint. Do not clear, rewrite, or otherwise mutate the save during F6.
  - Acceptance: F6 on `basement_full.tscn` stays in that scene at its default spawn even when `save.json` points to `stage_1.tscn`/`village`; F5 still continues at the saved stage/checkpoint; legacy basement compatibility and unrelated saved progress remain unchanged.
  - Validation: isolated Godot F6 and F5 runs with a synthetic save and exact scene identity assertions, plus static review that no save mutation occurs in the F6 bypass. These checks are pending unless explicitly recorded in `validation.md`.

## Focused basement camera visibility follow-up

- [ ] T044 Show only the active basement floor and make its room ceiling see-through in `levels/level_1/basement_floor_visibility.gd`.
  - Owner/reviewer: Lam map scope / Quan review, preserving existing scene ownership and the open measured geometry work in T034-T038.
  - Scope: scene-local render visibility only. Keep floor heights, collision, navigation, movement, spawns, checkpoint/save flow, and the existing T034-T038 construction tasks unchanged. B1_5 retains its current secret-area rule.
  - Acceptance: outside stair connectors, jumping cannot change the active floor; inside a configured connector, ascending past its midpoint changes to the destination floor and descending back past it restores the source floor. B1_5 remains conditional on its secret area; the room ceiling no longer blocks the camera. Hiding render geometry must not change collision or navigation.
  - Validation: static review of connector marker/radius configuration, midpoint transitions, floor-level comparisons, and the B1 ceiling node, then Godot playtest of jumps outside connectors and ascent/descent through B1/B2 and B2/B3 connector midpoints; check camera sightlines and unchanged collision/navigation. Runtime checks remain pending unless recorded in `validation.md`.

## Focused HUD and Skill Tree presentation follow-up

- [ ] T045 Remove HUD and menu shortcut prose and present the complete Skill Tree inside one responsive open spellbook spread, using the user-added CraftPix magic-book art and page-turn animations.
  - Owner: Bao / Bao (user-requested Skill Tree and HUD presentation slice).
    - Scope: remove the `T: Cây kỹ năng` HUD prose and menu shortcut footer while retaining the skill-point count; add a clickable book icon in the existing skill toolbar with T key indication; keep the existing `skill_tree` input action; use the new CraftPix book art, open/close sheets, and left/right turning-pages sheets. Balance the Skill Tree across the open spread; enlarge element choices and skill nodes; add graph zoom controls; keep the left description box's geometry fixed while text wraps at a smaller size; remove redundant instructions from the tree area and retain only concise guidance on the left. Slightly shift the selected weapon tree right to balance it in the page. Keep the skill toolbar centered despite the HUD CanvasLayer transform, and name its expanded controller `player_hud.gd`. Do not change combat, progression, skills, input mappings, HUD health/rage behavior, or BUG-003 diagnosis.
    - Acceptance: skill-point count remains visible without shortcut instructions; the toolbar book icon is comparable in size to skill icons; the skill bar remains centered and slightly reduced at the configured HUD CanvasLayer scale; opening/closing and tab switches animate in the correct direction; both tabs remain centered without overflow; the selected weapon tree sits slightly right of its prior position without clipping; element choices are prominent and choosing one opens its existing tree; node hover updates the left description panel without changing its box geometry; zoom-in, zoom-out and reset work, with wheel zoom and middle-button pan; skill allocation behavior remains usable.
  - Validation: inspect changed source, referenced asset paths/regions, and diff whitespace. Godot visual/input playtest is NOT RUN unless separately requested. BUG-003 remains open unless independently reproduced/fixed with evidence.

## Focused Dark Fairy boss HUD presentation follow-up

- [ ] T046 Place the Dark Fairy boss health bar and phase label at the top center of the screen.
  - Owner/reviewer: Duy (Dark Fairy boss scene); approval is pending before changing the boss-owned scene.
  - Static finding: `scenes/enemies/darkfairy/darkfairy.tscn` already anchors `Bar` and `Name` horizontally at 0.5, but anchors both vertically at 1.0 (the bottom edge).
  - Scope: presentation-only anchor/offset changes to the `BossHUD/Bar` and `BossHUD/Name` nodes in `scenes/enemies/darkfairy/darkfairy.tscn`; do not change Dark Fairy logic, phases, health, attacks, or shared enemy health-bar behavior.
  - Acceptance: while engaged, both bar and phase label remain horizontally centered at the top with a visible margin at the configured viewport size; boss health tracking and phase text remain unchanged.
  - Validation: static scene/source review, diff whitespace check, and (after owner approval) a Godot visual check while the Dark Fairy HUD is visible.

## Focused player stair traversal follow-up

- [ ] T047 Allow the player to step over low stair risers without changing map colliders.
  - Owner/reviewer: Bao (player movement; user explicitly requested the fix).
  - Scope: player-only movement override in `scenes/player/player.gd`. Try a bounded step-up only when grounded horizontal movement is blocked, the raised path is clear, and a walkable landing surface exists within 0.75 world units. Do not edit shared `BaseCharacter`, enemy movement, GridMap data, stair mesh resources, navigation, or T044 render-visibility behavior.
  - Acceptance: the player can walk both up and down the pictured B1/B2 stairs without sticking on their risers; cannot step through walls, ceilings, or unsupported gaps; ordinary flat movement, jumping, landing, and enemies remain unchanged.
  - Validation: Godot playtest on the actual B1/B2 staircase in both directions, collision-debug review of the stair contact, and regression checks for flat movement, a wall, an unsupported edge, and jumping/landing. Record actual results; do not claim acceptance without the runtime pass.

## Focused player sword and status FX follow-up

- [ ] T048 Show the existing sword behind the player, hide it during attacks/skills, and add PVFX status visuals for burn, ice slow, and freeze.
  - Owner/reviewer: Bao (player combat and skill visuals; user-requested slice).
  - Scope: `scenes/player/player.tscn`, `scenes/player/states/skillstate.gd`, `scenes/player/player.gd`, and `scenes/player/battle_vfx.gd`; use the user-added PVFX spritesheets under `assets/effects/pvfx-foundry-thirteen-spritesheets/` and project-local Pixelfx exports under `assets/effects/pixelfx/`. Keep the existing sword node/texture and back transform. Do not modify enemy status/damage/movement logic, shared `BaseCharacter` behavior, slash scenes/sheets, `BattleVFX.shield`, or `BattleVFX.emberline_ring`.
  - Acceptance: the player sword is visible by default at its existing back mount; it stays hidden for player attacks and active/thrown skills, then returns when the corresponding action completes; burn and ice slow attach looping status visuals to the affected enemy for the existing status duration, freeze shows its hit effect, and refreshes do not create duplicate loops; damage, timing and movement rules remain unchanged.
  - Validation: inspect source paths, PVFX manifests/frame timing, sword mount, and status call sites; `git diff --check`. Godot runtime visual/skill checks are not run unless separately requested, so visual fit and hide/restore behavior remain unverified until a playtest.

## Focused floating player sword follow-up

- [ ] T049 Add a gentle idle hover and sway to the player's existing back-mounted sword so it reads as floating.
  - Owner/reviewer: Bao (player presentation; user clarification).
  - Scope: the existing player-only `scenes/player/weapon/blade.tscn` and a small attached animation script. Preserve the current back mount, sword asset, facing behavior, visibility suppression, attack/skill handling, and unrelated character animation.
  - Acceptance: while visible, the sword gently rises/falls and rocks around its existing resting transform; motion remains subtle, smooth, and continuous, and hiding it during attacks/skills continues to work.
  - Validation: inspect the base-transform-relative animation and `git diff --check`. Godot runtime visual tuning is NOT RUN unless separately requested; the final amplitude and placement remain subject to in-game review.

## Focused player dash trail follow-up

- [ ] T050 Leave a short afterimage trail behind the player during dash and use the existing dash-dust effect.
  - Owner/reviewer: Bao (player movement presentation; user-requested slice).
  - Scope: `scenes/player/states/dash.gd` and the player-owned helper in `scenes/player/battle_vfx.gd`; reuse the player's current animated `Sprite3D` for fading snapshots and the user-added PVFX `smoke/dash-dust` sheet. Do not change dash movement, duration, cooldown, invincibility, collision, or shared character behavior.
  - Acceptance: during a dash, a few short-lived tinted copies of the player's actual pose remain along the recent path, with a small dust trail; trail ends cleanly after the dash and follows the chosen dash direction. Regular movement and other combat effects remain unchanged.
  - Validation: inspect sprite-frame copying, dash state lifecycle, PVFX manifest frames/durations, and `git diff --check`. Godot visual/direction/lifecycle checks remain NOT RUN unless separately requested.

## Focused dash trail visibility tuning

- [ ] T051 Make the dash afterimages and dust more visible based on user feedback.
  - Owner/reviewer: Bao (player movement presentation; user-requested adjustment).
  - Scope: tune the existing T050 afterimage opacity/fade, emission spacing, and dash-dust scale/opacity in `scenes/player/states/dash.gd` and `scenes/player/battle_vfx.gd`. Preserve trail placement, dash movement and other gameplay values.
  - Acceptance: the trail reads clearly during a dash and fades shortly after, without obscuring the player or lingering as a persistent effect.
  - Validation: inspect tuned constants and `git diff --check`. Godot visual tuning is NOT RUN unless requested, so final strength/occlusion remains unverified.

## Focused dash afterimage alpha blending fix

- [ ] T052 Allow the tinted dash afterimages to use partial transparency.
  - Owner/reviewer: Bao (player dash presentation; user-reported missing afterimages).
  - Static finding: the player's source `Sprite3D` uses alpha-cut discard; the duplicated afterimages inherit that mode while also receiving partial alpha.
  - Scope: set standard alpha blending only on the temporary afterimage copies in `scenes/player/battle_vfx.gd`. Preserve the original player sprite's pixel-edge rendering and all dash gameplay values.
  - Acceptance: trail copies render with their configured tint/opacity and fade, while the base player sprite remains unchanged.
  - Validation: inspect copied sprite alpha mode and `git diff --check`. Godot visual confirmation remains NOT RUN unless requested.

## Dark Fairy health-bar style follow-up

- [ ] T053 Match the Dark Fairy's health-bar artwork and frame styling to regular enemies.
  - Owner/reviewer: Duy; user reports Duy approved this style change on 2026-11-09 (not directly confirmed by Duy).
  - Scope: change `BossHUD/Bar` to `TextureProgressBar` in `scenes/enemies/darkfairy/darkfairy.tscn`, reuse the texture/tint/nine-patch settings from `scenes/ui/enemy_health_bar.tscn`, and update the `boss_bar` type annotation in `scenes/enemies/darkfairy/darkfairy.gd`. Preserve the boss-specific bar size and current placement, phase label, and all other existing scene edits.
  - Acceptance: boss health fill uses the same red texture, dark backing, and nine-patch frame as regular enemy bars while still tracking boss health and phase behavior.
  - Validation: static compare of style properties, resource path, script node type, and `git diff --check`. Godot visual check is NOT RUN unless requested; final appearance remains unverified.

## Focused player ultimate cinematic follow-up

- [ ] T054 Add a shared ultimate cut-in that pauses gameplay, zooms the camera toward the player, shows a high-contrast elemental impact frame with the selected ultimate's name, restores the camera, then casts the ultimate.
  - Owner/reviewer: Bao (player combat and skill presentation; user-requested slice).
  - Scope: `scenes/player/player.gd`, `scenes/player/battle_vfx.gd`, a new player-owned `scenes/player/ultimate_cinematic.gd`, and the exported Pixelfx `impacts/impact-frame` sheet/metadata for the paused impact beat. Temporarily animate and exactly restore the active `Camera3D` transform/FOV. Do not edit `CameraRig`, ultimate damage/timing/effects, input maps, enemy behavior, or slash/ice-shield implementations.
  - Acceptance: a ready ultimate starts once; the game pauses while a short camera zoom and a black/white impact frame with its elemental accent and existing Vietnamese ultimate name play; camera transform/FOV are restored; the tree unpauses; then the captured ultimate casts once and applies its existing behavior. If no active camera is available, cast immediately without leaving the game paused. Cleanup must also unpause and restore the camera if the cinematic exits early.
  - Validation: static review of the gating/captured skill ID, process mode, pause/restore/early-exit paths, impact art and name/element mapping, then `git diff --check`. Godot playtest of all eight titles/elements, camera framing, cast-once behavior and interruption cleanup is required for runtime acceptance but is NOT RUN unless requested; report runtime behavior as unverified until performed.

## Focused front-facing ultimate cut-in pose

- [ ] T055 Show the player's front-facing idle animation while the ultimate cut-in runs, then restore the interrupted pose and direction.
  - Owner/reviewer: Bao (player presentation; user-requested follow-up to T054).
  - Static finding: scripts/base_character.gd maps "down" to the front (+Z, toward the camera); scenes/player/player_anims.tres defines idle_down as the front-facing idle animation. The player is paused during the cut-in, so its state machine will not process a deferred change_animation() call.
  - Scope: scenes/player/player.gd and scenes/player/ultimate_cinematic.gd only. Capture/restore the player's current and pending facing direction, animation name/position/play state, and sprite frame/flip; temporarily play idle_down and face down toward the camera. Do not modify animation assets, normal movement/combat state behavior, or cut-in timing/camera motion.
  - Acceptance: front-facing idle is visible from the start of the cut-in through the impact/title beat; after successful completion or abort, prior direction and animation state are restored before unpausing, and normal facing resumes without a state-machine mismatch.
  - Validation: inspect idle_down resource key/frame mapping and capture/restore logic, then git diff --check. A Godot playtest must verify front visibility through the zoom/impact and restoration from varied prior directions/animations; runtime checks are NOT RUN in this task, so T055 remains open pending visual verification.

## Focused ultimate camera zoom-only follow-up

- [ ] T056 Remove camera orbit and position movement from the ultimate cut-in; keep a steady FOV zoom in and out.
  - Owner/reviewer: Bao (player cinematic presentation; user-requested refinement of T054).
  - Scope: scenes/player/ultimate_cinematic.gd and this task's validation/changelog records only. Keep the camera at its original position and orientation throughout the cut-in; animate only FOV toward a tighter view and back. Preserve pause, front-facing pose, impact/title display, cast timing, and final camera restoration.
  - Acceptance: the camera does not circle, translate, or shake; the player remains framed from the existing camera angle while FOV zooms in for the cut-in and returns to its exact starting value before casting.
  - Validation: inspect the zoom methods to confirm only FOV changes and the full saved camera transform is restored, then git diff --check. Godot playtest of framing, steadiness, and before/after FOV remains NOT RUN, so runtime visual acceptance stays open.

## Focused Skill Tree size follow-up

- [ ] T057 Make the Skill Tree spread visibly larger and wider while keeping controls and nodes usable.
  - Owner/reviewer: Bao (Skill Tree presentation; user-requested follow-up to T045).
  - Scope: `ui/skill_tree_layout.gd`, `ui/skill_tree_graph.gd`, and/or `ui/skill_tree_node.gd` as needed. Expand the open-book content and tree graph footprint and make nodes easier to see. Preserve both tabs, descriptions, zoom/pan, node allocation, graph links, and all progression/gameplay behavior.
  - Acceptance: the weapon and character trees occupy substantially more width and area than the current screenshot; nodes/icons are easier to read without clipping or covering the description and book controls at supported resolutions.
  - Validation: review responsive book/page sizing, graph/node layout and unchanged allocation actions, then `git diff --check`. Godot visual/input checks at small and large resolutions remain NOT RUN; T057 stays open pending runtime review.

## Focused lightning enemy status VFX follow-up

- [ ] T058 Show electric status art on enemies hit by lightning skills instead of the ice freeze visual.
  - Owner/reviewer: Bao (player combat/skill presentation; user-requested follow-up).
  - Scope: `scenes/player/player.gd`, `scenes/player/battle_vfx.gd`, and the local Pixelfx `lightning/electrified` export plus metadata as needed. Route lightning elemental hits, active lightning freeze/stun effects, and lightning ultimates to an electric status visual; retain existing crowd-control durations and mechanics. Ice skill visuals and shared slash/ice-shield implementations stay unchanged.
  - Acceptance: all lightning skill paths that currently display `frozen` show the electric status animation; lightning still applies the same `apply_skill_freeze` duration, ice still uses its freeze art, and repeated hits refresh rather than stack duplicate status sprites.
  - Validation: inspect every lightning status call site, status refresh/lifetime handling and asset path, then `git diff --check`. Godot import/playtest and in-game visual/lifecycle confirmation remain NOT RUN; T058 stays open pending runtime review.

## Focused Player HUD combat feedback follow-up

- [ ] T059 Add compact readiness, active-effect, and critical-health feedback to the Player HUD.
  - Owner/reviewer: Bao (player combat/HUD presentation; user-requested follow-up).
  - Scope: `ui/player_hud.gd`, `ui/hud.tscn`, and `scenes/player/player.gd`. Show actual ultimate readiness in the rage label; add compact dash/parry cooldown indicators with current keys; show durations for the existing attack/speed buffs and ice shield; pulse a low-health warning at critical HP. Preserve all input bindings, gameplay values, skill-tree behavior, and health/cooldown/buff mechanics.
  - Acceptance: HUD labels agree with actual readiness/cooldown values; existing temporary buffs and shield expose their remaining time and disappear at expiry/consumption; low-health warning appears only for living players at or below one-third HP; the new slots and status strip fit without covering gameplay at supported resolutions.
  - Validation: inspect the tracked timer/status data and existing HUD slot logic, then `git diff --check`. Godot parse/import and visual/input checks remain NOT RUN; T059 stays open pending runtime review.

## Focused Player HUD presentation polish

- [ ] T060 Remove rage percentages, compact and separate defensive actions from elemental skills, add action icons, and show a pulsing red edge filter at low health.
  - Owner/reviewer: Bao (Player HUD and combat presentation; user-requested follow-up).
  - Scope: `ui/player_hud.gd` and `ui/hud.tscn`. Keep the rage progress bar but remove numeric percentage from rage labels/tooltips; reduce the skill bar footprint and place Dash/Parry in a visibly separate defense group with distinct icons; add a soft red screen-edge vignette that pulses at the existing low-health threshold. Preserve input bindings, cooldowns, skill selection, health rules and Skill Tree behavior.
  - Acceptance: no rage percentage is shown in HUD text/tooltips; elemental skills plus the ultimate/tree remain in the main group while Dash/Parry occupy a separate adjacent panel; action icons remain visible under cooldown feedback; vignette pulses only for a living player at or below one-third health, fades when health recovers or the player dies, and stays limited to the screen edge.
  - Validation: inspect HUD grouping/icon/cooldown wiring, rage text, vignette shader bounds and low-health visibility, then `git diff --check`. Godot parse/import and visual checks at supported viewport sizes remain NOT RUN; T060 stays open pending runtime review.

## Focused Player HUD readability and menu ordering

- [ ] T061 Reduce buff/rage text size and put every gameplay menu above all HUD and effect layers.
  - Owner/reviewer: Bao (Player HUD and Skill Tree presentation; user-requested follow-up).
  - Scope: `ui/player_hud.gd`, `ui/hud.tscn`, and `ui/skill_tree_layout.gd`. Reduce active-status chip type/padding and rage-label font size. Move the existing Skill Tree menu onto the shared topmost menu CanvasLayer and make the menu-layer constant available to future gameplay menus. Preserve all gameplay/HUD values and behavior.
  - Acceptance: buff and rage text are visibly smaller without clipping; the Skill Tree layer is above player HUD, boss HUD, health/status overlays and cinematic/VFX CanvasLayers; opening hides the gameplay HUD and closing restores it; no Duy-owned boss layer or gameplay system is modified.
  - Validation: inspect menu-layer assignment and visibility flow plus font/padding values; run `git diff --check`. Godot parse/import and visual menu stacking at runtime remain NOT RUN; T061 stays open pending runtime review.

## Focused Wind ultimate redesign

- [ ] T062 Replace the weak second Wind ultimate with “Trăng Tối,” a 10-SP invulnerable orbiting dash that damages/slows nearby enemies and resets Wind active-skill cooldowns.
  - Owner/reviewer: Bao (Player combat, skills and Skill Tree; user-requested follow-up).
  - Scope: `scenes/player/player.gd`, `scenes/player/player.tscn`, a dedicated PlayerState for the ultimate, `ui/skill_tree_layout.gd`, `ui/player_hud.gd`, `scenes/player/ultimate_cinematic.gd`, and the existing concept record. Keep the skill ID `ultimate_wind_2` so unlocked saves remain valid. Set only this Wind ultimate's threshold to 10 SP; preserve Wind ultimate 1 and all other forms.
  - Acceptance: Trăng Tối moves in repeated, collision-aware dashes around the nearest living enemy (or around the cast position if none is nearby) for a fixed 3.6-second duration; each pulse damages and slows enemies in the swept area; both damage entry paths honor immunity for the full active interval; ending the state restores normal movement and clears cooldowns for unlocked Wind active skills while keeping the ultimate cooldown. The UI and cinematic use the new title.
  - Validation: inspect SP requirements/ID preservation, FSM entry/exit and normal collision pipeline, hit/slow pulses, immunity cleanup, active-skill cooldown reset and title mapping, then `git diff --check`. Godot playtest of unlock, movement/collision, immunity, pulse damage/slow and cooldown reset remains NOT RUN; T062 stays open pending playtest.

## Focused Skill Tree alignment and ultimate presentation follow-up

- [ ] T063 Center the visible Skill Tree graph, make buff chips smaller, and add temporary element-colored light/neon shimmer during every ultimate effect after its cinematic.
  - Owner/reviewer: Bao (Skill Tree and Player combat presentation; user-requested follow-up).
  - Scope: `ui/skill_tree_graph.gd`, `ui/skill_tree_layout.gd`, `ui/player_hud.gd`, `scenes/player/player.gd`, and local shader resources if needed. Shift the graph right within its available viewport so the graph sits centered without clipping; reduce status-chip font/padding while keeping labels legible. Start a screen glow tinted to the ultimate's element and a pulsing neon outline drawn only on the player's alpha silhouette after the existing cinematic completes; keep the sprite fill and animation colors unchanged, restore the prior sprite material and remove the screen overlay when that ultimate's presentation ends. Preserve all ultimate mechanics, the T062 duration/cleanup, HUD status data and other menus.
  - Acceptance: graph nodes and links are centered in the visible tree area at supported aspect ratios; buff chips are compact and readable; each ultimate form receives its matching screen tint and only a neon contour around the player silhouette after the cinematic, with no tinted duplicate body; effects disappear at the effect's end and all original player material/state is restored, including when Wind 2 ends or the player/scene exits. Existing slash and ice-shield implementations remain unchanged.
  - Validation: statically inspect graph bounds/offsets, compact label sizes, element-to-color mapping, timed effect lifecycle and cleanup paths, plus `git diff --check`. Godot visual review at supported aspect ratios and ultimate playback/cleanup checks remain NOT RUN; T063 stays open pending runtime review.

## Focused ultimate cast impact VFX follow-up

- [ ] T064 Make Wind, Fire and Lightning ultimate casts read like powerful finishing moves with stronger elemental impact effects.
  - Owner/reviewer: Bao (Player combat and skill presentation; user-requested follow-up).
  - Scope: add a project-local PVFX spawn helper in `scenes/player/battle_vfx.gd` and use existing PVFX Foundry sheets at the non-ice ultimate cast/hit points in `scenes/player/player.gd`. Add a stronger impact accent to the repeated Trăng Tối hits/end beat as appropriate. Do not change the ultimate cinematic, camera, shake, damage, hit timing, duration, cooldown, enemy status/control, screen glow/neon, slash implementation or ice ultimates/ice shield. Reuse the checked-in `assets/effects/pvfx-foundry-thirteen-spritesheets/` assets; do not add another library or modify the upstream pack.
  - Acceptance: all six Wind, Fire and Lightning ultimate IDs have clearly stronger, readable, element-appropriate VFX at their actual cast/impact moments, with no unintended FX on unaffected enemies; existing cinematic behavior and all gameplay values remain unchanged. Ice ultimate visuals remain untouched.
  - Validation: inspect selected PVFX sheet/manifest frame count, size, pivot and duration; inspect each ultimate's hit point and target filtering; verify the helper frees one-shots and handles missing camera/resources; then run `git diff --check`. Godot import/playback and in-game visual/readability checks remain NOT RUN; T064 stays open pending runtime review.

## Focused active Ice skill PVFX trial

- [ ] T065 Try more expressive PVFX on two older active Ice skills and assess fit.
  - Owner/reviewer: Bao (Player skill presentation; user-requested trial).
  - Scope: replace only the visual call for `active_ice_2`'s cone attack with the directional PVFX `ice/frost-breath`, and only the visual call for `active_ice_4`'s area attack with PVFX `ice/ice-spike`, through the generic `BattleVFX.play_pvfx()` helper. Do not change skill damage, aim, range, freeze duration, cooldown, hit timing, ice attack slash sheets, ice shield/ring, ice status effects, either Ice ultimate, or any other skill.
  - Acceptance: the frost-breath direction/length reads as the existing forward cone, and the ice-spike burst reads as the existing area storm; both use checked-in PVFX manifests/pivots, auto-clean their animations, and leave all gameplay unchanged. The two trial effects can be judged visually for fit before more Ice skills are converted.
  - Validation: inspect candidate sheet previews and manifests, verify the exact two skill call sites and unchanged gameplay parameters, and run `git diff --check`. Godot in-game visual scale/aim/occlusion review is requested as part of this trial if the runtime is available; otherwise report it NOT RUN and keep T065 open.

## Focused Wind, Fire and Lightning active-skill PVFX trial

- [ ] T066 Try element-specific PVFX replacements on selected Wind, Fire and Lightning active skills.
  - Owner/reviewer: Bao (Player skill presentation; user-requested follow-up).
  - Scope: update only the visuals for active Wind 3/4, Fire 2/3/4, and Lightning 2/3/4 using the existing `BattleVFX.play_pvfx()` loader and checked-in PVFX Foundry sheets. Keep required charge beats and existing sword slash sheets where relevant. Preserve all skill logic, damage, targets, aim, range, delayed cast timing, cooldowns, status effects, and all Ice skills/ultimates.
  - Acceptance: the Wind dash reads as a wind blade and its area skill as a whirlwind; Fire delayed/rage/meteor attacks read as a nova, erupting burst and meteor; Lightning cone/strike/storm effects use directed arcs and visible impacts on only targets the existing damage paths can hit. Animations clean up; all gameplay behavior stays unchanged.
  - Validation: inspect chosen sheets/manifests and loop duration, verify each visual target/position against its damage call site, and run `git diff --check`. The user will review the appearance in game; do not claim visual acceptance until they report it.

## Dark Fairy boss intro and defeat cut-ins

- [ ] T067 Add a first-encounter boss introduction cut-in and a one-slash split finisher for the Dark Fairy.
  - Owner/reviewer: Duy (boss system); the user reports Duy approved this exact T067 scope on 2026-11-10 (relayed approval, not direct reviewer sign-off).
  - Scope: add the two presentation triggers in scenes/enemies/darkfairy/darkfairy.gd and a boss-local presentation controller at scenes/enemies/darkfairy/darkfairy_cinematic.gd. Play the intro once per spawned Dark Fairy when the player first enters detection range: pause gameplay, zoom only the active camera FOV without shake/orbit, present the boss name, then reveal the existing BossHUD and resume. On phase-2 defeat, pause gameplay, darken the screen, show one high-contrast slash, visibly split the boss sprite into two halves, then complete the existing defeated/cleanup flow. Restore pause and camera state on completion or abort. No stage scenes, player/skill code, boss AI, attacks, damage/health values, phase rules, shared enemy systems, or existing HUD layout/style are in scope.
  - Acceptance: the intro triggers once on first engagement and does not replay on leaving/re-entering detection range; the existing boss name/health UI is visible after the intro; gameplay and camera state resume exactly. Defeating the boss shows a single slash and two clearly separated boss halves before existing defeat cleanup completes. Missing camera or early exit must not leave the game paused.
  - Validation: inspect trigger gating, process-while-paused behavior, camera/pause restoration, existing BossHUD values, sprite-frame slicing and exactly-once defeat cleanup; run git diff --check. Godot visual checks should cover first approach/re-entry and phase-2 defeat/split/fallback. Runtime checks are not performed unless requested; record any unverified visuals as open.

## Dark Fairy full-screen cut-in and camera focus

- [ ] T068 Expand the Dark Fairy intro/defeat cut-ins with full-screen impact VFX.
  - Owner/reviewer: Duy (boss presentation); the user reports Duy approved this extension on 2026-11-10.
  - Scope: update only `scenes/enemies/darkfairy/darkfairy_cinematic.gd` to add full-viewport elemental flash/impact framing for intro and defeat beats and make the single defeat slash cross the viewport. Preserve the split-boss presentation, title, pause flow, boss AI, damage, HUD style/layout, and all shared/player VFX.
  - Acceptance: the intro impact and defeat hit visibly affect the full screen, with readable boss title and one full-width slash; overlays fade/clear when each cut-in ends and do not intercept input.
  - Validation: inspect full-rect anchors, CanvasLayer order, per-phase opacity/lifetime, slash viewport bounds, and cleanup; run `git diff --check`. Godot visual review remains pending unless explicitly requested; retain unverified visual claims as open.
- [ ] T069 Give Lightning skills distinct SFX using local audio assets.
  - Owner/reviewer: Bao (Player skill/audio presentation).
  - Scope: update only `scenes/player/battle_vfx.gd` sound routing/helper to assign different checked-in clips and pitch/volume profiles to `active_lightning_1..4`, `ultimate_lightning_1..2`, and `lightning_hit`. Preserve non-Lightning routing and all gameplay/VFX behavior. No Lightning-labeled audio files are present in the current SFX pack, so use varied existing spell/impact samples and record this limitation.
  - Acceptance: each Lightning skill and hit reaction no longer routes through one identical clip/profile; effects still clean up after playback and missing files remain safe.
  - Validation: verify every Lightning ID has an explicit path/pitch/volume mapping, confirm every referenced asset exists, compare unchanged non-Lightning cases, and run `git diff --check`. In-game listening is pending; sound fit and loudness remain unverified until heard in context.
- [ ] T070 Center the Dark Fairy in the paused intro and defeat cut-ins.
  - Owner/reviewer: Duy (boss presentation and camera behavior); the user reports Duy approved this extension on 2026-11-10.
  - Scope: update only `scenes/enemies/darkfairy/darkfairy_cinematic.gd` to calculate a temporary camera translation in the view plane that places the boss at viewport center, interpolate into/out of that framing during existing intro/defeat beats, preserve camera orientation/FOV animation, and restore the exact saved global transform and pause state on finish/abort. Do not change `camera_rig.gd`, stage scenes, Player camera behavior, camera shake/orbit, gameplay or boss behavior.
  - Acceptance: both cut-ins frame the boss at screen center while zooming, camera orientation is unchanged, and the exact prior camera transform/pause state are restored on all completion/fallback paths.
  - Validation: inspect perspective projection/depth guards, camera framing interpolation, process-while-paused behavior, and exact transform/pause restoration; run `git diff --check`. Constitution requires Godot playtests for camera changes; those runtime checks remain pending and T070 stays open until recorded.
## B2 respawn, enemy clear, and B3 gate follow-up

- [ ] T093 Make F9 New Game reach the existing reset path while gameplay UI is focused or paused.
  - Owner/reviewer: Bao (pause/input UI); user reports F9 leaves the B2 save intact. Scope: `ui/pause_menu.gd` and cumulative records. Preserve GameManager/SaveSystem, stage, enemy and map ownership boundaries and current working changes.
  - Acceptance: a single F9 press in gameplay or pause calls `GameManager.new_game()` once and marks the event handled; key rebinding may still capture F9 without starting a new game. Existing `new_game()` clears the save and B2 flag and returns to the first stage. No unrelated controls change.
  - Checks: static event-route review, save/reset code inspection, diff check; Godot input/playtest for gameplay, pause, binding capture, and cleared B2 flag before runtime acceptance. No user save will be altered during source review.
  - Status: UI event route implemented; static review completed. Godot input/playtest and Bao acceptance remain pending.

- [ ] T071 Fix checkpoint recovery from the standalone B2 scene and unlock the B3 door only after B2 enemies are cleared.
  - Owner/reviewer: Lam / Quan for basement scenes and shared checkpoint routing; Duy review for consuming the existing EnemyZone clear signal; user clarified and reports the clear-to-open rule is already agreed. Treat this as relayed agreement, not direct reviewer sign-off.
  - Scope: `scripts/autoload/game_manager.gd`, `levels/objects/checkpoint/checkpoint.gd`, `levels/level_1/basement_b2.tscn`, `levels/level_1/basement_full.tscn`, and a small B2-local progress bridge. Canonicalize exact standalone B2 checkpoint touches to the integrated `b2_start` checkpoint without changing legacy-save migration. Configure the currently active B2 EnemyZone for a finite three-defeat clear (matching its existing max-enemy capacity); ignore the unconfigured zone with no enemy scene. Aggregate every configured B2 zone's existing `cleared` signal, persist one `b2_cleared` flag, and unlock a locked B2→B3 door in both the standalone and integrated B2 scenes. Allow B3 path/UID loading only when that flag is set. Preserve old-B3 saved-checkpoint refusal and all non-B3 routes.
  - Acceptance: touching the standalone B2 checkpoint stores the canonical integrated B2 checkpoint; after death, the player reloads at B2 with full health. B2 spawns a finite group of three enemies total in the active zone; killing all configured B2 groups stops their timers and persists `b2_cleared`. Before that flag, the B2→B3 door stays locked and direct B3 stage changes are refused. After clear, the door opens and its transition lands at `b3_down`; clearing persists across death/reload. Legacy invalid/B3 checkpoint recovery remains blocked.
  - Validation: inspect checkpoint canonicalization vs unchanged legacy-save migration, finite zone thresholds and empty-zone handling, aggregate clear/persist-once path, door guard and B3 spawn routing; run `git diff --check`. Godot playtests must cover standalone-B2 checkpoint/death, finite kills, locked-before-clear, open/transition-after-clear, integrated-B2 behavior and reload persistence. They remain NOT RUN until explicitly requested; no runtime acceptance is implied.
  - Implementation status: source changes are in place; static review and `git diff --check` are recorded in `validation.md`. Runtime checks remain pending, so T071 stays open.

## Focused Skill Tree scale and learn-confirmation follow-up

- [ ] T072 Restore the elongated Skill Tree presentation and require confirmation before learning or upgrading a selected node.
  - Owner/reviewer: Bao (Skill Tree UI; user-requested restoration). No shared progression or combat systems are changed.
  - Scope: `ui/skill_tree_layout.gd` and `ui/skill_tree_node.gd`. Restore the documented 110% initial graph zoom, spread the weapon-tree levels further along its vertical axis, and keep nodes/links within the graph area. Hover continues to show details. Clicking a node only selects it; show a contextual action button in the left description panel. Only that button may invoke existing form, skill, evolution, character-upgrade or ultimate-selection callbacks. Disable the button when existing purchase eligibility says the action cannot run. Preserve all costs, thresholds, IDs, progression rules, descriptions, graph links, pan/zoom and tab behavior.
  - Acceptance: tree levels use more of the available graph height and open at the documented 110% zoom without obscuring the left description or zoom controls; hovering shows details and does not spend SP; clicking any actionable node selects it and reveals its correctly labeled left-side action button without spending SP; confirming performs the same existing action once, and unavailable actions remain disabled. Node selection and hover descriptions remain understandable when moving between nodes.
  - Validation: inspect graph ratio bounds/zoom and node clipping, hover/selection state, all existing callback call sites, action eligibility, and confirm-only invocation; run `git diff --check`. Godot visual/input playtesting remains NOT RUN unless requested; keep T072 open until reviewed in game.
  - Implementation status: code is in place; static review and whitespace check are recorded in `validation.md`. Godot visual/input verification remains pending, so T072 stays open.

## Player skill speed and gravity follow-up

- [ ] T073 Make Player skill animations play about 20% faster and slightly increase Player gravity.
  - Owner/reviewer: Bao (Player skill presentation and movement; user-requested tuning).
  - Scope: `scenes/player/states/skillstate.gd`, `scenes/player/battle_vfx.gd`, and `scenes/player/player.tscn`. Apply a 1.2 playback scale to Player skill attack/throw animations and spawned PixelFX/PVFX sprites. Match cast-state duration to the accelerated animation, restoring the prior AnimationPlayer scale when the state exits/finishes. Raise only Player's inherited gravity from 24 to 26 via the Player scene override; do not alter BaseCharacter's shared default.
  - Acceptance: active skill attack/throw and spawned battle VFX animations play about 20% faster; cast state ends in step with its accelerated clip; existing skill cooldowns, damage, status timers and timer-based VFX loop lifetimes stay unchanged. Player gravity becomes 26 while enemies retain the shared 24 default. No other movement values change.
  - Validation: statically inspect speed-scale setup/restoration and cast duration math, VFX sprite assignments, and Player-only gravity override; run `git diff --check`. Constitution-required Godot skill playback and jump/fall/stair/dash checks remain NOT RUN; keep T073 open pending runtime verification.
  - Implementation status: source changes are in place; static review and whitespace check are recorded in `validation.md`. Skill playback and movement runtime checks remain pending, so T073 stays open.

## Locked-door dialogue crash follow-up

- [ ] T074 Fix the `door_locked` dialogue crash caused by Conversation calling talk APIs that Player does not implement.
  - Owner/reviewer: Bao (Player-facing dialogue integration). Keep the change in `scripts/conversation.gd` and `scenes/player/player.gd`; do not alter Door, Dialogic, BaseCharacter, or shared input systems.
  - Scope: implement the Player talk state expected by Conversation, including movement restoration and `can_interact()` behavior used by `InteractiveArea3D`; pass input through to Dialogic while a timeline is active; guard optional partner talk calls so generic BaseCharacter instances without those methods do not crash. Use the active Dialogic timeline as the global duplicate-dialogue guard.
  - Acceptance: interacting with a locked door no longer accesses a missing Player property/method; `door_locked` starts once; Player movement/input is unavailable during the timeline and previous movement-enabled state is restored afterward; an interact press during dialogue is available to Dialogic; absent optional partner talk methods do not cause invalid access.
  - Validation: inspect Conversation call sites, Player talk lifecycle, `can_interact()` input handoff, movement restoration, and safe optional partner calls; run `git diff --check`. Godot parse/runtime reproduction is not run unless requested; keep T074 open until the reported locked-door interaction is verified in game.
  - Implementation status: `Conversation` and Player talk support are implemented; static review and `git diff --check` are recorded in `validation.md`. The reported locked-door flow remains unverified in Godot, so T074 stays open.

## B2 clear-gate bug follow-up

- [ ] T075 Fix the inactive B2 enemy zone inheriting a default enemy scene and preventing the clear flag from being set.
  - Owner/reviewer: Lam / Quan for basement scene configuration; this corrects the existing T071 clear-to-open implementation without changing its agreed rule.
  - Scope: explicitly set `enemy_scene = null` on the unused `EnemyZone_B` instance in `levels/level_1/basement_b2.tscn` and `levels/level_1/basement_full.tscn`. Preserve `EnemyZone_A`'s three-defeat threshold, the `b2_cleared` gate, and all other B3 route checks.
  - Acceptance: the unused zone no longer spawns inherited crabs or invalidates the progress bridge; defeating the three configured B2 enemies sets `b2_cleared`, opens the B2→B3 door, and allows its transition to `b3_down`.
  - Validation: inspect the base EnemyZone default and both B2 instance overrides, progress bridge's configured-zone selection, and unchanged GameManager/door gate; run `git diff --check`. Godot parse and kill/door transition playtests remain NOT RUN; T075 stays open pending runtime verification.
  - Implementation status: both unused B2 zone instances now explicitly override `enemy_scene` to `null`; static review and whitespace check are recorded in `validation.md`. The in-game clear-to-tele flow remains unverified, so T075 stays open.

## Ultimate cut-in impact frame and Skill Tree readability follow-up

- [ ] T076 Make the Player ultimate impact frame fill the viewport and improve Skill Tree readability.
  - Owner/reviewer: Bao (Player ultimate presentation and Skill Tree UI). No shared/boss VFX helper or progression system changes.
  - Scope: in `scenes/player/ultimate_cinematic.gd`, play the existing PixelFX `impacts/impact-frame` animation as a viewport-sized CanvasLayer sprite, maintaining its aspect ratio while covering the viewport and removing it with the cinematic. In `ui/skill_tree_layout.gd` and `ui/skill_tree_node.gd`, raise the initial graph zoom from 110% to 115% and enlarge node icons, circles, and labels for readability. Preserve timing, camera, title, impact bands, cleanup, all skill-tree data and callbacks, and user pan/zoom controls.
  - Acceptance: all Player ultimate cut-ins display the existing impact-frame animation across the full viewport at supported aspect ratios; it remains visible above the cinematic bands/flash, does not cover the title, and is cleaned up on finish or abort. The Skill Tree opens at 115%; icons, nodes and labels are visibly larger without obscuring neighboring nodes, the description panel or zoom controls; existing selection, confirmation, pan, zoom and progression behavior remain unchanged.
  - Validation: inspect the impact atlas/manifest frame size and timing, viewport cover-scale and resize handling, draw order and lifecycle cleanup; inspect node draw bounds/readability and confirm callback/eligibility wiring is unchanged; run `git diff --check`. Godot visual checks for all ultimate cut-ins and supported Skill Tree viewport sizes are NOT RUN unless requested; keep T076 open pending runtime review.
  - Implementation status: source changes and static review are recorded in `validation.md`; viewport and Skill Tree runtime visuals remain unverified, so T076 stays open.

## Lightning active-skill 2/3 mechanic rework

- [ ] T077 Replace Lightning 2's cone with a line strike and Lightning 3's area strike with a timed chasing clone.
  - Owner/reviewer: Bao (Player skills and Skill Tree). Use existing Enemy freeze/hurt APIs and GridPathfinder; do not change Duy's Enemy AI or shared navigation.
  - Scope: update `scenes/player/player.gd`, add a Player-local `scenes/player/lightning_clone.gd`, and update the two Lightning skill descriptions in `ui/skill_tree_layout.gd`. Lightning 2 fires along a 1.6 m line to 7 m (+1 m per `evo_lightning_chain` rank), deals the existing 2× skill damage, retains its existing 0.45 s lock (+0.2 s/rank) and 7 s cooldown, selects the first living valid enemy on the line, then teleports the Player to a collision-safe point behind that enemy. If no safe landing point exists behind the target, deal the hit and skip teleport. Lightning 3 summons a copy at the cast point for 5 s; it chases the nearest living enemy with the existing GridPathfinder, performs a basic box attack every 1.2 s using current normal attack damage, then explodes at its last position in the existing 3 m radius for 3× skill damage (+1× per `evo_lightning_storm` rank), applying the existing 0.6 s movement lock. Keep its 9 s cooldown. Preserve IDs, unlock/cost/evolution rules, other Lightning skills, SFX, and unrelated mechanics.
  - Acceptance: Lightning 2 draws a directed bolt along the straight path, damages only the first living eligible enemy within range/line width, and moves the Player behind that target without placing the Player inside blocking collision; failed landing leaves the Player in place. Lightning 3 visibly summons a tinted Player copy, reselects targets as enemies die, chases reachable enemies using the existing pathfinder, attacks no faster than every 1.2 s with basic damage, and explodes once at 5 s with the recorded radius/damage/lock. Despawn/scene exit or Player death must not leave a clone or timer behind. The Skill Tree descriptions match both behaviors.
  - Validation: inspect line target ordering/height/width filters, single-hit/rage path, teleport overlap query and fallback; inspect clone target reselection, path agent usage, attack interval/damage source, five-second timer and exactly-once explosion/cleanup; verify both UI descriptions and unchanged costs/evolutions/SFX; run `git diff --check`. Godot parse and playtests for beam targeting, blocked teleport, clone chase/attacks, final blast, death and stage exit remain NOT RUN unless requested. Keep T077 open pending runtime validation; no reviewer sign-off is claimed.
  - Implementation status: Player-local beam/teleport helpers and a five-second chasing clone are implemented; both Skill Tree descriptions and review records are updated. Static review and `git diff --check` are recorded in `validation.md`; Godot parse and gameplay checks remain unverified, so T077 stays open.

## Book-integrated Skill Tree presentation (2026-11-12)

- [ ] T078 Blend the T-menu Skill Tree into a coherent antique spellbook.
  - Owner/reviewer: Bao (Skill Tree presentation). User-authorized UI scope only; no shared gameplay, save, map or progression changes.
  - Scope: `ui/skill_tree_layout.gd`, `ui/skill_tree_graph.gd`, `ui/skill_tree_node.gd`, optional local folio decoration, and cumulative task/validation/changelog records. Preserve pre-existing T072/T076/T077 changes.
  - Acceptance: static and animated book use identical frame geometry; text, graph, controls and confirmation stay on their respective paper pages; warm ink/bronze styling and active chapter indicators are consistent. Opening, turning and closing hide/reveal page ink coherently, prevent interaction during transitions, handle rapid T/Escape without stranded pause/HUD state, and retain selection-before-confirm, costs and callbacks. Default zoom remains 115% with clipped pan/zoom inside the right page.
  - Checks: focused Godot UI-only preview with isolated user data, render both chapters and selected descriptions, exercise transition interruption and confirm-only actions, check representative aspect ratios and `git diff --check`. Record stubbed UI checks separately from actual gameplay integration and reviewer acceptance.
  - Status: implemented. Godot 4.7.2 isolated UI scene passed 103 assertions with no script/runtime errors in the final run; rendered both chapters, four forms, selected descriptions and 4:3/16:9/ultrawide sizes. Real T/Escape/mouse input, confirmation gating, all 56 frame bounds, interrupted transitions and pause/HUD restoration passed against fixture stubs. Main-game integration and Bao visual acceptance remain NOT RUN/pending, so the task stays unchecked; see validation.md.

## Free orbit gameplay camera (2026-11-12)

- [ ] T079 Replace the fixed camera with a collision-aware free orbit camera.
  - Owner/reviewer: Bao (Player camera/input integration). User explicitly requests the rework and selects mouse-look with held Alt releasing the cursor. Shared CameraRig is consumed by Stage; preserve its target, Camera3D child and snap_to_target API. Map/AI/save code and the pre-existing Dark Fairy scene diff are excluded. No teammate sign-off claimed.
  - Scope: camera rig script/scene; Player-local movement, dash, carry, skill aim and sprite-facing integration; focused camera regression fixture and these cumulative records.
  - Acceptance: 360-degree yaw, clamped pitch, wheel zoom; mouse capture releases for Alt, pause/menu, dialogue, focus loss and removal. Camera contracts immediately before world collision, including thin walls/corners/floor/ceiling, and extends smoothly; target is excluded. Follow and teleport do not sweep from old stage positions. WASD/dash/carry/aim follow camera yaw without changing speeds/damage or enemy code. Paused cinematics retain camera control. No collision-free viewpoint is promised when the target itself is embedded in solid geometry.
  - Checks: isolated Godot physics/input regression fixtures, rendered obstacle scenarios, production scene playtest in a disposable copy with isolated save data, whitespace/diff review. Keep manual feel/full-map acceptance and any unexercised integrations explicit.
  - Status: scope recorded before implementation; checks pending.
  - Final status (2026-11-12): implemented and verified by 104 rendered camera physics/input assertions plus 20 actual-basement/Player/UI integration assertions. Reviewed spawn/side/obstructed-rear screenshots; fixed Compatibility alpha fading for Player, sword and foreground non-solid checkpoint markers. Stage, map/AI/save code and pre-existing Dark Fairy edits preserved. Manual feel, all-map traversal, real carry/combat/respawn/cutscene acceptance and reviewer agreement remain pending; keep unchecked. Full-copy runtime retains UID fallback and shutdown resource diagnostics, explicitly recorded in validation.md.

## Embedded Game mouse-look regression (2026-11-12)

- [ ] T080 Restore continuous mouse-look in Godot's embedded Game view.
  - Owner/reviewer: Bao (camera input); user reports no mouse orbit and confirms embedded Game. No map, AI, save or editor-setting changes authorized or needed.
  - Scope: CameraRig input/focus lifecycle, camera regression fixtures, cumulative task/validation/changelog records. Preserve T079 and existing dirty files.
  - Acceptance: native mouse movement rotates the actual basement camera in embedded Input mode; cursor capture recovers on entering Game, Alt releases/reacquires, Escape releases until a gameplay click, menus/dialogue/death still block orbit. Standalone input and wall/corner regression checks remain passing.
  - Validation: reproduce in original embedded editor, diagnose input/focus, run isolated rendered suites, then repeat native embedded mouse input. Synthetic input alone is insufficient acceptance for this regression. Status: implemented; 106/106 rendered camera and 23/23 actual-basement synthetic-input checks pass. Native embedded mouse after final edits and reviewer feel remain pending; keep unchecked.

## Free-orbit VFX projection (2026-11-13)

- [ ] T081 Keep existing Bao-owned combat/skill VFX readable while the camera orbits.
  - Owner/reviewer: Bao (Player battle VFX). User requests retuning old VFX for the new view. Preserve slash and ice shield/cast ring implementations; no enemy, map, save, skill damage or timing changes.
  - Scope: world projection of existing PixelFX/PVFX combat and spell overlays, camera-aware orientation/size, targeted verification and cumulative records.
  - Acceptance: an active effect remains attached to its world hit/cast point as camera yaw/pitch/distance changes; screen direction follows projected world direction; effects hide behind the camera and reappear when visible. Existing sheets, colors and lifetimes remain intact. Screen-space cinematic impact remains unaffected.
  - Checks: Godot rendered multi-angle effect fixture and actual-basement smoke, source/asset preservation and git diff review. Status: implemented; 6/6 rendered projection and 23/23 actual-basement integration assertions pass. Manual multi-form visual and reviewer acceptance remain pending; keep unchecked.

## Aimed skills and ultimate silhouette (2026-11-13)

- [ ] T082 Add held-skill aiming and improve Player combat presentation.
  - Owner/reviewer: Bao (Player combat, skill input and VFX placement). User authorizes this scope. Preserve slash and ice-shield effect implementations, map, enemy and save systems; no teammate agreement is asserted.
  - Scope: quick skill tap casts normally on release; holding skill for 0.3 s shows a centered reticle, and release casts directional skills through the camera's center hit point. Keep movement and mouse orbit usable during aiming. Move the floating blade behind the Player during the ultimate cinematic pose and restore it afterward. Raise Player-spawned slash effects slightly. Add focused checks and cumulative records.
  - Acceptance: tap still throws/casts with existing facing rules; hold shows a noninteractive centered reticle and sends projectile/line/cone skills toward the viewed world point, including height for projectiles; releasing or cancelling clears the reticle without a stuck cast. Collision in the sightline determines the target. Ult blade no longer overlays the Player in the cut-in and returns to its former pose; slash visuals sit higher without changing hitboxes, damage, timing or effect assets.
  - Checks: Godot rendered gameplay fixture for tap/hold/release, aim point and obstruction; visual cut-in and slash smoke when feasible; diff/asset review. Native embedded input and Bao visual acceptance remain separate from scripted checks.
  - Status: implemented; 36/36 rendered actual-basement/Player integration assertions pass in isolated Godot 4.7.2, including quick cast, 0.3 s reticle, blocked sightline, 3D projectile direction, dialogue/pause cancellation and blade pose/restore. Reticle and blade screenshots were inspected. Native embedded input feel, all skill forms, full ult cut-in and slash visual acceptance remain pending; keep unchecked.

## Shoulder camera while aiming (2026-11-13)

- [ ] T083 Make the held-skill aim view smaller and unobstructed by the Player.
  - Owner/reviewer: Bao (Player camera/skill UI). User supplies an over-the-shoulder reference and requests a smaller crosshair plus camera/character reframing. CameraRig is shared with Stage; preserve target, Camera3D, snap_to_target and normal orbit/collision contracts. No map, enemy, save, input-map or unrelated VFX changes; no teammate sign-off claimed.
  - Scope: scale down the existing reticle; while hold aim is active, bring the camera to a collision-aware shoulder position so the Player appears to the left of the centered reticle. Return smoothly on release/cancel. Keep center-ray skill aim aligned with the moved camera and retain existing movement, mouse orbit, zoom setting, skill damage/range and 0.3 s threshold.
  - Acceptance: aimed Player sprite does not cover the center reticle at representative yaw/pitch/zoom; the center ray and projectile use the reframed Camera3D; lateral/boom wall obstruction keeps the lens outside solid collision; release, dialogue and pause restore normal framing without a stuck offset. Quick taps never enter shoulder view.
  - Checks: rendered isolated camera physics and actual-basement gameplay fixtures, screenshot inspection at normal/aimed framing, diff/resource review; native embedded feel and Bao visual acceptance remain distinct.
  - Status: implemented; Godot 4.7.2 rendered isolated rig fixture passes 115/115 checks, actual-basement/Player integration passes 40/40. Final aim screenshot inspected. Native embedded Game feel, representative map locations and Bao visual acceptance remain pending; keep unchecked.
## Straight elemental orbs (2026-11-13)

- [ ] T087 Clear the Player silhouette and raise the default skill aim point slightly.
  - Owner/reviewer: Bao; user authorizes Player aiming and projectile presentation. Preserve all existing uncommitted work, projectile gameplay and wind return behavior.
  - Scope: use shared normalized aim point at (0.5, 0.42) for hidden/visible aiming and camera ray; render existing orb sheets as depth-tested 3D sprites instead of foreground CanvasLayer overlays. No camera rig, map, enemy, slash/shield or source sheet changes.
  - Acceptance: visible reticle and actual ray coincide above screen center at multiple resolutions; quick and held casts use the same target; Player/world geometry occlude orbs behind them, orb remains correctly anchored/oriented as camera changes, and previous flight/range/wall/element/wind checks still pass.
  - Checks: rendered Godot aim/projection/occlusion fixture and screenshots plus orb regression. Native full-stage feel and reviewer acceptance remain pending.
  - Status: implemented; final Godot 4.7.2 Compatibility fixture passes 89/89 checks, including raised ray/reticle alignment at three viewport sizes, quick/held target agreement, 3D depth flags and rendered pixel occlusion. Screenshot inspected. Native full-stage feel and Bao acceptance remain pending; original full-basement fixture blocker updated to the raised ray but full fixture not rerun. Existing UID fallback/shutdown diagnostics remain.

- [ ] T086 Replace neutral/fire/ice/lightning returning dagger with a straight elemental orb; preserve wind.
  - Owner/reviewer: Bao; user authorizes Player projectile behavior and associated VFX/UI wording. Preserve prior parry work, enemy/map/save systems and slash/ice shield assets.
  - Scope: separate orb scene/script reusing existing projectile speed/range/wall query and HitArea damage; pixelfx plasma-shot exports with neutral-white and elemental palettes; first-skill routing and matching UI names/descriptions. Internal skill IDs, costs, cooldowns, damage/status upgrades and higher skills remain intact.
  - Acceptance: neutral casts show a white orb, fire/ice/lightning show their element; travel along the initial 3D aim without return/homing, expire at existing range or wall, and retain existing hit callbacks. Wind still spins/returns/catches, hides/restores blade and receives return upgrades. New orbs never suppress the equipped blade or reset hit monitoring for a return pass. Visual nodes clean up with projectile.
  - Checks: inspect rendered exports, pixelfx checks, Godot fixture covering routing/aim/range/wall/hit callbacks and wind regression, rendered snapshot. Native gameplay feel and Bao acceptance remain pending.
  - Status: implemented; inspected all four exported contact sheets and rendered in-engine screenshot. Godot 4.7.2 headless passes 73/73 checks; final Compatibility renderer fixture passes 77/77 including HUD/Skill Tree names/icon. Stock pixelfx check passes without warnings. Native full-stage input/combat feel and Bao acceptance remain pending; keep unchecked. Existing UID warnings and shutdown retained-object/resource diagnostics remain.

## Successful parry feedback (2026-11-13)

- [ ] T085 Add gold spark burst, white contact flash and metallic sword clang on successful Player parry.
  - Owner/reviewer: Bao (Player combat/VFX); authorized by the user's request. No enemy, map, slash, ice-shield or shared gameplay-rule changes.
  - Scope: export existing pixelfx impacts/parry with metadata/attribution, add a BattleVFX helper and existing Sword Parry sound mapping, invoke only in the successful state transition, extend the parry regression fixture.
  - Acceptance: one burst and one SFX per successful parry; none on entering, missing or retrying an already successful parry. Contact sits in front of Player toward attacker, with facing fallback, and stays anchored during camera orbit. Assets/nodes clean up; HP, enemy reaction, window and recovery remain unchanged; SFX respects settings bus.
  - Checks: inspect exported contact sheet; Godot parry fixture for success/miss/duplicate/cleanup and existing enemy behavior; diff review. Native visual/audio feel and Bao acceptance remain pending.
  - Status: implemented; pixelfx check passes, exported contact sheet inspected, Godot 4.7.2 headless regression passes all seven enemies plus miss/duplicate/orbit/cleanup checks. Native visual/audio feel and Bao acceptance remain pending; keep unchecked. Existing UID warnings and shutdown retained-object/resource diagnostics remain.

## Menu cursor and implicit camera aim (2026-11-13)

- [ ] T084 Show the cursor throughout Skill Tree and aim every directional skill through the camera center.
  - Owner/reviewer: Bao; user authorizes Player, camera and Skill Tree UI changes. Preserve existing dirty work, map/AI/save and skill balance.
  - Scope/acceptance: explicitly visible cursor during opening/open/closing menu, restore gameplay capture on close; quick and held casts use an invisible camera-center target rather than movement/facing, with the visible reticle/shoulder view still gated by 0.3 s hold. Projectile retains 3D aim, ground skills use horizontal bearing, directional ult uses the same camera aim. No reticle is added during ordinary gameplay.
  - Checks: rendered camera and actual-basement menu/input/skill fixtures, exact visible mouse mode including initially hidden cursor, opposing actor/camera directions, projectile trajectory, hold/pause regressions and diff review.
  - Status: implemented; Godot 4.7.2 rendered camera 115/115 and actual-basement integration 42/42 assertions pass. Menu is explicitly VISIBLE from hidden cursor; quick projectile follows center target despite opposite facing/lateral movement. Native embedded cursor feel, per-skill combat review and Bao acceptance remain pending; keep unchecked.


## Audit refresh — 2026-11-13 (documentation and verification only)

Baseline: `feature/playercontrolandmap` / `42471e4c`. See
[whole-project state](../../docs/project-current-state.md) and
[audit test matrix](../../docs/project-audit-validation.md). No existing checkbox is changed.

- T013 / T025 / T026: fresh checkpoint fixtures 54/55, interaction 25/26, recovery 45/55.
  BUG-003 is not reproduced in current rendered captures, but two HUDs (BUG-008) and
  B2 support/visibility (BUG-005) prevent full acceptance. Six recovery failures are
  obsolete camera=Player expectations after T079; four B2 support failures are real.
- T034 / T035–T040: BUG-004 not reproduced at six legacy coordinates; changed geometry
  makes old measurements insufficient. No ceiling/containment/route task is marked done.
- B1 enemy-drop/chest follow-up (commit `22ad2661`, no dedicated task ID in the old list):
  genuine end-to-end BLOCKED by Pelican missing damage receiver (BUG-007). API-only
  chest/unique-pickup dedup passes do not prove this flow. T070 remains boss framing,
  not rewards.
- T071 / T075: actual B2 three-defeat count, SP pickup/save/reload, persistent clear flag,
  stopped reload timer, door→B3 arrival and death→B2 routing now have bounded headless
  evidence. Recovered B2 is hidden (BUG-005); native full combat/route/reviewer acceptance
  remain open. No claim that B1 persistence or the whole wave contract is satisfied.
- T077: clone spawns at caster in diagnostic; direct active-skill invocation smoke passes.
  Nearest reachable target/chase/attack/explosion behavior across floors remains NOT RUN.
- T079–T084: current rendered rig 115/115, VFX 6/6, actual-basement U 42/42 and E 42/42.
  These do not catch duplicate HUD or prove native embedded feel/all-element hit behavior.
  B2 visible-floor regression takes precedence over older all-map assumptions.

### T085 existing settings implementation — backfilled status, not new implementation

- [ ] T085 Validate the existing Esc menu and persistent settings recorded in
  `docs/esc-menu-settings.md` and already present in HEAD.
  - Owner/reviewer: Bao; no teammate approval claimed by audit.
  - Existing scope: `scripts/autoload/game_settings.gd`, `ui/pause_menu.gd`, project
    autoload registration and camera/HUD/SFX settings integration; source unchanged here.
  - Acceptance: pause/cursor/input ownership, config save/restart, rebind conflicts,
    apply/cancel/defaults, display rollback/layout and existing Skill Tree coexistence.
  - Audit evidence: rendered settings 53/53, separate restart 2/2; GPU shader-init/UID/
    shutdown diagnostics retained. Native keyboard/mouse feel, audible mixer check,
    platform coverage and reviewer acceptance remain NOT RUN. Keep unchecked.

No repair implementation begins until the user chooses scope. BUG-005/006 map integration
is the first proposed group, followed by BUG-007 enemy damage and BUG-008 HUD ownership.


## T086 checkpoint visibility/recovery repair — current user scope, 2026-11-13

- [ ] T086 Diagnose and repair B1/B2 checkpoint approach visibility and related BUG-005 recovery.
  - Authorization: current user explicitly permits narrow code changes for checkpoint,
    floor visibility and proven shared-manager cause. This supersedes the audit-only stop
    and does not authorize navigation, Pelican, duplicate HUD or resource cleanup.
  - Baseline: same branch/HEAD `feature/playercontrolandmap` / `42471e4c`; prior audit docs
    dirty plus pre-existing scene changes: Door_b2_up moved to (38.1885,5.973031,5) local and
    Checkpoint_b2 local Y=6. Preserve both; save full hashes/diffs before edits.
  - Owner/review boundary: Lam/Quan map/floor selector/checkpoint integration. Bao camera
    collision/Player contract stays unchanged unless runtime evidence proves a necessary
    narrow change. Shared GameManager/input are not presumed causes. No Quan/Bao approval
    or acceptance is claimed; current user authorization permits this bounded repair.
  - Supersession: T044's connector midpoint criteria apply only to actual existing floor
    endpoints. A standalone B3 door/marker is not an integrated floor-2 visibility connector.
    Current scene has B1, B1_5 and B2; layout/textures/collision/gameplay rules are retained.
    Old camera rig=Player test equality is superseded by the orbit focus_offset contract;
    support and real visibility assertions must remain strict.
  - Acceptance: approach/leave B1/B2 by normal movement at representative camera yaw/zoom;
    selector never chooses absent floor; actual supporting floor visible before F; F tint/
    feedback/idempotence/forward-only preserved; Esc Settings does not break interaction;
    connector traversal/jumps and synthetic B1/B2 startup/restart/death (including B3 route)
    retain supported movable spawn, camera obstruction and unrelated payload.
  - Checks: before/after rendered isolated diagnostic with Player/support, floor visibility,
    connector and camera/collider traces; existing checkpoint recovery with justified test
    updates and added regression assertions; preserve baseline hashes and scene edits.
    Native/manual gaps and independent bugs stay explicit. No generator/commit/push.
  - Status before implementation: diagnosis pending; no game code changed by this repair yet.


### T086 implementation / executed results

Implemented only in `basement_floor_visibility.gd`: exclude absent connector endpoints
and bound startup height fallback to existing floor metadata. No GameManager, input,
CameraRig, checkpoint resource or scene edit. Incoming scene Y6 checkpoint/door placement
is preserved; supported Spawn Y11.2 is a baseline correction, not authored by this group.
`tests/basement_checkpoint_check.gd` now uses orbit focus_offset and keeps original spawn
support assertions, adding real floor visibility checks. New reusable
`tests/basement_checkpoint_visibility_check.gd/.tscn` exercises actual walking/camera traces.

Verified: paired before/after approach126 with18 failures→0; rendered approach126/126,
checkpoint/menu/jump/B2+B3 recovery32/32, physical connector wall-jump/descent2/2,
CameraRig115/115, recovery67/67 and five rendered entry processes7/7 each. Save bytes
unchanged in process tests; unrelated nested payload/flags preserved. Raw logs/limits:
[project audit validation T086 append](../../docs/project-audit-validation.md).

BUG-005 is verified for those cases; native editor/mouse feel, full viewpoint coverage and
independent Quan/Bao acceptance remain pending, so T086 remains unchecked. BUG-006–010
remain open; general save fixture still54/55 on BUG-010. No generator/commit/push.


## T087 — explicit B3 checkpoint and return doors (2026-11-13)

- [ ] T087 Implement current user's three B3 requirements on the current branch.
  - Authorization/owners: user explicitly authorizes related scenes and shared manager;
    Lam/Quan map/checkpoint integration boundary, existing Bao camera/Player and Duy boss
    implementations preserved. No independent reviewer agreement is claimed.
  - Baseline: HEAD42471e4c, prior T086/docs plus new incoming B3 nested GridMaps/MVP library/
    tracked UID-cache edits. Hash/diff snapshot before changes; no generator/setup/branch
    change, commit/push, reset or cleanup. Keep T086 selector and B2-clear entry guard.
  - Decisions superseded: blanket B3 checkpoint/recovery refusal (old US3/T027 contract)
    now permits only new explicit-F B3 checkpoint saves with a distinct contract marker.
    Unmarked old B3 pairs remain unsupported, byte-preserved and blocked; no guessed
    fallback/migration. Current no-silent-reset request supersedes legacy B1/B2 checkpoint
    reset: known pairs normalize to their equivalent B1/B2 ID without rewriting disk.
  - Scope: disabled targetless B3 exit interaction; B3-down to the main scene's separate
    existing B2 door Spawn (not checkpoint); explicit B3 checkpoint using local detector,
    trusted rank3, save contract and startup/death recovery; focused tests and docs.
  - Acceptance: physical F door round-trip without checkpoint mutation/auto loop; no exit
    prompt/empty load; B3 nearby F activation/tint/exact feedback, no contact activation;
    repeat current no write/feedback restart; lower B1/B2 refused; B2-clear guard retained;
    B3 death/restart and B3-active return-to-B2 death/restart restore supported B3 Spawn,
    camera/floor; Settings roundtrip and payload/SP/flags preserved. Old unsupported B3
    save cases held unchanged, no reset/delete; current valid B1/B2 and T086 regressions.
  - Plan: reuse Door_b2_up/Spawn as dedicated arrival, verify surface and trigger clearance;
    do not invent map coordinates or alter incoming layout/library. Inspect before editing.
    Runtime/engine/isolation evidence and exact included files recorded cumulatively.
  - Status at scope record: implementation and runtime acceptance pending.

### T087 implemented / executed evidence

Implemented four gameplay files: B3 scene wiring; opt-out targetless Door interaction;
checkpoint identity/idempotence; manager rank3/contract/recovery and preserved legacy IDs.
Existing measured Door_b2_up/Spawn is safe and separate from checkpoint; no placement edit.
Tests: rendered flow99/99 (bytes AND timestamp unchanged on repeated F), compatibility47/47,
fixtures59/59, recovery67/67, T086126/126; nine fresh rendered entry/restart cases pass.
B2 clear uses three actual damage/death/drop/pickup paths; SP7→10 and nested payload survive.
Old unmarked/future/invalid B3 recovery remains BLOCKED; refusal/preservation tests PASS.
Obsolete mandatory DarkFairy fixture assumption corrected; initial failure log retained.
See project-audit-validation.md T087 for raw evidence, commands and engine/isolation.
Implementation/runtime subset verified; checkbox stays open for native editor/mouse feel,
live boss interference and independent Quan/Bao/Duy review (NOT RUN, no agreement claimed).
No setup/generator, branch change, commit/push; T086 and incoming geometry/library preserved.

## User-authorized EXP progression — 2026-11-17

Scoped tasks, approved balance and ownership/review boundaries: `docs/exp-progression-2026-11-17.md`. This Player progression request does not complete unrelated basement tasks.

EXP outcome: scoped implementation complete; focused headless/rendered 48/48 each and actual stage persistence 20/20 pass. Existing B3 walking suite remains failed/incomplete at B2 door; review and manual campaign pacing pending. Exact files/evidence/limitations are cumulative in the project-changes record and EXP scope document.

## User-authorized inventory / offhand resonance / enchant — 2026-11-17

Bao-owned Player/combat/UI implementation and necessary shared save/input integration: docs/inventory-enchant-2026-11-17.md. User approved proposed archetypes/enchant pool with temporary test values; four named slots used. I01-I05 implemented; focused headless/rendered 120/120 each, actual scene/checkpoint/death persistence 19/19, elemental-orb regression 87/87 and temporary SP-API-adapted EXP regression 48/48. Manual full-campaign feel/balance and independent review remain pending. No unrelated basement checkbox closed; drops/crafting/AI/maps/slash/ice-shield unchanged. Cumulative file-level evidence in project-changes record.

Inventory correction C02 (2026-11-17): actual equipped offhand now appears during neutral, normal elemental and upgraded elemental slot-1 casts; hide/restore on exit/interruption/death/teardown. Isolated headless/rendered each 176/176 including original 120 checks + 56 pose/lifecycle checks. C01 one-fixed-element catalog and save aliases remain pending exact user pairing; no mapping invented. See feature scope and cumulative change record. Incoming dirty UID cache preserved; no map/AI/drop edits or reviewer sign-off.

Inventory correction C01/C03 complete (2026-11-17): confirmed sword/lightning, axe/ice, spear/fire, dagger/wind; bow/throwing knife neutral. Catalog contains one entry per type, legacy variants alias canonical IDs while retaining instance/equipment/SP state and inactive paid offhand elemental ranks. Headless/rendered each 213/213; canonical-ID B2/B3 checkpoint/death/save flow 19/19. C02 actual offhand cast art retained. Details/limits and per-file evidence in feature/cumulative records; no unrelated task closure or reviewer approval.

UI polish U01-U04 (2026-11-17): Hearthmark CC0 stone/wood/parchment skin and compact inventory grid/gear strip implemented; exact source/files/license in docs/ui-assets-2026-11-17.md. User-reported Dark Fairy stale _drop_skill_points call changed to existing EXP helper with identical five-unit/source ID contract. Final isolated headless/rendered 217/217 each without SCRIPT ERROR; actual boss load and exact-once 100 EXP included. Rendered UI inspected. Full boss fight/native UI feel/independent review pending; vendor/exit warnings retained, no original cache/real save writes or unrelated task closure.

E01-E04 (2026-11-17): user atlas rows corrected to outlined lightning sword/yellow, ice axe/blue, fire spear/red, wind dagger/green. Original neutral starter Blade restored; no-inventory/new game equips it, old prototype saves gain missing Blade without losing chosen gear/SP. Non-Blade max3 active enchant types; Blade no artificial type/rank purchase cap, normal eligibility/cost/effect formulas retained. Overflow ranks inactive/preserved; partial pending offers supported. Final headless/rendered 236/236 and stage/save/death 19/19. Visuals inspected, exact files and limits in feature/cumulative record; no unrelated task/reviewer acceptance.

### W01 — weapon-specific melee attack task (2026-11-17)
- Owner: Bao (Player/combat/UI boundary); user-authorized changes to Player, main-weapon animation state and Pixelfx presentation only.
- AC: three sword strikes; three axe strikes; four advancing spear strikes; one dagger strike. Equipped weapon flies to hand and uses its own attack pose/FX; stop using the generic attack clip/slash for main-hand attacks. A held J/mouse-left charge follows the W01-W04 contract recorded in `docs/inventory-enchant-2026-11-17.md`.
- Check: inspect static state/asset wiring; focused Godot combo/charge/playtest is necessary to verify windows, launches, collision safety, target selection and cleanup. No pre-implementation runtime verification has been performed.
- Review: no enemy AI/map/skill-tree/loot/camera/slash-sheet/ice-shield edit; no external teammate agreement inferred. Existing incoming dirty cache and inventory work are preserved.

W01-W04 implementation update (2026-11-17): new state and Pixelfx paths wired to `player.tscn`; each combo/charge path and restoration/obstruction code statically inspected. Four selected JSON files parsed with frame data and pixelfx metadata; source contact sheets viewed. Scoped text-file `git diff --check` passed (line-ending notices only). No Godot parser/runtime/playtest was run, so animation visibility, repeated hit signals, nearest enemy targeting, collision behavior, damage/launch and return remain unverified. W05 pending actual Godot playtest. This group does not close unrelated basement task checkboxes or imply Bao/other reviewer agreement.

W06 (2026-11-17) supersedes automatic combo: one click/strike, single queued input,0.3s link/reset, sword3/axe3/spear4/dagger1; grip/tip-directed sprite motion with distinct stage paths and continuous joins. Bao-owned attack state only, existing empty-hand pose/FX reused. Implemented and focused Compatibility-rendered98/98 verified; initial headless93/93 predates real hurt-area assertions/empty-hand presentation. Exact runtime conditions and limitations in feature record and docs/validation/weapon-combo. Full gameplay feel/charge-target cases and independent review remain pending; unrelated basement tasks not closed.

W06 final check update:103/103 Compatibility-rendered includes five FX load assertions. Repaired missing baseline spear-sweep art in disposable copy only; preimport98 history retained. Full manual feel/review remains open.

W07 (2026-11-17) implemented and focused rendered129/129: original directional attack body replaces carry, active main/offhand pixels depth-test behind Player, dagger physical elevated out/back arcs, axe jump/downward ground-impact with vertical streak/upright shock. Keeps click combos. Full input/direction regression plus actual crab damage, physics floor/wall/ceiling/interrupt and rendered silhouette occlusion verified in disposable project. Exact diagnostics/fixture failure history and manual limits in feature/validation record; no unrelated checkboxes/reviewer signoff.

## C01–C05 — F2 camera views (2026-11-19)
User-authorized Bao Player/camera slice. Criteria recorded before implementation in docs/camera-views-2026-11-19.md. C01–C04 implemented: Top-down default / TPS / FPS cycle, per-view controls/aim/presentation, menu/visibility restoration. C05 focused rendered checks pass139/139 camera and29/29 actual Player/HUD; final three-view screenshots inspected. Full-map manual traversal/feel and independent review remain pending. Existing unrelated task status and ownership boundaries unchanged.

C06 camera cleanup repair (2026-11-19): user-reported freed cached sprite reproduced; four visibility loops now validate untyped keys before use. Focused rendered147/147 passes versus pre-fix5 failures with matching errors. Full-stage/manual/review limits unchanged; see camera feature record.

C07/C08 (2026-11-20): implemented user-requested exact FPS weapon presentation including legacy Blade normal/charged original frames, and fixed Top-down angle/distance with foreground cutaway. Focused camera154/154 and actual Player67/67 rendered checks pass; complete regular combos and fixed movement anchor covered. Manual all-map/cutaway feel, all charge/contact variants and independent review pending. See docs/camera-views-2026-11-19.md; no unrelated task closure.

C09 (2026-11-20): reported Top-down down-facing weapon ground clipping reproduced and repaired in Player depth placement. Rendered177/177 checks pass across four weapon types/four directions/four first-strike samples, preserving back ordering/TPS offset. Before/after screenshots inspected; full-map/later-combo/charge/manual-review limits remain. See camera feature record.

## M01/M02 menu T bug report — 2026-11-21
Bao UI scope requested by user; criteria recorded before implementation in cumulative project-changes record. M02 implemented: Skill Tree refuses acquiring another system's pause while allowing its own opening/closing reversal. Isolated Godot4.7.2 Compatibility actual Player/HUD/cinematic fixture passes65/65 with --pause-only: all8 ultimates, rapid T/Escape, foreign pause, abort, menu reuse and teardown. No full-map native playtest or independent reviewer agreement. M01 remains PENDING USER DESIGN CHOICE: char_heal explicitly heals on opening in existing implementation and tooltip; retirement/refund versus replacement regeneration requested, no answer yet. Existing ranks/SP/saves/heal behavior preserved. Full fixture without --pause-only intentionally includes two still-failing M01 regression expectations. No unrelated tasks closed.

M01 clarification (2026-11-21): user chose timed regeneration, preserving purchased ranks/SP. Exact interval per rank remains pending (30/20/10s versus60/40/20s offered); scope/AC recorded in project-changes. No health implementation yet; M02 remains65/65 verified.

M01/M02 final (2026-11-21): user selected1HP per60/40/20s at ranks1/2/3. M01 implemented in Player gameplay timer; opening book no longer heals, tooltip updated, existing ranks/SP/save IDs preserved. Timer pauses with game/cinematic and resets at full health/death/rank change. Full isolated rendered fixture99/99 PASS (no --pause-only), including prior65 pause checks,2 no-menu-heal regressions,24 regen boundary/lifecycle/real-time checks and8 cinematic-timer checks. Earlier pending design/known-failing M01 notes are historical and superseded. Full-map native manual playtest/independent review remain unrun; no unrelated acceptance or commit/push.

## User request — dash priority / B3 camera (2026-11-21)
Bao-owned Player combat and B3 camera setup. Implemented: weapon_attack checks dash before processing/buffering any attack phase; existing state exit restores hitbox, weapon and animation when FSM changes to Dash. B3 instance CameraRig lowers top-down distance12→10.8 and focus offset1.3→1.1; only B3 scene affected. No runtime verification run in this turn; required Godot playtest of attack cancellation and B3 ceiling clearance remains pending. No map geometry, enemies, shared camera defaults or unrelated dirty files changed; no reviewer agreement.

## Runes and flat skill bonuses — 2026-11-21 (before implementation)
Owner: Bao inventory/catalog, Player combat/skills, Skill Tree UI, and GameManager respawn integration. User authorizes six rune charms; no new armor. Lam-owned potion crafting/loot, Duy enemy implementations, maps, and unrelated save architecture remain out of scope. Existing charm save ID/equipment slot and all old item instances remain compatible.
Approved effects: rename existing charm to Bùa ma pháp and convert its +15% skill bonus to +1 flat elemental skill damage; six charm items use Amber/Binding/Blood/Brimstone/Sky/Time rune art. Values: Amber +1 burn damage per tick (one-second tick); Binding +1 second slow/freeze/stun; Blood 10% chance to heal 1 HP per attack/skill hit; Brimstone consumes itself on death and respawns the Player at 2 HP; Sky +0.5 movement speed; Time subtracts 1 second from active/ultimate cooldowns. Matching equipped main-hand element adds +2 flat skill damage; resonance enchant becomes +1 flat skill damage/rank. Affliction enchant becomes +1 status second/rank; Haste becomes -1 cooldown second/rank.
User-approved percentage conversions in current skill tree: Wind return +1 m distance and +1 m/s return speed; Gale +2 damage/rank; Ice Shatter +2 damage/rank against frozen targets; Searing Knife +1 projectile damage/rank; Parry +0.05 s/rank; Dash -0.1 s/rank; Speed +0.5 m/s/rank; Fire Rage cost 5 HP and Fire Deity cost 10 HP, retaining the existing minimum-1-HP safety floor. Ice Shield absorbs one whole incoming hit, regardless of damage size.
Acceptance: each rune is grantable/equippable from the existing P/inventory prototype and retains its static 32x32 icon; only the named rune grants its effect; old charm ID/restore works; Brimstone is consumed exactly on a successful death respawn and grants 2 HP; one shield hit leaves HP unchanged and a second hit works; matched/wrong-form skill damage is +2/0; all named former-percent bonuses use the approved flat values; retained save/slot state and other gear behavior do not regress. Runtime playtest is required for respawn per constitution. Focused inventory, Player skill/status, death/respawn and source compatibility checks are specified; no test assets/automation added here.
Unresolved: wind return currently has no implementation call sites in source, only its tree description/progression ID; record as an existing limitation, do not invent a projectile subsystem. Existing unrelated percentage probabilities such as critical chance and explicit Blood 10% chance remain probabilities.

Implementation status (2026-11-21): six rune charms added to the existing charm slot/P grant catalog; baseline charm is named Bùa ma pháp and retains its save ID. Effects implemented at the user-approved values: flat +2 skill damage for matching main-hand element, baseline charm +1 elemental skill damage, Amber +1 burn damage/tick, Binding +1s slow/freeze duration, Blood 10% chance to heal 1 HP on hit, Brimstone one-use 2-HP death respawn, Sky +0.5 movement speed, Time -1s active/ultimate cooldown. Ice Shield now absorbs one entire incoming hit. Skill Tree percentage conversions from the approved list are implemented in descriptions and formulas, plus flat haste/resonance/affliction enchant conversions.
Known unresolved: `evo_wind_return` still has no source behavior call site (only progression and description); its description now carries the approved +1m/+1m/s values but that effect isn't runtime-implemented. Existing Wind ultimate movement still uses its prior 1.5x formula. A proposed conversion of it to +3m/s was rejected by automatic approval review because that formula wasn't in the approved percentage conversion list; it was not retried or bypassed. The user can decide that separate design change. Existing critical and lifesteal probabilities remain probabilities.
Included files/purpose: `scripts/item_catalog.gd` adds rune definitions/icons, charm names and flat enchant descriptions; `scripts/inventory_state.gd` consumes equipped Brimstone; `scenes/player/player.gd` implements rune hit/status/speed/cooldown/skill-damage effects, flat approved skill formulas and one-hit shield; `scripts/autoload/game_manager.gd` carries one-use Brimstone through the existing respawn registration and saves consumption; `ui/skill_tree_layout.gd` shows approved fixed numbers; `specs/001-integrate-basement-stage/tasks.md` and `validation.md` record acceptance/status and limits; `docs/project-changes-2026-11-14.txt` is this cumulative file-level record. The source PNGs were already present under the user-provided vendor folder and were not modified.
Integration: P's existing grant-all test action now grants all six rune charms via the catalog, and existing equip/save machinery retains charm IDs/slots. No new armor, crafting/drop, enemy AI, map, slash/ice-shield presentation, or SaveSystem schema work. Runtime verification NOT RUN: no Godot playtest or test-suite run; respawn/shield/status behavior remains unverified under the constitution. Static source review, all seven icon path existence checks, and `git diff --check` passed. Vendor cache/import changes and incoming C09 `.import` files remain untouched. No independent owner/reviewer agreement, commit, or push claimed.

## Dash key, cooldown and action cancel — 2026-11-21 (before implementation)
Owner: Bao Player/input/skill states and input settings/HUD labels. Preserve current combat and stamina rules. Existing project defaults already say Q=quick item and Shift=dash; a saved settings file can override them, so migrate only the exact former swapped default pair while preserving custom bindings/secondary slots. New user request: Q stays quick item, Shift dashes; base Dash cooldown becomes 2 seconds (existing per-rank fixed Dash skill reduction remains); Shift must exit any weapon attack phase and an active skill cast animation into Dash. Cooldown/stamina are still charged through the existing DashState on entry; skill cooldown already started at cast must not be refunded. No change to projectile/effect after it has been launched.
Acceptance: fresh defaults and legacy saved swapped pair both resolve Q→quick item, Shift→dash without duplicate bindings; custom keybinds remain; Dash cooldown base is 2.0 seconds before existing rank reductions; Dash interrupts weapon combo/charge and skill cast, runs existing state cleanup, and leaves skill cooldown spent. Checks: inspect InputMap/save migration/key display; source flow for both states and cleanup; `git diff --check`. Runtime playtest of real inputs, cooldown/stamina, interruption cleanup and skill cooldown is required by feature acceptance; no added test fixture.

## Dash key and cancel — implementation status (2026-11-21)
Implemented: existing project defaults remain Q=quick item and Shift=dash; GameSettings now migrates only a saved primary pair exactly matching the former reversed defaults (dash Q / quick Shift), preserving secondary/custom bindings. Player base dash cooldown is 2.0s before existing per-rank fixed reductions. PlayerState cancels active skill aim when dash starts; SkillState now checks dash before advancing cast animation. The existing weapon attack state already checked dash before its attack phases/buffer. Dash still uses its existing stamina cost and DashState sets cooldown on entry; skill cast cooldown starts on enter and is not reset when dash exits the cast.
Files: scripts/autoload/game_settings.gd (legacy swapped-default migration); scenes/player/player.gd (2s Player base); scenes/player/states/player_state.gd (clear pending aim on dash); scenes/player/states/skillstate.gd (dash interruption/retained cooldown); ui/player_hud.gd (empty quick-slot tooltip reads the actual quick-item key); specs/001-integrate-basement-stage/tasks.md, validation.md and docs/project-changes-2026-11-14.txt (acceptance, evidence and cumulative record). No project.godot edit was needed: static inspection already showed Q for quick_item and Shift for dash in InputMap.
Static review confirms migration condition, Player cooldown initialization, dash transition and SkillState ordering; `git diff --check` passed. No Godot run, tests or physical input playtest were performed. Therefore key migration, interruption cleanup, 2s runtime timing, stamina payment and retained skill cooldown remain runtime-unverified. No settings file outside the project was modified; no SaveSystem, map or enemy change and no teammate/reviewer acceptance claimed. Existing dirty cache, vendor import and C09 .import files were left untouched. No commit/push.
## EnemyPlacement — split basement encounters and forward portals

- Scope: Lam / Quan map configuration in `basement_b1.tscn`, `basement_b2.tscn`, and `basement_b3.tscn`. The user superseded the respawn marker in the reference with fixed authored encounters. Use only Arcane, Skeleton, and Dark Fairy placements, with Undead Executioner as B2 mini-boss and Dark Fairy as B3 boss.
- Implemented: B1 has four pairs (8 total) in the northern, eastern, western, and southern areas. B2 has two pairs plus the eastern Undead Executioner (5 total). B3 has one Dark Fairy at the central boss spot. Each forward portal stays hidden and inactive until the last authored enemy's death completes. The Castle sketch serves as the arrival scene; no onward route was requested for it.
- Integration: split clear flags preserve opened portals and skip the defeated roster on return. The existing `b2_cleared` prerequisite is set after split B2 clear. B3's existing return door leads to split B2 when that split clear flag exists. The main entry scene and existing checkpoint recovery policy remain outside this scope.
- Status: implemented. See the EnemyPlacement section in `validation.md` for the Godot results and playtest limits. No independent owner approval is recorded.

- Follow-up exit decision (2026-11-22): the user asked to remove the newly added Castle link. Restored the original disabled B3 exit with its empty destination. B3 still tracks Dark Fairy defeat without a forward portal. This supersedes the Castle destination in the previous entry.

## G01–G04 — Garden integration (2026-11-23)
User-authorized scope/owners/AC are recorded before implementation in docs/project-changes-2026-11-14.txt.
- [X] G01 Connect boss-gated B3 exit and garden return, retaining checkpoint and reverse routes.
- [X] G02 Persist confirmed partial encounter defeats and completed boss across revisit/save reload; no living/phase-change false clears. Map progression adapters only; Duy AI unchanged.
- [X] G03 Reuse existing four-crop farm in garden, preserve sketch save identities, add greeting/chat/purchase-only/leave NPC. User confirms existing 1 SP/seed.
- [ ] G04 Fit dialogue/shop to viewport; rendered route, persistence, farm and layout checks; record exact limits and review status.
Independent Quan/Bao/Duy review not supplied; no prior unrelated task closed.

G01–G03 implemented (2026-11-23); G04 focused rendered verification passed 127/127,
exit 0, including actual F routes, partial/whole defeat persistence, garden farming and
four viewport sizes. Shop/dialogue screenshots inspected. Full on-foot/manual combat,
legacy sketch runtime, physical controller/mouse UX and independent review remain unrun.
See validation.md Garden / basement verification and the cumulative change record.

## G05/G06 — Garden revision (2026-11-24)
- [X] G05 Expand eight beds into32 marked independent cells, preserving old crops in first cell; Lam/Quan map scope, user authorized. Verify actual scene support, independent planting and save reload.
- [X] G06 Use Dialogic greeting/chat/trade/leave and handoff to existing seed shop; UI/farm adapter scope, user authorized. Verify actual choices, control/mouse cleanup, shop return and four viewport sizes. Independent review unrun.

G05/G06/G07 focused completion (2026-11-24):32 supported numbered cells with legacy/new
crop identity persistence, actual Dialogic choices/shop/back/leave/Escape and four viewport
sizes pass. G07 repairs both missing portrait paths with AtlasTextures from existing sheets,
adds Foxy reply, verifies actual NPC/Player speaker images and inspects both screenshots.
Final isolated Godot4.7.2 rendered157/157, exit0. Full manual traversal/controller UX and
independent review remain unrun; see validation.md and cumulative record.

- [X] G08 (2026-11-24): user requests removing cell numbers. Removed32 numeric Label3D children; preserved32 cells and their stable save keys/positions. Existing regression expectation updated. Static count/whitespace checks passed; runtime not rerun for label-only change. See cumulative record.


## N01–N05 / L01–L03 — Possession story, secret room and chest loot (2026-11-25, before implementation)
User authorizes this narrative/chest/map integration slice: Lam/Quan map/secret-wall and loot adapters; Bao inventory/EXP/camera presentation; Duy Dark Fairy dialogue hooks only, preserving combat/AI. No independent teammate agreement inferred. Incoming git status clean. No generators, source-cache edits, real saves, commit or push.
AC: N01 prison/dead fox/decayed chains intro, Có/Không choice; only Có continues, then adaptation. N02 actual B1 clear monologue, ladder camera focus, restore camera/control, persist seen flags. N03 locked B2 progression door/player exchange, no travel. N04 first Dark Fairy intro and final defeat requested text, freeze combat, preserve cinematic/phase distinction. N05 repeated player weapon hits break authored B1 secret wall and remove collision, persist opening; existing room gets chest and F-readable prisoner67 notebook with failed nine-tailed specimen record. L01 F exactly-once chest opening with all existing opening frames. L02 random1–2 current catalog items, first B1 clear chest guarantees weapon. L03 user clarified10 existing EXP points =200EXP per chest; SP via level-up only. Item/EXP drops fly into living Player. Persist rolled contents and per-drop collection so save/reload/transition cannot duplicate or lose rewards; preserve legacy opened B1 reward ID, existing save schema.
Checks: source/reference/whitespace; isolated rendered Godot actual choice/clear/boss/loot/save/reload checks and camera/wall traversal playtest. Distinguish implemented and verified behavior. Full manual combat balance and independent review remain unverified until performed.


## N01–N05 / L01–L03 — focused corrected result (2026-11-25)
Implemented user-requested slice. Godot4.7.2 official, Compatibility/ANGLE on isolated C:/Users/BaoHo/AppData/Local/Temp/ArcanaGarden-20261123, custom user directory ArcanaStory-20261125. Command: Godot_v4.7.2-stable_win64_console.exe --path <copy> --rendering-method gl_compatibility --script res://tests/basement_story_loot_check.gd -- --isolated-copy. Corrected final:61/61 functional assertions PASSED, explicit ENGINE_EXIT_CODE=0. No script/parse/Dialogue-expression error. Vendor UID text-path fallbacks and10 ObjectDB/one retained resource at shutdown remain; baseline157/157 run also retains19 ObjectDB/one resource, exit0. Native access violation in earlier new-suite runs was real and is superseded by the corrected exit0 result, not ignored.
- N01 PASSED: real Có/Không labels; Không stays at offer and cannot enable play; Có completes adaptation and releases Player/world. Actual fresh-start scene used, not real save.
- N02 PASSED: authored B1 zone-clear signals trigger story; actual camera focus/zoom and restored view/control in Top-down/TPS/FPS; clear seen flag saves. Signal fixture sets required zone defeat counts before emitting real cleared signals; full nine-kill manual combat is not claimed.
- N03 PASSED: main B2 door handler and actual F at split B2 locked exit show dialogue without travel.
- N04 PASSED: actual Dark Fairy intro hook, existing cinematic return, terminal-death dialogue before disappearance/clear, defeated clear flag and control restoration. Final-death fixture drives existing hurt handler in phase2; phase-change persistence regression checked separately by old suite.
- N05 PASSED: non-player damage rejected; five calls through actual Player HitArea.hit/HurtArea remove authored GridMap cells and physics wall; Player.move_and_collide physically crosses passage. Real nearby F reads/re-reads notebook; save/scene reload preserves opened wall and skips seen stories. This is a rendered automated actor playtest, not manual J/mouse combat/feel acceptance.
- L01–L03 PASSED: actual F/repeated F rolls1–2 items with guaranteed elemental weapon in first B1 clear chest; animation ends open and emits item count+10EXP orbs before granting. Actual flight/collection, interrupted opening/scene travel to Garden, save/load deduplication and independent secret chest all pass. Each chest gives200EXP; fresh test totals400EXP, level3/150EXP/6SP from level-ups only. All16 current catalog icons load. Legacy opened B1 reward remains empty.
- Parser regression PASSED: all five notebook text events have null speaker, labels display literal colons, B2 door resolves registered prison_door character. Source parser inspected to confirm anonymous runtime speaker creation from unescaped single-word colon. Minimal notebook case failed native before escape and exits0 afterward.
- Scene transition during active story releases Dialogic, Player, stage process mode and camera process mode. Existing map/resource references and shared player/enemy AI remain unchanged except documented adapter hooks.
Evidence: docs/validation/story-loot-2026-11-25/runtime.log; native-failure-before-fix.log, notebook-before-fix.log and notebook-after-fix.log preserve reproduction/correction; baseline-regression.log proves pre-change157/157 exit0. Five rendered PNGs possession-choice, ladder-focus, secret-notebook, chest-opening, dark-fairy-intro were visually inspected: readable dialogue/choice, authored ladder shot, notebook title, visible open chest/airborne rewards, boss portrait. Latest route/farm regression is running; final result recorded separately.
Limitations: full manual all-map traversal/physical-key combat balance, every weapon/skill against wall, controller navigation and independent Quan/Bao/Duy acceptance NOT RUN. Existing shutdown retained-resource and vendor UID warnings not repaired. No source cache or real save changes, generators, commit or push. Old basement task checkboxes and unrelated acceptance remain unchanged.


### N01–N05 / L01–L03 FINAL — 2026-11-25
Implemented and focused rendered verification PASSED after both corrections. Final source-compatible Compatibility/ANGLE runs in the documented isolated copy/custom save directory:
- tests/basement_story_loot_check.gd:61/61, ENGINE_EXIT_CODE=0; docs/validation/story-loot-2026-11-25/runtime.log.
- tests/basement_clear_portal_check.gd:158/158, ENGINE_EXIT_CODE=0; docs/validation/story-loot-2026-11-25/route-regression.log. Includes real F forward/reverse B1/B2/B3/Garden, actual enemy terminal defeat/phase distinction, partial/whole persistence through save/reloads, garden32 cells/purchases/plant/harvest, real merchant Dialogic/portraits and four viewport sizes, plus new cleared-B2 no-orphan assertion.
- Disposable12-transition B2/B3 stress: exit0; docs/validation/story-loot-2026-11-25/revisit-stress.log. Previous route-failure-before-lifecycle-fix.log retains native heap failure as reproduction, not a pass.
N01–N05 and L01–L03 requested behavior is implemented and covered by these focused checks; no unrelated feature/task closure or independent teammate agreement implied. Native failures in earlier experiments are superseded by final clean engine exits. Scene teardown no longer produces get_viewport/is_inside_tree errors in final routes. Existing vendor UID path warnings and shutdown retained-resource diagnostics remain(10 ObjectDB/1 resource story;19/1 route, matching baseline class of warning). No final SCRIPT ERROR, parse failure, Dialogue expression error or native crash. Full manual all-map/physical combat/controller UX and independent owner review remain unrun, as listed above.
Final included additions beyond first manifest: dialog/characters/prison_door.dch supplies persistent Cửa speaker; project.godot registers it; notebook escaped field colons remain visible literals; clear_portal.gd creates locked interaction only while needed and after scene readiness; tests add parser/no-orphan assertions. Evidence manifest: runtime.log and route-regression.log are final full assertion/diagnostic logs; baseline-regression.log is before-change157/157 exit0; native-failure-before-fix.log and notebook-before/after-fix.log preserve colon/speaker reproduction and corrected result; route-failure-before-lifecycle-fix.log preserves orphan regression; revisit-stress.log records12 transitions; possession-choice.png, ladder-focus.png, secret-notebook.png, chest-opening.png, dark-fairy-intro.png show inspected actual rendered UI/animation/focus/portrait. All evidence is under docs/validation/story-loot-2026-11-25. Both feature records and this cumulative file contain final status/limits. Source .godot caches, real saves, original mesh libraries, input/main-scene, Player combat/skills, enemy tuning, crafting and source artwork remain unchanged. No generators, commit or push.


## C-TPS-ZOOM — TPS default and Top-down wheel (2026-11-25, before implementation)
User authorizes Bao camera/settings presentation slice: TPS default, other views selectable, wheel near/far in Top-down. Preserve incoming N01–N05/L01–L03 dirty story/chest/scene/docs/evidence work. Scope/review boundary: scenes/camera/camera_rig.gd, scripts/autoload/game_settings.gd, related existing camera fixtures and camera/task/validation/cumulative docs. No teammate agreement inferred.
AC: new rig and missing/invalid/missing-key settings default to TPS(1); explicitly saved valid0/1/2 preferences remain selectable/persistent, existing F2 TPS→FPS→Top-down cycle remains. Top-down wheel up/down changes its distance by existing0.75m step within existing min_zoom/max_zoom(3–14m), keeps fixed yaw/pitch/follow and foreground cutaway; TPS zoom stays independent, FPS ignores wheel. Pause/dialogue/death/Alt cannot zoom. Top-down retains selected distance across view switches within same rig; existing per-scene authored initial distances remain, no new zoom save schema. Run isolated rendered actual Player/HUD input, preference/load/default, zoom bounds/control-gating/collision checks and inspect near/far screenshots. Full manual all-map feel/review remain unrun. No generators/source cache/real settings or save edits/commit/push.


### C-TPS-ZOOM FINAL — 2026-11-25
Implemented and isolated rendered verification PASSED. TPS is the export/default preference, missing/invalid/missing-key configs fall back to1; explicitly saved valid Top-down/TPS/FPS choices remain compatible. F2 cycling unchanged. Top-down wheel adjusts its own distance by0.75m in existing3–14m bounds while yaw/pitch stay fixed; existing cutaway/follow preserved. TPS has independent orbit zoom; FPS ignores wheel. Selected Top-down zoom survives switching views within the rig; each scene keeps its authored initial zoom, no new persistence schema.
Included files/purpose: scenes/camera/camera_rig.gd changes fallback/export view toTPS and handles Top-down wheel through existing gameplay/unhandled-input gating; scripts/autoload/game_settings.gd defines DEFAULT_CAMERA_VIEW_MODE=1 and uses it consistently for initialization/load/missing-key fallback, preserving valid saved modes. tests/tps_preference_check.gd checks fresh default/missing/invalid settings and all saved modes, real viewport wheel directions/clamps, angle/TPS independence, pause/dialogue/dead gates, FPS ignore and return-to-view zoom; tests/camera_views_check.gd starts actual Stage atTPS, explicitly selects optional Top-down before existing F2/FPS/Player/HUD checks, marks narrative as already seen to preserve camera-fixture scope. tests/camera_rig_check.gd updates historical default/wheel expectations and waits for physics after zoom; this standalone minimal fixture was NOT RUN in this turn. docs/camera-views-2026-11-19.md, specs/001-integrate-basement-stage/tasks.md, validation.md and docs/project-changes-2026-11-14.txt record scope, AC, file purposes, results and limitations.
Verification: Godot4.7.2 Compatibility/ANGLE, disposable C:/Users/BaoHo/AppData/Local/Temp/ArcanaGarden-20261123 with fresh custom user directory ArcanaCameraDefaults-20261125. Commands use --path <copy> --rendering-method gl_compatibility --scene res://tests/<suite>.tscn. tps_preference_check54/54, ENGINE_EXIT_CODE=0; camera_views_check68/68, ENGINE_EXIT_CODE=0. These are rendered actor/input checks, not headless-only loading. Actual Player/HUD defaultTPS, F2 other views, rear facing, TPS wall retraction, pointer aim, pause/dialogue/death switching, FPS presentation/weapon animation and stable Top-down follow pass. All new wheel assertions pass. Source whitespace check passes.
Evidence/file purposes: docs/validation/tps-default-topdown-zoom-2026-11-25/preference-runtime.log and player-hud-runtime.log contain final assertions/full diagnostics; topdown-near.png and topdown-far.png show actual controlled test-platform zoom limits; tps-default.png shows defaultTPS in actual basement. All three images visually inspected: scale changes as expected, Player visible, TPS rear framing and HUD intact. Retained existing3 ObjectDB/one resource shutdown warnings and same-state animation notices; no script/parse/native failure. Source cache and real save/settings not edited; incoming story/chest work preserved. No new AI/combat/map/collision geometry/input binding/save schema changes, generators, commit or push. Full manual all-map ceiling/zoom feel, native physical-device UX, Alt-wheel runtime case and independent owner review NOT RUN; Alt guard remains statically present in existing input flow. No broad feature acceptance or teammate agreement implied.
## G09–G12 — Garden potion brewing, Milestone 1 (2026-11-25)

- [X] G09 Add the Garden NPC Brew choice, reuse the merchant panel and verify focus, Esc, mouse and seed shop continuity.
- [X] G10 Exchange one harvested cucumber and pineapple for `healing_potion`, with one save for produce and inventory. Verify insufficient ingredients, rapid attempts, harvest after brewing and the 32×32 potion icon.
- [X] G11 Verify B inventory and the existing quick slot, Q, exact consumption, no-op at full HP, one-second HUD feedback, Continue and version-1 potion/assignment compatibility.
- [ ] G12 Former proposal to bind 2 to the quick item. **SUPERSEDED** by G16. It was blocked in Mốc 1 by the existing `active_skill_2` binding.

Lam approved this milestone. Review scope covers the merchant, farming/Inventory adapter and potion-use feedback. See the milestone spec and validation for acceptance and evidence.


## G13–G17 — Garden protection and strength potions, Milestone 2 (2026-11-25)

- [X] G13 Add two harvested-produce recipes and potion frames to Garden Brew and the v1 save flow (Lam).
- [X] G14 Integrate one-item Q/Inventory use, shield and ordinary melee damage (Lam and Bao-authorized combat points).
- [X] G15 Display timers and the shield gauge, reject duplicate use, freeze on pause and clear on death. Verify respawn, scene change and Continue.
- [X] G16 Verify Q and retain 2 for active skill slot 2 per the user's final decision.
- [X] G17 Run isolated Garden/combat checks and healing regression. Record validation and the cumulative implementation history.


## G18–G23 — Venom potion, Milestone 3 (2026-11-25)

- [X] G18 Add the fourth Garden recipe and 32×32 frame, retaining Q and the user-confirmed skill 2 binding (Lam).
- [X] G19 Implement accepted-only spending and camera-directed, terrain-checked independent throws (Lam).
- [X] G20 Implement impact merging, isolated zone clocks, manifest-based visual and enemy damage via HurtArea3D (Lam). Verify defeat, EXP and Castle EnemyZone progression through existing APIs.
- [X] G21 Implement Foxy's single pause-aware infection and HUD. Verify exact-expiry tick, overlap, death and the existing scene-reset behavior (Lam).
- [X] G22 Run isolated Garden and Castle checks including real scene death/respawn and wave isolation.
- [X] G23 Rerun the three existing potion regressions and record handoff/evidence.

## N06 — B1 ladder dialogue zoom after TPS default (2026-11-25, before implementation)
User reports the ladder focus/zoom during the B1 clear dialogue does not work. Hypothesis from current TPS default: the old fixed ladder shot used a farther camera position and a mild FOV reduction that can read as a pullback beside the closer TPS frame. Acceptance: during the actual `b1_clear` Dialogic event in fresh TPS plus optional Top-down and FPS modes, camera visibly narrows FOV toward the ladder, centers the ladder focus, and restores the exact prior pose/FOV after the dialogue. Owner boundary: Bao camera/story presentation only (`basement_story.gd` and focused story runtime fixture); no camera-rig, map, enemy, loot, or save behavior changes. Run rendered Godot checks in the disposable isolated copy, capture/inspect the ladder shot, preserve incoming dirty work; manual in-game feel remains distinct from fixture evidence.

### N06 FINAL — B1 ladder dialogue camera follow-up (2026-11-25)
Implemented `levels/level_1/basement_story.gd` ladder shot adjustment and expanded `tests/basement_story_loot_check.gd` to assert centered focus in TPS/Top-down/FPS plus exact restore. `dialog/timelines/b1_clear.dtl`, Stage/camera rig, map, enemies, save/settings and loot are unchanged. Rendered Godot 4.7.2 Compatibility run in disposable `ArcanaGarden-20261123` copy with fresh `ArcanaStory-Zoom-20261125`: 61/61 PASS, ENGINE_EXIT_CODE=0. Evidence: `docs/validation/story-loot-2026-11-25/ladder-zoom-runtime.log` and visually inspected `ladder-focus.png`. One first-run fixture-order assertion was corrected before final pass. Existing vendor UID fallback plus ObjectDB/retained-resource shutdown warnings remain; no script/parse/native failure. Manual interactive playthrough and independent owner review NOT RUN. No save/map/enemy changes, commit or push; the tracked `.godot/uid_cache.bin` already had a 07:56 UTC modification timestamp before this task and was preserved without intentional edits; no reviewer sign-off implied.

## N07 — B1 clear story gate (2026-11-25, before implementation)
User asks to gate the B1 dialogue on defeating all B1 enemies. Source review finds the adapter currently polls every direct child of `B1/EnemyZones` and waits for each `EnemyZone.is_cleared()` (its authored `clear_kills` quota), with the persistent B1 clear door flag as a completed-progress fallback. Make the all-zones condition explicit and test that one uncleared zone prevents the dialogue, then that its completion starts it. Keep the user-edited Player transform and all enemy/zone ownership files intact. Runtime check in the latest full basement scene with an isolated save. No enemy balancing, map edits, save changes or reviewer sign-off.

### N07 FINAL — B1 clear story gate (2026-11-25)
Implemented explicit all-EnemyZone completion in `levels/level_1/basement_story.gd`; no EnemyZone, enemy balance, map, door, save schema or Player spawn file edits. `tests/basement_story_loot_check.gd` proves two cleared zones do not trigger the dialogue and the last cleared zone does; it also checks camera FOV/view and Player controls after dialogue. Latest user-edited `basement_full.tscn` was copied into the isolated test project without altering its source transform. Godot 4.7.2 Compatibility result: 63/63 PASS, ENGINE_EXIT_CODE=0. Evidence: `docs/validation/story-loot-2026-11-25/story-all-b1-runtime.log`. The fixture advances real zone counters/emits their signals, not nine manual enemy kills. Existing vendor UID fallback and ObjectDB/resource shutdown warnings remain. A prior fixture over-asserted exact camera position after the follow rig resumed; final run checks restored FOV/view/controls. Main save currently resumes Garden (F5) and has possession story seen; use F6 on `basement_full.tscn` for that edited scene. Actual full combat playtest and independent review remain NOT RUN; no teammate sign-off implied. Existing tracked `.godot/uid_cache.bin` modification predates this task and was preserved. No commit/push.
## N08 — Ignore empty B1 enemy zones (2026-11-25, before implementation)
Confirmed blocker: B1 EnemyZone_B has enemy_scene = null while clear_kills = 3; it can never reach is_cleared(), so the all-zone story gate never opens. Change the story predicate to count/check only EnemyZones with an enemy scene. Test the latest full scene: empty B1 zone remains incomplete, an active zone short of quota blocks the dialogue, and it starts after the final active B1 zone is cleared. Do not alter the map's enemy assignment/EnemyZone owner system. Rendered isolated Godot validation. Preserve user Player transform and unrelated changes.

### N08 FINAL — Ignore empty B1 enemy zones (2026-11-25)
Root cause: B1 EnemyZone_B in `basement_full.tscn` has no `enemy_scene` but requires 3 kills, so it could never be cleared. `basement_story.gd` now ignores EnemyZones without enemy scenes and waits for all active zones. Test keeps this empty zone at zero kills, verifies the last active zone gate, and checks the timeline starts on its clear signal. Latest scene rendered in isolated Godot 4.7.2 Compatibility: focused 33/33 PASS, ENGINE_EXIT_CODE=0. Evidence: `docs/validation/story-loot-2026-11-25/story-b1-gate-runtime.log`. Player transform preserved; no enemy/map/EnemyZone/save implementation changes. Manual six-enemy combat playtest NOT RUN. Wider suite hit its unrelated absent `B1/ChestSpot` child in `basement_full.tscn`; focused suite passed. Existing UID/exit diagnostics remain; no teammate review or sign-off implied. No commit/push.

## N09 — Separate cheat menu, one-time camps, checkpoint rollback (2026-11-25, before implementation)
User requests the P cheat controls to leave Inventory and appear in a dedicated P menu; every `EnemyZone` camp should spawn one finite initial set with no replacement for defeated enemies; on death, restore XP and inventory to their last checkpoint snapshot while preserving unlock flags. User confirms Bao and Duy approved their respective UI/player and EnemyZone ownership changes. The active tasks record only Lam's older, bounded GameManager approval, so shared save/checkpoint changes require Lam's approval before implementation.

Acceptance: B opens the normal Inventory without any cheat tab/actions; P opens a separate cheat view and menus hand off/close cleanly. Each zone's defeated spawn slots remain defeated after death/scene reload and across Continue; still-living slots may return at their initial state under the existing stage reload model, with no enemy health serialized and no new replacements during a zone's single configured wave. On accepted checkpoint activation, capture current XP and inventory; death restores those values, keeps unlock flags and the checkpoint itself, and saves the rollback. New/legacy saves without a snapshot keep their loaded state as the initial baseline.

Planned checks: inspect scoped diffs and input/UI paths; Godot playtest B/P/Esc transitions; actual EnemyZone initial population, no replacement after kills, death/Continue persistence and completed-clear gating; checkpoint XP/inventory rollback, later checkpoint recapture and unlock preservation. Keep user changes and tracked caches intact. Lam shared-save approval remains a prerequisite only for GameManager/save state and durable camp-kill state; independent P-menu work may proceed.

N09 status update (2026-11-25): separate P-menu slice implemented in `ui/cheat_menu.gd` and `ui/inventory_menu.gd`; no runtime check yet. Durable zone-kill and checkpoint snapshot work remains pending Lam's shared-GameManager approval.
Static check update (2026-11-25): `git diff --check` reports no whitespace errors in the new menu implementation or the appended task/validation/change-log records. Source review confirms Inventory routes only B, CheatMenu routes P/Esc, and the existing `cheat_menu` action remains configured to physical P. Godot runtime behavior remains unverified.

N09 user clarification (2026-11-25): supersedes the planned XP rollback. After death, XP/level/collected-EXP state must remain as earned; only the inventory snapshot may roll back to the last checkpoint. Persistent unlock flags remain unchanged. This is an explicit correction to the original “lose everything after checkpoint” rule.

## N10 — Attack/impact SFX and responsive combo recovery (2026-11-25, before implementation)
User requests SFX for Player attack and incoming hits; after a combo ends, only attack input should be delayed while movement and other controls remain available; dash must interrupt an active attack. Bao owns these Player/combat files and the user explicitly requests this change.

Acceptance: each normal combo strike and charged attack plays a suitable attack SFX; accepted damage plays a hit SFX while invulnerable/parried hits remain silent (shield absorption may have its own/received-hit feedback once, never duplicate). Use existing licensed SFX assets and SFX bus. After combo completion, a short attack-only cooldown rejects attack presses, but movement, jump, carry, parry, skill and dash can act; movement can leave the recovery phase, and dash immediately cancels the current attack with hitbox/weapon cleanup. Dash cooldown/stamina/invulnerability rules remain unchanged. No unrelated combo damage/timing, movement speed, camera, map, enemy AI or input bindings change.

Planned checks: inspect all call sites and resource paths; Godot input/playtest for per-strike and charged swing SFX, accepted hurt/parry/invulnerability/shield paths, movement and dash during combo recovery, dash cancellation during active strike, restored hitbox/weapon, and attack-only cooldown boundaries. Preserve all incoming dirty work. No implementation or runtime result claimed yet.

N10 implementation update (2026-11-25): `player_state.gd` gates only attack starts on `attack_input_cooldown`; `player.gd` ticks the timer and plays accepted-hit feedback for Ice Shield absorption; `weapon_attack.gd` plays swing feedback on each normal/charged attack and exits completed combos to Idle with a 0.5-second attack-only cooldown. Dash priority remains first in AttackState._update, so active strikes still permit dash cancellation and its existing cleanup path. `battle_vfx.gd` maps both sounds to existing SFX assets. Static diff check passes. Required Godot runtime combat/input/audio playtest remains NOT RUN; no test added or run. N10 is implemented but not runtime-verified.

N09 latest user correction (2026-11-25): supersedes the preceding XP-retention note. Death must roll XP/level back to the most recent checkpoint; retaining XP is the bug the user wants fixed. The earlier intent to discard post-checkpoint gains is reinstated. Unlock flags remain preserved. No XP rollback code has been implemented yet; it stays within the shared GameManager approval boundary.

N09 approval/status update (2026-11-25): user confirms Lam approved the new shared save/checkpoint boundary. Proceed with a v1-compatible `checkpoint_progress` snapshot and durable defeated-slot flags inside existing `GameManager.flags`. Latest XP rule is rollback-to-checkpoint, superseding both earlier retention notes. Preserve story/unlock flags; do not serialize enemy health.

## N11 — Enemy attack and hurt SFX (2026-11-25, before implementation)
User adds that enemies also need attack and received-hit SFX. Duy's approval for enemy ownership changes was previously confirmed by the user. Acceptance: common enemy attack animations (melee, ranged, spell and dive) play an attack cue when they begin; enemy HP loss plays one hurt cue, including lethal hits, but ignored damage does not. Reuse existing SFX assets and SFX bus; no AI/attack timing/damage/map changes.

Planned checks: inspect attack animation naming across existing enemy families; statically verify the common EnemyCharacter hook recognizes those names and successful damage; Godot combat playtest for enemy attack/hurt audio, enemy death, mute/volume behavior. No implementation/runtime result claimed at planning time.

N09–N11 implementation status (2026-11-25): implemented in source, runtime verification still required. Latest user clarification: death reloads both player progress and enemy camps from the newest checkpoint. Player XP/level/collected-EXP and inventory are restored from the checkpoint snapshot; enemy defeated-slot flags are restored to their checkpoint baseline. Consequently enemies defeated after that checkpoint return on death, while camps already cleared by the checkpoint remain cleared. Other world/unlock flags are preserved. User reports Bao, Duy and Lam approved their applicable boundaries; this records the user's report, not independent reviewer sign-off.

Included implementation files and purpose:
- `ui/inventory_menu.gd` removes the Cheat tab and routes Inventory only through B; `ui/cheat_menu.gd` adds the separate P overlay and existing test/enchant actions; its generated `.uid` sidecar is retained.
- `levels/objects/enemy_zone/enemy_zone.gd` creates a finite set of spawn slots and stores defeated slots instead of replenishing kills. On stage reload, defeated slots follow the latest checkpoint snapshot.
- `scripts/autoload/game_manager.gd` captures XP/level/collected EXP, serialized inventory and defeated EnemyZone slots with each accepted checkpoint; death restores those values and preserves unrelated world flags in the existing version-1 payload/flags structure. Existing saves without a snapshot use their loaded state as the initial baseline.
- `scenes/player/battle_vfx.gd`, `scenes/player/player.gd`, `scenes/player/states/player_state.gd`, and `scenes/player/states/weapon_attack.gd` add Player swing/hurt sounds, an attack-only 0.5-second cooldown after a completed combo, and restoration to normal animation/state while movement resumes. Dash remains available during an attack through the existing first-priority dash path.
- `scripts/enemy.gd` adds attack cues on common enemy attack-animation starts and a hurt cue after accepted HP loss, including lethal hits. `battle_vfx.gd` maps those cues to existing OGG assets.
- This task entry, `specs/001-integrate-basement-stage/validation.md`, and `docs/project-changes-2026-11-14.txt` maintain the cumulative implementation and verification record.

Acceptance checklist: P menu is separate from Inventory; each camp has one finite spawn set; death restores player XP/inventory and camp defeat state from the latest checkpoint; world unlock flags remain; Player/enemy attack and hit sounds are mapped; post-combo lockout applies only to attack and dash can interrupt attacks. Implementation is present; runtime acceptance is not yet established.

N10 parser fix follow-up (2026-11-25): renamed the new `PlayerState` sound helper constant to `PLAYER_HIT_FX` so derived combat states can keep their existing `BattleFX` constant without an inherited member collision. `git diff --check` passes for the changed script. Godot parsing/runtime was not run; parser acceptance remains to be confirmed in the editor.

## N12 — B1 clear chest restore and B3 boss chest (before implementation, 2026-11-25)
User requests the B1 clear chest to appear after all active floor zones are cleared, and an equivalent loot chest after defeating the B3 Dark Fairy boss. Static source findings: `basement_floor_visibility.gd` only connects EnemyZone.cleared and never checks already-cleared zones on scene load; the active `basement_full.tscn` has a B1 ChestSpot marker. `basement_b3.tscn` uses `clear_portal.gd` for the boss terminal signal but has no `clear_reward` marker/path. `clear_portal.gd` already instantiates the existing `floor_clear_chest.tscn`, but the chest ID needs to be unique for B3. Acceptance: B1 spawns exactly one existing chest when every configured, spawnable quota zone is clear, including on reload with persisted clear state; Dark Fairy terminal defeat creates one chest at the boss reward marker, using a separate persisted chest ID. No boss AI/health/animation changes. Static diff/reference inspection and `git diff --check`; Godot runtime remains NOT RUN unless requested. Incoming changes in `basement_full.tscn` (B1/B2 enemy placements and Player transform) must be preserved.

N12 implementation update (2026-11-25): `levels/level_1/basement_floor_visibility.gd` now checks B1's configured EnemyZones after load as well as on each `cleared` signal, skips zones with no enemy scene/no finite clear quota, and avoids adding a duplicate FloorClearChest. This covers clear state restored from save where no new signal fires. `levels/objects/door/clear_portal.gd` now accepts an optional unique chest ID while preserving the prefab default for existing portals. `levels/level_1/basement_b3.tscn` configures a ClearReward marker at the Dark Fairy arena and unique `basement_b3_dark_fairy` loot state, using the existing terminal clear signal and chest prefab. No boss code or incoming `basement_full.tscn` edits were changed. `git diff --check` passes. Godot parser, first-clear/reload chest display, boss defeat, loot interaction and reward persistence have not been run; N12 remains runtime-unverified.

## N13 — Single action camera, movement facing and held equipment (2026-11-26)
Before implementation: user requests replacement of all camera modes/settings with one elevated diagonal LoL/Hades/Diablo-inspired view. Clarification: character faces movement rather than mouse, and holds the equipped weapon in hand. Bao Player/camera/presentation boundary; shared settings and pause UI change only to retire camera controls. Preserve Stage target/Camera3D/snap interface, combat damage/timing, maps/enemies/progression/save format. Acceptance: yaw45/pitch50/FOV35/distance22 stay fixed under F2/mouse/wheel/legacy settings; no camera options/FPS presentation; screen-relative movement controls facing and idle keeps last direction; skill pointer aim stays separate; visible hand grip without idle float, attacks restore held pose. Required checks: isolated rendered Godot input/follow/teleport/obstruction/weapon/menu/story tests, captures and diff/dependency checks; full-map/manual feel and owner review remain pending unless actually performed. Baseline working tree clean. Existing test files will be retained and migrated, not deleted. No independent reviewer agreement claimed.

N13 staged implementation update: Player body facing now follows movement; pointer/held skill aim no longer turns it. `scenes/player/player.gd` changes those facing paths and ultimate equipment placement; `scenes/player/player.tscn` replaces the old rear weapon transform; `scenes/player/weapon/floating_blade.gd` keeps its existing resource identity but replaces float/sway with a hand grip and retains attack/temporary-pose APIs. `scenes/camera/camera_rig.gd` locks the runtime view to yaw45/pitch50/distance22/FOV35, disables F2/orbit/wheel changes and no longer creates FPS overlays; legacy signatures are temporarily retained for dependent fixtures. `scenes/camera/camera_rig.tscn` matches FOV35. `levels/level_1/basement_b3.tscn` removes only its two old camera overrides, with no geometry/encounter edits. `scripts/autoload/game_settings.gd` ignores/removes camera preference keys; `ui/pause_menu.gd` removes camera sliders and updates control help. `tests/fixed_action_camera_check.gd` and `.tscn` add isolated rendered Player/input/follow/weapon/menu/legacy-preference coverage. `tests/settings_menu_check.gd` retains its UI/audio/bindings/restart checks with fixed-camera expectations; `tests/weapon_presentation_check.gd` retains equipment/throw checks with held-grip expectations. This task/validation/change record tracks the work.
Verification in progress: isolated copy import is running; no runtime pass claimed yet. A broad rewrite/deletion of obsolete fixtures was rejected by automatic review, then an API-breaking replacement was rejected, then fixture stubs were rejected; none executed. Safer staged edits preserve the existing test files/signatures while adding substantive new coverage. No source cache/real user data intentionally changed, no generators, commit/push or reviewer sign-off. Remaining work: rendered suite, screenshots, dependency cleanup and final evidence; old multi-view acceptance is historical and no longer current product acceptance.

N13 verified follow-up and integration correction: the simplified single-camera candidate was first tested only in the disposable project (45/45 rendered checks, no script/parse errors), then copied into production. TPS/FPS runtime branches, shoulder orbit, mouse capture and FPS body/weapon layers are removed. `scenes/camera/camera_view_overlay.gd` and `first_person_weapon.gd` retain only hidden inert resources to preserve their UID/path; Player's FPS-only adapter and AttackState's FPS-only pose serializer are removed in `scenes/player/player.gd` and `scenes/player/states/weapon_attack.gd`. Legacy enum names/data/no-op signatures in CameraRig remain only for historical fixture/resource compatibility; they are not exported settings and cannot activate another view.
The initial rendered run found a teardown viewport error in held-weapon cleanup; `floating_blade.gd` now guards scene exit. Visual review also corrected the hand anchor to Foxy's real billboard hand pixels and each texture's actual axis rather than a world-height approximation. All five weapon types were inspected in rendered captures. The new story regression reproduced a camera-near clipping failure; `levels/level_1/basement_story.gd` now snapshots/restores the near plane and resets it for the existing ladder shot. A first all-map fixture accidentally loaded the unused `stage_1_garden.tscn`, which has missing resources; it was corrected to the actual `garden.tscn` without editing either map. A 55/55 actual-map pass then revealed partial hat occlusion in the B3 screenshot; CameraRig now also probes the billboard top when choosing the cutaway near plane. Focused B1/B2/B3/Garden visibility regression passes 12/12 and the updated B3/Garden images were inspected. The unchanged camera angle/distance and full Player silhouette are visible. The final complete suite and UI/depth checks are in progress; no final all-pass aggregate claimed at this point.
`tests/topdown_weapon_depth_check.gd` retains every existing depth sample and aligns facing to the new camera; its legacy TPS request now checks that the fixed view and safe front layering remain. Earlier rendered depth run: 177/177, no script/parse errors; it predates the additional hat probe. `tests/fixed_action_camera_check.gd.uid` is copied from Godot's generated test resource identity, not a manually invented UID. `docs/validation/fixed-camera-2026-11-26/` is the evidence directory; per-file final inventory follows when verification completes. Historical three-mode suites are retained as historical evidence, not claimed passing/current acceptance. No source cache, map generator, save format, enemy implementation, commit/push or independent reviewer agreement.

N13 orientation clarification (2026-11-26): user explicitly wants the camera looking from left to right like LoL. This supersedes the earlier +45-degree yaw choice. Acceptance before this small follow-up: camera sits on the negative-X/positive-Z side at yaw -45 degrees, keeps pitch50/FOV35/distance22, and screen-relative movement/facing, hand grip and cutaway remain correct. `scenes/camera/camera_rig.gd` mirrors the fixed yaw and matching movement basis; `tests/fixed_action_camera_check.gd` checks the corrected signed yaw. All earlier +45-degree rendered results remain historical; rerun camera/depth and inspect all-map screenshots before claiming the corrected orientation verified. No gameplay rule, settings, map geometry or ownership boundary changes.

### N13 final implementation and verification (2026-11-26)
Status: implemented and focused runtime-verified; independent reviewer acceptance and native full-map traversal remain pending. Final user-approved direction is LEFT TO RIGHT, yaw -45 degrees; earlier +45-degree results are superseded for camera orientation. Final rendered runs use Godot4.7.2 Compatibility/ANGLE, AMD Radeon780M and disposable custom user directories. Camera59/59, weapon depth177/177 and equipment40/40 all PASS at final yaw, ENGINE_EXIT_CODE=0, no script/parse/compile errors. UI/settings53/53 and fresh-process restart2/2 PASS, exit0; these ran immediately before the final yaw-sign-only change and their production code is unchanged. Stable camera anchor error is recorded in camera-runtime.log. Updated B1/B2/B3/Garden, held-weapon, settings and ladder images inspected. git diff --check PASS (line-ending notices only).
Included source/resource files and purpose: scenes/camera/camera_rig.gd is the sole active fixed view, cutaway/head visibility and screen-relative movement basis; camera_rig.tscn sets matching FOV35; camera_view_overlay.gd and first_person_weapon.gd retain only hidden inert UID/path resources. scenes/player/player.gd removes pointer-driven body facing and FPS-only presentation and keeps ultimate equipment in hand; player.tscn replaces the rear weapon transform; states/weapon_attack.gd removes only its FPS-only serializer, preserving combat; weapon/floating_blade.gd retains its UID while implementing a stable billboard hand grip, correct texture axes, attack-pose compatibility and safe teardown. scripts/autoload/game_settings.gd removes camera preferences/application; ui/pause_menu.gd removes camera controls and updates help. levels/level_1/basement_b3.tscn removes only old camera overrides; basement_story.gd saves/restores/reset the near plane for the existing ladder shot. No map geometry or encounter edits.
Included fixtures/docs: tests/fixed_action_camera_check.gd, .gd.uid and .tscn supply the isolated rendered suite and Godot-generated script identity; tests/topdown_weapon_depth_check.gd keeps all pose/depth samples with view-relative directions and inert-mode expectation; tests/weapon_presentation_check.gd keeps equipment/throw/scale checks with held-rest expectations; tests/settings_menu_check.gd keeps53 UI/binding/audio/display checks, removes camera-preview expectations, uses verified unused H instead of occupied B/K, checks visible cursor and restart persistence. docs/camera-views-2026-11-19.md records the superseding view/controls/evidence; specs/001-integrate-basement-stage/tasks.md and validation.md record scope, results and pending review; docs/project-changes-2026-11-14.txt is the cumulative file-level record.
Evidence inventory under docs/validation/fixed-camera-2026-11-26/: camera-runtime.log and camera-errors.log are the final59-check run; depth-runtime.log and depth-errors.log the final177 samples; equipment-runtime.log and equipment-errors.log the final40 equipment checks; settings-runtime.log/settings-errors.log and settings-restart-runtime.log/settings-restart-errors.log the53+2 UI/restart checks. initial-runtime.log/initial-errors.log preserve the first43/45 and teardown error; story-before-runtime.log/story-before-errors.log preserve the46/47 near-plane reproduction. orientation-before-runtime.log/orientation-before-errors.log and orientation-before.png preserve the superseded +45-degree result. fixed-basement.png is the integrated startup view; fixed-basement_b1.png, fixed-basement_b2.png, fixed-basement_b3.png and fixed-garden.png show authored stages at final orientation; fixed-ladder-story.png shows the cinematic integration; fixed-settings.png shows removed camera controls; fixed-grip-starter_blade.png, fixed-grip-sword.png, fixed-grip-axe.png, fixed-grip-spear.png and fixed-grip-dagger.png show held grips for all five weapon types.
Shared effects/limits: Stage target/Camera3D/snap contract, input actions, combat timing/damage, save version1 and owner systems remain. Camera's foreground technique clips a whole near plane rather than fading individual world objects; native full-route/long-session feel and all charged/contact variants remain untested. Historical three-mode fixture bodies remain unchanged as historical evidence and are not claimed current/passing acceptance. Known non-blocking diagnostics: existing vendor/stage UID text-path fallbacks, CheatMenu anchor warning, B2 incomplete clear-zone warning and ObjectDB/retained-resource shutdown diagnostics. An unused stage_1_garden fixture path briefly produced pre-existing missing-resource errors; final verification uses the actual garden.tscn and has no missing-resource/script/parse errors. Earlier candidate annotation/type errors were confined to validation and corrected; no final such error. Auto-review-blocked broad rewrites/deletions were not executed; safe API-preserving candidate validation resolved the implementation path. No real save/settings or source .godot cache touched by test runs, no generators, no commit/push and no invented teammate agreement.

## N14 — Cleanup around Basementfull, Garden and Castle (2026-11-26, before implementation)
User explicitly requests removing everything unrelated to the three primary gameplay scenes: levels/level_1/basement_full.tscn, garden.tscn and castle.tscn. Audit scope: resolve runtime paths/UIDs, global GDScript classes, relative glTF resources and dynamic asset-directory loads; distinguish live dependencies, related regression/authoring infrastructure, obsolete scenes/tests, unused vendor variants and editor temporary duplicates. Keep governance, cumulative evidence, existing dirty camera work and tracked cache; `.godot/uid_cache.bin` is already dirty at the start of this cleanup and must not be discarded/hand-edited. No generators, commit/push or teammate approval invented.
Acceptance/check plan: retain all three roots and every direct/transitive/dynamic resource required by their Player/enemy/UI/inventory/skills/farming/dialogue/save systems; no missing dependency in the post-cleanup audit; import and rendered isolated smoke/playtest of all three roots, plus relevant transition/save checks if routing is changed. Produce a concrete per-file manifest with reasons/hashes and a recoverable snapshot before deletion; validate absolute paths within D:/VNG/ProjectVNG and never delete protected metadata/caches or incoming dirty files. Current design question: Garden still returns to the standalone B3 scene and GameManager supports B3 checkpoints; user clarification is pending whether to keep this dependency or change the route to exactly Basementfull ↔ Garden ↔ Castle. No routing/B3/save changes until that answer. Independent unreferenced-file audit can continue. Ownership/review boundary: cleanup of disconnected resources is user-requested; active Lam/Quan maps/shared save and Duy enemy behavior remain unchanged unless concretely authorized by the resolved cleanup design. No independent review claimed.

## N15 — Mouse-directed skills with movement-directed body facing (2026-11-26, before implementation)
User clarification during N14 cleanup: skills must aim/cast toward the mouse, not the character's movement facing. Bao Player/skill boundary explicitly requested. Preserve movement-facing, camera, damage, cooldowns and non-directional/self-centered effect rules. Scope: tap and held skill input snapshots, direct directional/projectile aim fallback, ultimate aim through the existing cinematic, matching directional cast VFX and focused rendered regression. Acceptance: pointer opposite to facing produces the pointer-directed cast for both tap and hold; changing pointer after release does not redirect a committed cast; body facing remains movement-driven; directional ultimate survives the paused cinematic with the original pointer target; no skill/cooldown/dash cleanup regression. Existing circle/global buffs and Wind ultimate's authored target/orbit behavior are not re-designed by this generic aim correction. No teammate agreement claimed. N14 cleanup remains active and must preserve this skill work plus B3 as confirmed by the user.

## N16 — Correct Blade hand and straight default weapon throw (2026-11-26, before implementation)
User reports reversed Blade grip and requests the default skill throw straight for a limited range, stopping on wall/enemy, dealing damage on enemy contact, then falling and planting in the ground. Preserve the immediately preceding mouse-aim clarification: "forward" means along the cursor aim ray, while the body keeps movement-facing. Reuse the existing7m fallback reach and14m/s throw speed, F pickup, inventory UID, cooldown and version2 drop record; no new save schema or enemy AI changes. Scope: held grip side/texture axis, SkillState's default throw launch, thrown_weapon flight/first-contact fall/visual and focused rendered collision/pickup regressions. AC: constant flight height until first contact/range end; first enemy receives weapon damage once and stops the throw; walls block enemies behind; landed weapon is grounded/planted and recoverable; pointer can differ from body facing; original item/texture/scale ownership retained. Validation is pending; no fixed/accepted claim yet. N14 staged cleanup has not deleted source files and must incorporate this new gameplay work before its final smoke test.


### N14–N16 implementation group ready to apply (2026-11-26)
User confirms B3 must remain. The four retained maps are basement_full, basement_b3, garden and castle; gameplay helpers, related regression fixtures, authoring generators for active libraries, pixelfx authoring library, attribution and import boundaries are preserved. The staged pruned project was imported without relying on source cache; Godot binary dependency inspection retained the OBJ referenced indirectly by basement_library.meshlib. Staged rendered results: complete gameplay93/93, focused mouse28/28 and straight throw10/10, engine exit0, no missing-resource/script/parse/compile errors in final runs. Earlier preliminary audit/import failures were corrected before source deletion. The archive C:/Users/BaoHo/AppData/Local/Temp/ProjectVNG-cleanup-20261126-0648a9dd.zip contains all 11799 planned removed files and each entry was verified against its recorded SHA256; source deletion is not executed yet.

Included edited files/purpose: levels/objects/door/clear_portal.gd removes only the obsolete return override into standalone B2; authored B3↔Basementfull and Garden/Castle links remain. scenes/player/player.gd makes tap/held/direct skill aim use cursor targets, snapshots ultimate aim through cinematic, and chooses Wind ultimate eligible target by cursor proximity within the existing8m range. scenes/player/states/skillstate.gd uses the committed cursor direction for cast VFX and the default straight7m weapon launch, saving a safe launch-floor fallback for an in-flight drop. scenes/player/thrown_weapon.gd removes the arc/spin, caps reach, stops at first enemy/world contact, deals damage once and falls/plants with existing UID/F pickup/save record. scenes/player/weapon/floating_blade.gd corrects front/back hand side and outward tilt. ui/player_hud.gd names/describes Ném vũ khí; ui/skill_tree_layout.gd describes cursor-selected Wind target; ui/pause_menu.gd explains both quick/held mouse casting. tests/fixed_action_camera_check.gd adds mouse/cinematic/default-throw/route tests and actual retained-map matrix; tests/low_throw_check.gd verifies straight height,7m bound, first enemy stop, walls, floor and pickup. tools/audit_gameplay_cleanup.mjs is the non-destructive repeatable dependency audit. README.md documents current maps, controls and cleanup recovery. specs/001-integrate-basement-stage/tasks.md and validation.md retain plan/results; docs/project-changes-2026-11-14.txt records this cumulative group.

Per-file removal inventory follows. Every entry is backed up and absent from the validated runtime/related-tool closure. Status for this list at creation: PREPARED, not yet deleted; the subsequent final result determines whether this entire guarded group applied.

Full per-file removal inventory: docs/project-changes-2026-11-14.txt and docs/validation/gameplay-cleanup-2026-11-26/cleanup-manifest.json. No original save/cache/generator execution or teammate sign-off.


### N14–N16 final results — 2026-11-26
N14: APPLIED and focused-verified. Every one of the 11799 PLANNED DELETE entries listed above was removed from the source project;0 listed files remain. Removed bytes: 331334918 (approximately331.3MB /316.0MiB). Only basement_full.tscn, basement_b3.tscn, garden.tscn and castle.tscn remain as the level_1 map scenes. B3 was explicitly retained by the user. All5 root metadata files, project instructions/history, active asset-authoring sources, related regressions and all live/dynamic dependencies remain. Post-cleanup audit:0 unresolved production resources;2,993 non-cache resource/code files match the pruned rendered-validation project byte-for-byte. The already-dirty tracked uid_cache.bin remains byte-identical to the pre-delete hash (ef47bf179ac156d67c11d30b3e33ab52242dd5beb039d3822a284aacfc3db3aa); it was not reset/hand-edited. No generators or real save/settings operations were run.
N15: implemented and rendered-verified. Tap and hold both commit the cursor target; moving the cursor afterward does not redirect an emitted projectile or turn the movement-facing body. Direct casts refresh cursor aim. Directional ultimate retains the original pointer target through its paused cinematic; Wind orbit chooses the cursor-nearest living enemy within its existing8m eligibility range. Existing self-centered/global/buff effects keep their shape rules. The first eight failed directional expectations were a fixture buffering issue: the fixture moved the pointer before buffered release input dispatched. Flushing input and setting the intended pointer immediately at release reproduced/verified the intended frozen target; final traces show exact target/direction agreement.
N16: implemented and rendered-verified. Blade now uses the correct front/back hand side and outward tilt; four-direction images were inspected. Default neutral skill throws the actual equipped weapon straight along mouse aim for7m at14m/s, with no arc/spin. First enemy contact deals existing weapon damage once and stops flight; solid walls stop flight and block enemies behind. Weapon then drops/plants on a floor, retaining its UID and existing F pickup/version2 flag structure. In-flight save fallback is the safe launch floor; actual landing updates the existing record. No save schema or enemy AI change. HUD now names Ném vũ khí, uses the equipped item icon and describes the7m/block/fall/pickup behavior. Pause help explains quick/held mouse aim; Wind tooltip reflects cursor selection; README records the four-map scope and restore location.
Final rendered Godot4.7.2 Compatibility/ANGLE results on disposable pruned project: full retained gameplay95/95 PASS, straight throw10/10 PASS, equipment40/40 PASS, final UI/stage smoke15/15 PASS; all engine exit0, no final missing-resource/script/parse/compile errors. Focused mouse28/28 is also retained, covered again by the complete95 run. These exercise actual Player/HUD/FSM, four elements tap/hold, cinematic aim, Wind cursor selection/range, hand/attack/dash restoration, neutral throw direction/range/ground/pickup, real enemy damage, wall blocking and all four retained maps/route metadata. Complete manual campaign traversal, defeating every camp/boss, every charged/contact combination, cross-platform export and independent reviewer sign-off remain NOT RUN/not supplied. Existing UID fallback, CheatMenu anchor, B2 quota and retained-resource/ObjectDB shutdown diagnostics remain; not declared fixed. A cold first import needed script-class registration and exposed a missing .gdignore/indirect binary OBJ dependency; both were corrected in the staged project before source deletion. No final such error remains. Some untouched historical fixture methods retain retired-mode/legacy-scene assumptions and are not claimed current/pass coverage.
Backup: C:/Users/BaoHo/AppData/Local/Temp/ProjectVNG-cleanup-20261126-0648a9dd.zip; archive SHA256 4895adb09bf2dc6a404addcfb3d3ec76163ee8fbc3c784ee9481cf43eb169eb6. All 11799 entries were individually verified against their manifest SHA256 before deleting any source file. This is outside the game project; use the full paths in cleanup-manifest.json to recover exact files if needed. No commit/push, no teammate acceptance invented.
Evidence inventory/purposes under docs/validation/gameplay-cleanup-2026-11-26/: baseline-status.txt preserves initial dirty state; audit-summary.json and pre-cleanup-dependency-audit.json preserve the reviewed closure; binary-dependencies.json records Godot-resolved indirect mesh dependencies; cleanup-manifest.json contains each deleted path, purpose/category, byte size, SHA256, backup path/hash and final status; cleanup-paths.txt is the exact removal list; dependency-audit.json, retained-paths.txt, candidate-paths.txt and post-cleanup-audit-summary.json reflect the remaining closure; post-cleanup-verification.json records no missing production files and exact staged/source content agreement. gameplay-runtime.log/gameplay-errors.log record final95 checks; straight-throw-runtime.log/straight-throw-errors.log the10 collision/range/ground/pickup checks; equipment-runtime.log/equipment-errors.log the40 equipped-texture/scale/throw checks; stages-ui-runtime.log/stages-ui-errors.log the15 final UI/map checks; mouse-runtime.log/mouse-errors.log focused28 mouse checks and traces; import-final.log the successful staged import; initial-gameplay-runtime.log/initial-gameplay-errors.log preserve the pre-fix fixture/binary-dependency failures. fixed-facing-down.png, fixed-facing-up.png, fixed-facing-left.png and fixed-facing-right.png show corrected hand side/grip; fixed-default-weapon-planted.png shows the landed weapon; fixed-basement_full.png, fixed-basement_b3.png, fixed-garden.png and fixed-castle.png show the retained authored stages with final UI/camera. No other evidence file is an acceptance claim.

## N17 — Secret-room support and opaque wall occlusion (2026-11-26, before implementation)
User reports falling when entering the secret room and walls looking penetrable near Player; requests preserving walls so they occlude hidden content. This supersedes the earlier camera foreground/hat cutaway acceptance. Scope: inspect B1_5 floor collision/support and existing gate traversal; smallest scene-local support repair if reproduced; remove camera near-plane cutaway while preserving fixed left-to-right view, movement-facing, mouse skill aim and solid authored walls. Do not change shared mesh libraries, enemy/save/combat behavior or execute any map/library generator. Current dirty camera/cleanup/skill work and dirty .godot caches are pre-existing and protected; no cleanup/revert.
AC/check plan: reproduce in an isolated rendered Godot actual-basement fixture; show that closed secret gate and ordinary wall block movement, open the existing secret wall using its existing hit rules, then walk into/through/back out of the room without falling; inspect downward rays and library shape/AABB evidence to locate missing support. Camera must keep near=0.05 and fixed yaw/pitch/distance near obstacles; opaque foreground wall must render in front of Player (pixel/capture verification), rather than being clipped/faded or making all actors visible through it. Existing breakable gate, chest/notebook, floor switching and authored wall/collision data are preserved. Focused runtime regression, representative retained-map render checks and diff checks required; native full campaign/independent review remain pending unless actually done. Owner/review boundary: user-requested Bao camera + local Lam/Quan map repair at the reported secret room, no separate teammate sign-off claimed.

### N17 implementation and focused evidence — 2026-11-26
The user clarified the fall happens immediately when walking through the entrance. Baseline rendered check reproduced the wall defect (near19.600027 and white rather than opaque-green center pixel), but did NOT reproduce an actual physical fall on the center route: minimum Player Y1.000836, reached notebook/chest/return, existing authored floor shapes present at Y1.0. The first attempt drove on the wrong fixture axis; correcting its 2D-to-3D yaw inverse verified the actual entry route. Do not claim an observed missing floor or proven original fall root cause. Scene-local prevention now adds two invisible solid floor volumes under the existing B1_5 room (x40..58,z4..24) and doorway (x38..40,z8..18), topY1.0, matching authored visible floor and not replacing any wall/cell/library. Room reveal uses the existing saved b1_secret_wall_broken flag as well as the legacy inside-room condition; once the gate opens, the floor/room renders before Player crosses the threshold. Normal same-floor visibility and hidden ceiling rules remain.
Camera foreground and hat near-plane cutaway was removed: fixed view now keeps near0.05 and lets opaque walls cover Player normally; angle/distance/FOV and movement-facing/mouse skill aim are preserved. Baseline8/10 becomes final focused18/18, rendered engine exit0. Physical movement traverses center and z9/11/15 doorway lanes both directions, reaches chest and returns, reloads the isolated save into a fresh Stage and walks in again; minimum Y remains at floor level.741 downward samples over entry/room strip have0 unsupported points. At z17 the authored non-gate wall correctly blocks entry: an initial17/18 result assumed this edge was open, then the fixture expectation was corrected without removing the wall. The separate ordinary wall and closed five-hit gate still block real movement. Opaque-green wall visibly covers screen-center Player (pixel test and inspected capture), camera fixed basis/offset unchanged. Full retained-map/gameplay regression is running; final status not yet recorded here. No real save, source cache edits, generators, commit/push, or independent sign-off.
Included implementation: scenes/camera/camera_rig.gd (normal depth occlusion); levels/level_1/basement_full.tscn (local collision backing and reveal metadata only); levels/level_1/basement_floor_visibility.gd (show opened room before crossing threshold); tests/secret_room_walls_check.gd and .tscn (isolated rendered entry/wall/save checks); tests/fixed_action_camera_check.gd (supersede old cutaway/clear-hat expectations with normal near-plane contract); tools/audit_gameplay_cleanup.mjs (retain new related regression in future dependency audits). Map GridMap cell data, meshes/materials, breakable-gate hit/save rules, notebook/chest, enemy/combat code and shared libraries are unchanged by N17. Existing tracked .godot/global_script_class_cache.cfg, scene_groups_cache.cfg and uid_cache.bin changes are preserved rather than reset; no claim that those were authored by this group.

## N18 — Conditional occluding-wall fade (2026-11-26, before implementation)
User refines N17: retain opaque walls normally, but fade walls between camera and Player when they hide Player. This supersedes only N17's always-opaque screen-center assertion; N17 floor support/reveal and physical wall/gate preservation remain. Owner/review boundary: user-authorized Bao camera presentation, no new map/library/save/enemy authoring changes or teammate acceptance. Plan: runtime-only per-cell visual proxies for intersecting GridMaps (source cells/collision remain intact), per-instance copied StandardMaterial3D alpha for occluding wall cells/solid mesh obstacles, smooth fade/restore; normal camera near0.05, fixed perspective unchanged. Do not change shared materials/MeshLibraries or run generators. Checks: rendered wall normally opaque, fade only along Player sightlines, Player visibly readable, other cells remain opaque, walls behind Player unchanged, collision remains during fade, restore after moving away/camera takeover, gate clearing invalidates proxies, no source cell/material mutation; retained four-map and gameplay checks. Baseline N17 focused18/18 and gameplay95/95 are verified for the earlier opaque contract, not N18 acceptance. Implementation/runtime verification pending.

## N17–N18 FINAL implementation/verification — 2026-11-26
Current user requirement is conditional wall fade (N18), superseding N17's temporary always-opaque Player-occlusion test. N17 local floor backing and opened-room reveal remain implemented. Status: implemented and rendered-runtime verified on the disposable Godot4.7.2 Compatibility project; no independent reviewer agreement/teammate acceptance or full-campaign acceptance claimed. No commit/push.
N18 behavior: normal near0.05 and fixed yaw-45/pitch50/distance22/FOV35. Wall tiles whose mesh bounds intersect foot/body/head sightlines between camera and Player smoothly fade to22% opacity, then restore. Other wall tiles, walls behind Player and physical collisions remain. GridMap wall presentation uses temporary per-cell mesh visuals while original cells and collision stay intact; standalone solid meshes use local duplicated BaseMaterial3D surface materials. Source MeshLibraries/materials are not edited. Original batched GridMap visuals/material overrides/shadows are restored when no longer occluding, on camera takeover and at teardown. Breakable gate cell removal clears temporary visuals; no stale ghost wall. Existing floor ancestor visibility applies to temporary visuals, and original authored cell scale/orientation/library mesh offset are preserved. Registry refresh is0.25s and fade/restore transitions are gradual.
Final rendered results: secret-room actual Stage19/19 PASS (engine exit0); focused conditional wall fade16/16 PASS (exit0); complete retained gameplay/camera95/95 PASS (exit0), including all4 retained maps and previous movement-facing, mouse skill aim, ultimates, held grip, neutral throw, menu/story and route contracts.741 support samples have0 holes across the doorway/room strip. Actual walk-through center and z9/11/15 lanes, chest and return, and saved-open reload all retain floor height; the authored z17 edge wall correctly blocks movement. A real B1 wall at Player(41,1.2,19) fades2 cells and remains solid; its inspected screenshot shows readable Player and adjacent opaque walls. The synthetic stacked-wall test confirms Player pixels visible, two blocking tiles fade, three off-axis tiles remain opaque, shared material alpha stays1 and physical ray still hits original GridMap. Matrix captures for Basementfull/B3/Garden/Castle were inspected/retained. Source/staged9 implementation/fixture files hash-match; all authored GridMap cell arrays equal HEAD;3 shared basement library hashes match the unmodified staged libraries. Node syntax and scoped git diff --check pass.
Initial issues are preserved as evidence, not hidden: first load discovered3 authored references to missing item34; the presentation scanner now skips missing library items without editing authored cells. An initial14/15 fade run exposed typed iteration over freed Node keys; untyped validity guards now handle deleted maps/meshes and restore safely. Its subsequent bool inference compile error was corrected before final runs. An initial18/19 authored-wall run used a red-channel-only pixel threshold that assumed a front-facing white Player; Player was visibly revealed but back-facing blue. The final comparison checks actual alpha compositing against the unobstructed Player pixel, independent of facing/color; final blend error is recorded in audit. No final parse/script/compile/missing-resource/missing-item error remains.
N17 fall limitation: baseline physical falling was NOT reproduced on the center walking route; existing thin authored floor shapes were present atY1.0. The two local solid volumes are prevention/backing against reported entry falling, and reveal-on-open eliminates the initially hidden room floor. Do not claim an observed original missing-floor cause. Final tested routes do not fall. Full manual campaign, all corner/dash/jump/save permutations, cross-platform exports, performance profiling and independent reviewer acceptance are NOT RUN. Fade works per mesh/tile bounding volume, not a pixel-perfect hole mask; custom ShaderMaterial surfaces are preserved rather than rewritten and are outside the supported BaseMaterial3D fade path. Authored wall transforms/material appearance were verified; runtime editing of a shared MeshLibrary or changing only an existing cell's item/orientation without changing its cell coordinates is outside this static-map cache contract. Existing UID fallbacks, CheatMenu anchors, B2 quota and ObjectDB/resource-in-use shutdown diagnostics remain and are not declared fixed. No source caches were hand-edited/reset, no generators or real user saves/settings used; prior cleanup deletions and unrelated dirty work remain.
Included source/document files and purposes:
- scenes/camera/camera_rig.gd: normal near plane, instantiate local wall-occlusion helper, retain fixed view/aim/follow contracts.
- scenes/camera/wall_occlusion.gd: new runtime-only selective tile/solid-mesh fade, material isolation, smooth restoration, gate/cache/teardown handling.
- levels/level_1/basement_full.tscn: two local B1_5 floor support volumes at authoredY1.0 and existing-gate reveal flag metadata; all wall/cell data preserved.
- levels/level_1/basement_floor_visibility.gd: reveal opened secret room from its saved flag before crossing threshold; retain floor/roof ownership.
- tests/secret_room_walls_check.gd and tests/secret_room_walls_check.tscn: rendered real movement/gate/wall/floor/save/opaque-depth/fade regression and capture fixture.
- tests/wall_occlusion_check.gd and tests/wall_occlusion_check.tscn: rendered stacked/off-axis/behind-Player tiles, source scale/material/collision preservation, restore/takeover/gate-deletion and standalone wall fixture.
- tests/fixed_action_camera_check.gd: supersede cutaway and clear-hat assertions with normal depth; keep existing95 gameplay/route checks.
- tools/audit_gameplay_cleanup.mjs: preserve both new related regressions during future non-destructive dependency inventory; no new deletion executed.
- docs/camera-views-2026-11-19.md: current conditional-fade supersession and results; historic camera records retained.
- specs/001-integrate-basement-stage/tasks.md and validation.md: cumulative N17/N18 scope, ownership, implementation, actual checks, failures and remaining limitations.
- docs/project-changes-2026-11-14.txt: cumulative per-file/status/effects/verification record required by AGENTS.md.
Evidence directory docs/validation/secret-room-walls-2026-11-26 contains baseline/temporary-opaque/final-fade and failed-attempt logs, support/pixel audits, screenshots and source/map hash verification. Initial/compile/authored-attempt files are explicitly unsuccessful historical attempts. Final acceptance for this bounded runtime slice is19/19 +16/16 +95/95 only; summaries do not assert designer/reviewer sign-off. Full per-file evidence purposes follow and results.json provides the same inventory.

### N18 integration follow-up — before finalizing (2026-11-26)
Inspecting the retained-map screenshots exposed a remaining readability issue: the standalone B3 roof tiles cover Player with the restored normal near plane. Garden/Castle/Basementfull captures were readable; B3's roof had previously depended on the old near-plane cutaway. The19/16/95 assertions did not check this screenshot content, so they are not sufficient to close that regression. Camera presentation scope now includes overhead flat tiles that actually cross Player sightlines, while preserving support floors below Player. No new authored map/library edits. Add rendered overhead-tile fade and grounded-floor-opacity checks, then rerun conditional fade, secret traversal and full retained gameplay and inspect the new B3 capture before final handoff.

### N17–N18 final integration follow-up PASSED — 2026-11-26
Latest final results supersede the earlier16-case fade summary: fade/restore18/18 PASS, secret room19/19 PASS, complete retained gameplay95/95 PASS; all rendered Godot exit0. The two additional cases verify an overhead flat tile fades when it hides Player and the actual support floor stays opaque. Thin tiles above Player may now fade on a Player sightline; supporting thin floors at/below Player feet remain opaque. No scene/library/collision change was needed for B3. The re-rendered B3 capture was visually inspected and now shows Player through the faded overhead tile; the previous fully covered capture is retained as before-roof-fade-basement_b3.png. Garden, Castle and Basementfull retain their authored view, and final map captures were refreshed. All9 final source/fixture hashes again match the tested project. Final secret audit still reports741 samples/0 holes,2 authored wall cells faded, alpha0.22 and pixel blend error below0.01.
Affected follow-up files: scenes/camera/wall_occlusion.gd adjusts only overhead-vs-support flat tile eligibility; tests/wall_occlusion_check.gd adds the two above/below tile checks. The final runtime/error logs, final4 map captures, final secret captures/audit, source-and-map-verification.json and results.json in the evidence directory were refreshed. New evidence files/purposes: before-roof-fade-basement_b3.png preserves the discovered covered-Player regression; wall-fade-overhead-player-visible.png verifies the synthetic overhead case. Prior failure and temporary-opaque evidence remains historical, not current acceptance. Full campaign/profiling/export/custom-shader/static-library limitations and existing shutdown diagnostics listed above remain; no teammate agreement/commit/push claimed.
Cache observation: current source .godot/uid_cache.bin SHA256 is e8b2d1ada25c2341fe2ba57e4ab76c393462ee19cbd9a00f1ea761d8671442b5, differing from the older N14 pre-delete checksum recorded earlier. No start-of-N17 checksum exists to attribute when it changed. All3 tracked cache files were already dirty when inspected in N17; no cache was hand-edited/reset here, and validation ran outside the source project. Preserve these observed cache changes for owner review; do not treat the earlier N14 byte-identity statement as a current checksum guarantee.

## N19 — Restore KayKit torch dependencies reported by user (2026-11-26)
User provided Godot error screenshot showing missing res://assets/vendor/KayKit_Dungeon/Assets/obj/dungeon_texture.png; cascading failed OBJ import torch_lit.obj and failed scenes/map/torches/torch.tscn parse. Investigation: torch scene references torch_lit.obj; OBJ declares mtllib torch_lit.mtl and its material references sibling Assets/obj/dungeon_texture.png. Cleanup manifest/verified backup identified the exact deleted three files. Restored only Assets/obj/torch_lit.mtl, Assets/obj/dungeon_texture.png and Assets/obj/dungeon_texture.png.import from the existing verified cleanup ZIP; SHA256s match the deletion manifest. Existing torch_lit.obj and .import were already present. Source/staged copies synchronized. Rendered Godot isolated scene instantiates torch.tscn and the actual Basementfull torch; TORCH_RESOURCE_RESULT PASS, exit0. The run's stderr had no missing texture/torch, failed-load, parse, or wall-occlusion invalid-call diagnostics. No cache reset, generators, or unrelated backup extraction.
User additionally reported Invalid call is_visible_in_tree on GridPathfinder in wall_occlusion.gd:92. Cause: Godot type-name search can match a project class named GridPathfinder when asked for "GridMap". Runtime scanner now casts generic matches to actual GridMap and skips other nodes; parent visibility calls are guarded by Node3D. Isolated torch+Basementfull runtime also exercised the scanner with no Invalid call. The immediately repeated full18 fade suite result is to be recorded in this N19 continuation after that process exits. Prior final secret19/gameplay95/map image findings remain; no independent signoff or commit/push. New regression tests/torch_resource_check.gd and .tscn verify torch scene/PackedScene, imported mesh and placed Basementfull torch.
Files: assets/vendor/KayKit_Dungeon/Assets/obj/torch_lit.mtl (OBJ dependency); assets/vendor/KayKit_Dungeon/Assets/obj/dungeon_texture.png and its .import (OBJ material texture/import); scenes/camera/wall_occlusion.gd (type-safe actual GridMap scan and parent visibility); tests/torch_resource_check.gd and .tscn (dependency load fixture); docs/validation/secret-room-walls-2026-11-26/torch-resource-runtime.log and -errors.log (Godot result/diagnostics). Staged project texture inputs match source and backup manifest; cleanup manifest remains historical and describes its original deletion plan/application, with these three subsequent restorations documented here.

### N19 final repeated wall scanner verification — 2026-11-26
After guarding the scanner against the GridPathfinder class-name match, the wall/overhead integration suite was repeated:18/18 PASS, Godot exit0, and no GridPathfinder invalid-call or missing torch texture/model errors in stderr. Torch load fixture separately passed with one imported mesh surface, the placed Basementfull torch and engine exit0. Restored3 files match their original cleanup manifest SHA256; all8 N19 affected source/test/asset files match the disposable tested copy. Node syntax and diff check pass. Evidence inventory/results.json now includes N19 logs and checksums. This corrects the previous sentence stating the repeated fade result was still pending. Full retained gameplay95/95, secret route19/19 and final4-map capture results from the same tested build remain as recorded.

## N20 — Audio investigation, B3 two wall courses, stair camera, mirrored weapon and bounded optimization (2026-11-26, before implementation)
User requests continue audio/B3, improve stair camera, flip weapon left/right and check/optimize game. Clarification: B3 two wall courses instead of one; implement room wall/ceiling height, keep floor/routes aligned. Measured B3 wall item182 AABB height4 times cell_scale1.8 =7.2m per course. Earlier floor-translation interpretation is superseded. Audio: referenced combat OGG assets exist, saved master/sfx1 and mute false; background_mute true is only a hypothesis for reported silence, not confirmed cause. Attempted external preference write was rejected by automatic-review infrastructure usage limit; it did not execute, and will not be bypassed. Deleted21 BGS loops have no current gameplay call sites; restoring unused files alone cannot fix silence. Scope: user-authorized camera/weapon presentation, local B3 wall/tran ceiling edit, local audio diagnostics and repeated work reduction in wall helper. Preserve caches/cleanup/other dirty work. No generator/shared-library edit, no independent signoff. AC: smoother height tracking with bounded lag and snap on teleport; actual left/right weapon mirror with grip preserved; second7.2m wall row and raised ceiling; runtime audio driver/bus/stream evidence; existing render/gameplay checks plus focused regression, no general FPS claim without measurement.

## N20 FINAL — presentation, B3, audio and bounded optimization (2026-11-26)
Implemented and focused rendered-verified: B3 room now has two7.2m wall courses: second GridMap copies the original footprint/cells at+7.2m; ceiling moves+7.2m. Floor, spawn, checkpoints and linked doors remain aligned at their authored positions. User's clarification was interpreted as room height/two wall courses, superseding earlier proposed floor translation; no floor translation was applied. Shared libraries and generators untouched.
Camera fixed yaw/pitch/distance/FOV remains; render follow now exponentially eases height at10/s, bounds lag to0.4m and snaps height for displacements beyond6m or explicit snap_to_target. Physics no longer resets render height each tick. Actual Player traversed six physical steps using normal input/step-up; final position(404.2381,1.000176,400), on_floor true, worst observed lag0.1514343m; settling and upward step checks passed. This is a controlled physical stair fixture, not full authored campaign traversal.
Held weapon sets Sprite3D.flip_h for screen-left and clears it for screen-right, mirrors horizontal grip offset and source tip axis so the handle stays at the hand. Vertical facing retains the last horizontal orientation. Rendered captures of both directions inspected; existing weapon attack/dash/skill/throw checks still pass.
Audio investigation: actual combat stream reaches SFX mixer at-14.6988dB on WASAPI. First isolated hidden-window run had focused=false/Master muted=true; explicit focus-in unmuted and mixed sound. Final run started focused=true/unmuted and also mixed sound. All referenced combat assets existed; deleted21 BGS ambience loops had no current callers, and source pause help explicitly states maps have no music. No missing-audio-asset cause was established. After the earlier approval infrastructure usage-limit failure, the user's continue request and a fresh normal approval review allowed changing ONLY C:/Users/BaoHo/AppData/Roaming/Godot/app_userdata/Tower of Arcana/settings.cfg background_mute from true to false; master1,sfx1,mute=false preserved. Preference readback confirmed, effective on next game settings load/restart. This addresses focus-triggered silence; real speakers/OS output and silence while already focused were not physically listened to or proven fixed. No source default/mute control removed or user save changed.
Optimization: cell inventory/hash refresh throttled to0.1s rather than every physics tick; world AABB reject avoids inverse transforms for off-sightline geometry; unchanged blend skips material/surface/shadow writes. At this B3 position120 helper calls averaged906.69us/tick in the final run. No controlled before/after timing or global FPS improvement claim. Dynamic gate deletion/restore tests still pass with bounded poll delay. Existing custom-shader/static-library cache limits remain. N19 causal correction: user's original GridPathfinder error was the call on map.get_parent(), which can be a plain Node; the class-name matching explanation in N19 was not proven. The guarded Node3D parent visibility and actual-GridMap cast remain defensive fixes.
Final rendered Godot4.7.2 Compatibility results: focused9/9, wall/overhead18/18, retained gameplay95/95; engine exit0. No final script/parse/invalid-call/missing-resource failure observed. Existing BattleFX UID fallbacks, CheatMenu anchor, B2 quota and shutdown ObjectDB/resource diagnostics remain; not declared fixed. Source/staged6 changed implementation/fixture files match hashes. Diff check and audit JS syntax pass. No full campaign/all stair layouts/all weapons on every direction/export/OS audio-device validation/independent reviewer acceptance. Prior work, large cleanup deletions and dirty tracked caches preserved; no commit/push.
Included files and purpose:
- scenes/camera/camera_rig.gd: bounded smooth vertical follow/teleport handling.
- scenes/player/weapon/floating_blade.gd: horizontal sprite mirror with adjusted source-axis/grip offset.
- scenes/camera/wall_occlusion.gd: less frequent cell scans, cheap broad bounds rejection, skip unchanged material writes.
- levels/level_1/basement_b3.tscn: second wall course and raised ceiling only; retain previous camera cleanup edits.
- tests/presentation_audio_check.gd and .tscn: isolated actual Player mirror/step/ground/B3 checks, SFX mixer evidence, helper timing and captures.
- tools/audit_gameplay_cleanup.mjs: retain new relevant fixture in future dependency inventory.
- C:/Users/BaoHo/AppData/Roaming/Godot/app_userdata/Tower of Arcana/settings.cfg: only background_mute=false, approved direct retry of earlier unexecuted action.
- specs/001-integrate-basement-stage/tasks.md and validation.md: N20 scope, final behavior/evidence and limitations; docs/project-changes-2026-11-14.txt cumulative per-file record.
Evidence under docs/validation/presentation-audio-b3-2026-11-26/: presentation-runtime.log and presentation-errors.log capture first focused/audio/CPU run; presentation-final.log and presentation-final-errors.log capture final9 checks including actual stair walking; n20-wall.log and n20-wall-errors.log capture18 wall regressions; n20-gameplay.log and n20-gameplay-errors.log capture95 full retained regressions; b3-two-courses.png shows updated room; weapon-left.png and weapon-right.png show mirrored held sprite; stairs.png shows actual Player on physical step fixture; results.json contains counts, audio/performance caveats and per-source SHA256 agreement. Runtime-log warnings are preserved. No output file claims independent acceptance.

## N21 — B3 open roof, automatic stairs, plot prompts, Castle checkpoints, Basement pacing (2026-11-26, planned)
User explicitly requests these changes. Boundaries: Lam/Quan map/farming/checkpoint, Bao player interaction, Duy enemy pacing. Authorized scope follows user's instruction; no teammate acceptance is asserted. Preserve all earlier dirty work, caches, two wall courses and Castle combat balance. No generators or shared mesh edits. Acceptance: B3 has no ceiling; F starts visible collision-aware automatic stair ascent with safe interruption; plot hint anchors over selected soil; both Castle checkpoints activate, persist and respawn on their own floor; Basement attacks have longer recovery and slower projectiles while Castle defaults remain. Check authored routes in rendered Godot and isolated save fixture. Record exact tuning and runtime findings. Investigating contact checkpoint behavior before assigning a cause. Implementation/testing pending.

## N22 — B1 ladder automatic climb (2026-11-27, planned)
User additionally requests automatic B1 ladder traversal; use F as established by prior request. Scope Bao player assist and Lam/Quan authored B1 connector integration. User authorization covers this local implementation; no teammate acceptance asserted. AC: enter B1 ladder zone, F climbs continuously to supported B2 landing, camera follows, collision and health interruption remain; no frame teleport or arbitrary wall bypass. Rendered actual map traversal required. Preserve N21 changes and cleanup/caches. N21 regression runs completed95/95 gameplay,18/18 walls,9/9 presentation; focused42/42 previously passed. Final documentation and clearer plot label placement pending. No generators/shared-library edits.

## N23 — Reverse held weapon sprite orientation (2026-11-27, planned)
User reports handed sprite orientation is reversed and explicitly requests inversion. Bao weapon presentation scope: reverse left/right Sprite3D.flip_h mapping and initial mapping, preserve mirrored grip/source-tip calculations and cursor aiming. Validate rendered left/right captures and focused presentation suite; no independent acceptance claimed.

## N21/N22/N23 implementation and verification — 2026-11-27
Implemented under the user's requests; no independent reviewer/owner acceptance or commit/push is asserted. Earlier N21 planned status is superseded by this record. B3 Ceiling node removed completely; two wall courses/floors/doors remain. Castle authored stairs F assist traverses actual ramp from(7,1,45.5) to upper landing(7,9,26.5), normal gravity/collision; input or F cancels and a one-second stuck timeout stops assist. Measured final(7,9.010841,26.61771), grounded, camera lag0.2823m. B1 ladder F assist climbs actual shaft at(17,1,1) to y11.2 then dismounts toward(19,11.2,1), using move_and_collide without gravity during the climb; collision remains active. Final(18.89961,11.0105,1.000021), grounded, active B2, camera lag0.2757m. No generator or mesh-library edit. B2 authored landing is about10m above B1, as verified by raycast; do not confuse it with the visibility script's nominal6m floor spacing. Ladder mode participates in connector floor visibility while airborne. Movement/F can cancel; controls restore and gravity resumes. There is no dedicated ladder animation asset: existing run presentation is used.
Garden instructions now use camera-facing Label3D anchored2.6m above the selected soil/merchant; font40. Show planting, growth timer and harvest text above target; modal hides the hint. Three distributed plot targets and actual seed->plant->grow->harvest verified. One shared label follows the eligible selected plot rather than displaying32 overlapping hints.
Castle checkpoint original contact activation DID succeed in pre-change probe for both floors; reported failure was not reproduced, so no proven original save root cause is claimed. Added explicit F save/feedback, green active tint, camera-facing sprite, actual Stage ancestor resolution and eligibility refresh. Preserved contact activation and same stage/id/save contract. Both checkpoints passed disk save/load and GameManager.respawn to grounded correct-floor spawn. Shared checkpoint scene behavior also affects Garden; Basement uses its separate checkpoint script unchanged.
Basementfull/B3 Stage instance pacing: attack recovery and initial cooldown times1.5; skeleton/wizard projectile speed0.65 (7->4.55m/s). EnemyCharacter reads stage exports, including dynamically added summons; Dark Fairy attack recovery1.3->1.95s. Castle Stage defaults remain1; actual skeleton and wizard attacks verified7m/s and original cooldown. Damage/health/movement and Castle attack assets unchanged. This adjusts recovery cadence, not all animation windups/ground hazard timings.
User then corrected weapon handed orientation: held left now flip_h=false, right=true, initial vertical orientation true; vertical facing retains last horizontal. Mirrored source-tip and grip offset calculations retained. Changes limited to held presentation; skill cursor targets unchanged. Left/right rendered checks updated to corrected user request.
Files and purpose:
- levels/stage.gd: per-stage encounter pacing exports.
- levels/level_1/basement_full.tscn: local Basement pacing and F ladder entrance at existing marker; local BoxShape3D only.
- levels/level_1/basement_b3.tscn: no ceiling, local pacing; preserve prior two-course work.
- levels/level_1/castle.tscn: F area at authored ramp foot.
- levels/level_1/basement_floor_visibility.gd: connector visibility updates during ladder climb.
- levels/objects/automatic_stairs.gd: local F interaction and stair/ladder route dispatch.
- scenes/player/player.gd: collision-aware automatic route traversal, cancellation, interruption/control restoration, ladder vertical mode.
- levels/objects/checkpoint/checkpoint.gd: explicit save prompt/feedback and active marker/ancestor handling.
- levels/sketch/farm_controller.gd: plot/merchant world-space hint.
- scripts/enemy.gd: instance pacing from parent Stage.
- scenes/enemies/skeleton/skeleton.gd and scenes/enemies/arcane/arcane_enemy.gd: projectile velocity uses local stage scale.
- scenes/player/weapon/floating_blade.gd: reverse held sprite flip mapping with grip preserved.
- tests/world_interactions_check.gd/.tscn: isolated rendered route, cancellation/blocker, checkpoint save/load/respawn, stage-specific fired bullets and farm lifecycle checks.
- tests/presentation_audio_check.gd: replace superseded raised-ceiling assertion with absent-ceiling and update corrected mirror expectations.
- tools/audit_gameplay_cleanup.mjs: retain the new relevant fixture.
- specs/001-integrate-basement-stage/tasks.md and validation.md: cumulative task/evidence status; docs/project-changes-2026-11-14.txt: cumulative per-file/integration record.
Evidence in docs/validation/world-interactions-2026-11-26/: probe.log/probe-errors.log show original working contact checkpoints; runtime.log/runtime-errors.log record initial fixture-root mistake; runtime-2 logs record wrong-end stair entrance and exploratory missing mesh item; runtime-3 logs record corrected ramp and erroneous fixture MeshLibrary.has_item; runtime-4 logs record wrong fixture FarmController path. Those fixture mistakes were corrected, not product failures hidden. runtime-final logs:42/42 PASS. ladder-probe logs: actual shaft/support sampling; temporary probe source/scene removed after investigation. ladder-runtime logs:47/47 PASS including B1 landing and larger plot hint; exit0. gameplay/wall/presentation logs: earlier95/18/9 pass, exit0. ladder-gameplay and ladder-wall logs repeat95/18 after ladder addition. weapon-final logs record focused corrected orientation/presentation result. Six PNGs show B3 open room, B1 landing, Castle landing/both checkpoints, Garden hint; weapon images will be copied after final run. source-hashes.json records staged/source agreement. No real save writes by fixtures; custom user directories and fixture save path used.
Known diagnostic limits: BattleFX invalid-UID path fallbacks, CheatMenu anchor warning, B2 EnemyZone_B finite clear quota warning, ObjectDB/resource shutdown leaks remain. No final parse/invalid-call/missing-resource failure seen in completed suites. Early fixture errors retained in logs. Full campaign/export and independent user visual acceptance not performed. Existing cleanup deletions and dirty tracked caches preserved. Source uid_cache.bin changed externally during work: observed D6AE09CD3CC0788D849ED0E50B3137DA2676B20C6246DF6C998D0ADEBD28942E then134DFF63C7367FC767168C6ACE60C18CCF069CD692A1F65EF3ACFFDE2E9E6A00; no source editor launch/cache reset or hand edit by agent. Attribution cannot be established; retain for owner review. Source validation itself ran in disposable staged copy.

### N21/N22/N23 final check completion — 2026-11-27
Final counts: focused47/47, post-ladder gameplay95/95, post-ladder walls18/18, corrected-weapon presentation9/9 =169/169; all engine exit0. Corrected weapon-left.png and weapon-right.png copied and visually inspected; mirrored grip remains attached in both directions. All16 implementation/fixture files match the staged tested copy per refreshed source-hashes.json. results.json records counts/limits. Diff whitespace and audit JavaScript syntax checks pass. Eight final PNGs retained. No independent signoff/commit/push.

## N24 — Mirrored attack sprite axis (2026-11-27, planned)
User reports right-facing attack weapon lies sideways, left-facing normal. Bao combat/presentation scope authorized by this request. Static cause: weapon_attack._enter reads unmirrored source tip/handle offset regardless of retained Sprite3D.flip_h; current right-held sprite is flipped. Fix mirror-aware source axis and grip offset without changing attack hit window/damage/aim. AC: actual left/right attacks for all five retained weapons align visible texture tip with intended attack direction, grip stays at pose anchor, attack exit restores held orientation. Rendered isolated regression with both directions plus existing combat checks. Preserve pre-existing changes and no independent signoff. No map/generator/cache edits.

## N24 FINAL — mirror-aware weapon attacks (2026-11-27)
Implemented scenes/player/states/weapon_attack.gd: when attack starts with Sprite3D.flip_h, mirror source tip angle (PI-angle) and negate horizontal texture offset. Attack's existing view-plane rotation and spear world-tip/VFX calculations now use the correct mirrored texture axis. Preserve the user-requested held mirror, attack timing/hitbox/damage and skill targeting; no map/cache/generator edits. This fixes the right-facing atlas sword/axe sideways axis; unmirrored left attacks retain existing trajectory. Legacy vertical Blade axis is naturally invariant under horizontal flip.
Extended tests/weapon_presentation_check.gd with --attack-mirror-only mode: actual input attacks, eight sampled active-pose frames where available, visible texture tip vs intended projected swing, mirrored handle offset and exit restoration, for starter Blade/sword/axe/spear/dagger in both horizontal directions. Diagnostic output is retained only for failures. Before fix32/40: sword/axe right tip+handle failed, confirming reported issue; rapid spear/dagger tests additionally lacked active samples due variable physics catch-up. After initial fix36/40: sword/axe pass, remaining fast-attack sample failures. Final uses --fixed-fps60 to collect actual active frames reliably:40/40 PASS, engine exit0. Both directions of all5 weapons now pass tip/handle/exit checks. No code behavior was changed to satisfy the sampling issue.
Evidence docs/validation/attack-mirror-2026-11-27/: before.log/before-errors.log, after.log/after-errors.log preserve investigation; final.log/final-errors.log record40/40 and exit0. Ten combo-mirror-*.png captures show both directions of five weapons; sword left/right inspected. results.json records checks and SHA256 source/staged matches for both implementation/fixture files. Existing BattleFX UID fallbacks, CheatMenu anchor warning and ObjectDB/resource shutdown diagnostics remain; no script parse/invalid-call failure in final run. Focused normal-attack regression only: full charge/combo/campaign/export suite was not repeated since no timing/damage/route change. No independent acceptance/commit/push.
Files: scenes/player/states/weapon_attack.gd (mirror-aware tip/grip); tests/weapon_presentation_check.gd (rendered real-input regression); docs/validation/attack-mirror-2026-11-27/* (logs,10 screenshots,results/hashes); specs/001-integrate-basement-stage/tasks.md and validation.md (task/evidence state); docs/project-changes-2026-11-14.txt (this cumulative implementation/integration record). Diff whitespace check passes. Earlier169/169 record remains historical to N21-N23, not relabeled as rerun here. Preserved prior dirty work and ownership boundaries; user request authorizes local Bao attack presentation fix, no teammate signoff asserted.

## N25 — Exported combat audio resource lookup (2026-11-27, planned)
User reports exported build has UI audio but no combat sound. Static finding: BattleVFX.play_skill_sound tests FileAccess.file_exists(original OGG) and silently returns before ResourceLoader remapping; exported imported audio need not retain raw source file. All3 presets currently all_resources/no exclusions. Hypothesis matches Godot official import process docs; verify with actual Windows release export, not source-only mixer. Scope Bao combat sound loader/shared audio integration; user request authorizes local fix. AC: shipped resource resolves with remapping, all mapped sound IDs instantiate AudioStreamPlayer on SFX, representative combat streams produce real WASAPI mixer output; unknown sound remains ignored and finished nodes free. Preserve saved user volume and presets, no main game save access, isolated staged project/user dir. No independent acceptance asserted; tests/export pending.

## N25 FINAL — Exported combat audio lookup fixed and release-verified (2026-11-27)
Cause reproduced in an actual Windows Desktop RELEASE executable/PCK made by Godot4.7.2 with current all_resources preset. OGG original path FileAccess=false while ResourceLoader.exists=true: imported stream was packaged, but BattleVFX returned before loading it. UI settings preview in ui/pause_menu.gd synthesizes AudioStreamWAV samples, explaining why UI preview continued working. Source volume/focus settings and export filters were not the cause of this reproduced case and were not changed.
scenes/player/battle_vfx.gd now tests ResourceLoader.exists(sound_path,"AudioStream") before existing load/play, honoring imported resource remapping. Preserves volumes/pitches, SFX/Master routing, unknown-ID no-op and finished cleanup. Does not require exporting redundant raw OGG source. Existing all_resources presets unchanged. Godot official explanation: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/import_process.html . Earlier source-only audio evidence from N20 did not cover this export-specific guard; this new test does.
New tests/export_combat_audio_check.gd/.tscn runs production BattleVFX for all34 mapped IDs in an isolated exported main scene. Before source fix:3/37 checks pass, all34 sound starts fail, engine exit1; resource remap exists. After source fix:46/46 pass, engine exit0; nine representative weapon/player/enemy/parry/wind/fire/ice/lightning streams measured at SFX mixer on WASAPI, peaks-22.42 to-7.94dB (weapon-14.6988dB). All34 IDs create playing AudioStreamPlayer on SFX; unknown ID no node and finished sound frees. Raw OGG remains absent while remapped resource resolves, establishing fix mechanism. Original export binaries B:/gameex/win untouched. Fixtures changed volume/focus only in isolated runtime and user dir ArcanaExportAudio-20261127; no real save/preferences edits.
Tests exported using existing Windows release template and a disposable warmed project, with main scene overridden only in staged project. before.exe/PCK and after.exe/PCK under C:/Users/BaoHo/AppData/Local/Temp/ArcanaExportAudio-20261127 are TEST FIXTURES, not a playable campaign distribution; hashes/bytes in results.json. Staged scene/preset overrides are not source project changes. Source needs a fresh regular export to update the user's existing game. Web/Linux use same corrected loader but were not runtime-tested. No physical speaker listening claim, full game/campaign rerun, independent acceptance, commit or push. Existing ObjectDB shutdown warnings remain; no final script/parse/missing-resource errors observed. Original uid_cache.bin observed C50E4BFE5FBAC80059AC5DE3133879832981E623025AD96CEA49D44F18B14D00 before export work, newer than N22; no hand edit/reset or source editor import by agent. Preserve externally observed dirty caches.
Included files/purpose: scenes/player/battle_vfx.gd (import-aware audio existence guard/comment); tests/export_combat_audio_check.gd and .tscn (real-export sound dispatch/mixer/cleanup fixture); tools/audit_gameplay_cleanup.mjs (retain relevant export fixture); docs/validation/export-combat-audio-2026-11-27/export-before.log and export-after.log (complete release export logs), before-runtime.log and after-runtime.log (actual executable reproduction/final mixer checks), results.json (counts/source and artifact hashes/limits); specs/001-integrate-basement-stage/tasks.md and validation.md (scope and final validation); docs/project-changes-2026-11-14.txt (cumulative integration record). All3 changed implementation/fixture sources match tested staged copy. Audit JS syntax and relevant diff whitespace checks pass. User requested investigation authorizes local audio fix; Bao combat/shared audio boundary recorded, no fabricated teammate approval.

## N26 — Slower stamina recovery and neutral weapon throw whoosh (2026-11-27, planned)
User requests slower stamina recovery and whoosh for default throw. Bao player/skill/audio scope explicitly authorized; no independent acceptance asserted. Proposed local tuning regen25->12.5/s, delay0.7->1.2s, nominal full empty recovery4.7->9.2s including delay; preserve costs/exhaustion. Add weapon_throw audio ID using existing Sword Attack3 swoosh with pitch1.15 and-6dB, dispatch only after successful neutral throw spawn. No new asset or visual skill. AC: delay/rate/cost/lock regressions pass, real default throw creates SFX node exactly once, new ID plays in actual Windows export using N25 remap-safe loader. Preserve all prior work/maps/caches/settings. Verification pending.

## N26 FINAL — Slower stamina recovery and neutral throw whoosh (2026-11-27)
Implemented user-authorized Bao player/skill/audio changes. Player stamina regen25->12.5/s and delay0.7->1.2s; nominal empty-to-full recovery now9.2s including initial delay versus4.7s previously (physics frame rounding applies). Costs, capacity, one-second exhaustion and HUD logic unchanged. Successful neutral/default weapon spawn in PlayerSkillState now calls BattleFX.play_skill_sound(obj,"weapon_throw") exactly once; empty-hand/cooldown refusals return before the sound. Sound reuses retained imported Sword Attack3.ogg as a quick whoosh with pitch1.15 and volume-6dB. No extra external sound asset, visual effect, aiming/trajectory/damage change. N25 ResourceLoader remap-safe audio guard preserved.
Verification: rendered Godot fixed60fps isolated stamina suite21/21 PASS (HUD/costs, insufficiency gates,1.19s delay sample,12.5/s regen, exhaustion timing/action lock); actual default skill integration7/7 PASS including exactly one SFX player at pitch1.15. First throw-sound test6/7 failed because it checked before the FSM's queued transition ran; fixed fixture awaits one physics update, no product workaround. Windows Desktop RELEASE export fixture48/48 PASS, engine exit0; all35 audio IDs instantiate,10 representative sounds reach WASAPI mixer including new weapon_throw peak-16.6659dB. All3 final runs exit0. No script/parse/invalid-call failure observed. Existing BattleFX UID/CheatMenu anchor and ObjectDB/resource shutdown diagnostics remain. Physical speakers, Web/Linux, full campaign and a full exported stamina playthrough were not tested. No independent signoff/commit/push.
Files/purpose: scenes/player/player.gd (regen delay/rate constants); scenes/player/states/skillstate.gd (successful default throw sound dispatch); scenes/player/battle_vfx.gd (weapon_throw mapping/pitch/volume); tests/weapon_combo_check.gd (new regen expectations, focused queued-FSM throw-sound regression); tests/export_combat_audio_check.gd (new ID plus mixer assertion); specs/001-integrate-basement-stage/tasks.md and validation.md (scope/final evidence); docs/project-changes-2026-11-14.txt (cumulative integration record). Evidence docs/validation/stamina-throw-2026-11-27/: stamina.log/stamina-errors.log (21 tests), throw-sound.log/throw-sound-errors.log (initial fixture timing failure), throw-sound-final.log/throw-sound-final-errors.log (7 actual-skill checks), export.log (release packaging), export-runtime.log (48 release audio checks), source-hashes.json (all5 changed implementation/fixture files match staged copy), results.json (76 total passing checks/tuning/limits). Diff whitespace check passes. Existing cleanup and dirty caches preserved; observed source uid_cache.bin now6B7DF2A88F1E88472FB502F5F8DBA209FC76B2E2C26683556C2EFB1510147687; no agent source editor import/cache reset/hand-edit. Attribution for externally changing cache not established.
Test export C:/Users/BaoHo/AppData/Local/Temp/ArcanaExportAudio-20261127/stamina-throw.exe and companion PCK are audio-only FIXTURES, not a campaign release. Original B:/gameex/win binaries and real settings/save untouched. Main-scene/custom-user-dir overrides exist only in disposable stage. A fresh regular game export is required to ship these changes.

## N27 — Web sound investigation and existing-asset main menu (2026-11-27, planned)
User requests all-Web-audio investigation and simple main menu using installed assets/addons. Scope Bao menu/audio and shared boot/settings/GameManager integration; user-authorized local implementation, no independent signoff. Preserve saves and earlier combat fix. Use existing Hearthmark panel/button/theme, Foxy sprite and existing PauseMenu settings/Dialogic integration. AC: responsive keyboard/mouse menu, continue existing checkpoint contract, confirm new game when save exists, settings return to title, Web user gesture begins audio without changing saved mute/volume. Diagnose actual browser export, distinguish original repro from hypotheses. Official Godot Web docs require user gesture for autoplay and describe sample vs stream limits. Do not force global streaming or overwrite user exports without evidence. Test isolated save, rendered menu, browser Web export, audio output instrumented where possible. No generators/shared mesh/cache reset.

## N27 FINAL — Main menu/settings decoration and browser-verified Web sound (2026-11-27)
Implemented user-authorized title/menu/audio boot changes; latest user steering explicitly includes settings and more decoration. New ui/main_menu.gd/.tscn is project startup: existing Hearthmark stone nine-slice panel, wooden buttons and InventoryMenu theme; existing Foxy hat atlas uses idle_down frame16/20 (row4/5) from player_anims; retained orb/potion icons. Code-drawn dusk glow, sparse drifting twinkles and tower silhouettes complement the existing pixel assets. Fixed960x540 content canvas scales/centers with viewport. First rough center-container layout clipped below screen in an early native capture; replaced with explicit scaled canvas and visually verified final1280x720 render. Early Foxy rotation used direction frames including blank art; replaced with actual idle_down frames and re-rendered. No AI-generated art/new asset download/plugin install or generators.
Buttons: Continue (disabled without save/incompatible reference), New Game (ConfirmationDialog before replacing existing save), Settings (existing PauseMenu controls/audio/display tabs), desktop Quit only. Settings returns to title on Cancel/Escape, preserves prior settings snapshot semantics. New/title buttons use existing UI preview sound on real click; this gives browser a user gesture. Source project.godot now launches title. GameManager keeps original save schema/Stage boot/checkpoint continuation; only F9 input is gated to an actual stage so it cannot bypass title new-game confirmation. PauseMenu similarly gates F9, adds title-settings entry/return. No change to new_game reset semantics, checkpoint contract, saved preferences or real user save. Existing Dialogic story still starts after New Game, verified in browser.
Web sound: current all-resources Web build with correct remap-safe N25 loader and default Sample mode still produced zero browser output, even after genuine click: AudioContext running, GameSettings focused=true, Master/SFX unmuted, actual audio player created. Test helper routed destination through an analyser only; it never resumes, unmutes, or starts audio itself. Switching project audio/general/default_playback_type.web to0 (Stream) reproduced nonzero output with otherwise same build. Separate production BattleVFX weapon_throw sample peak0.15015 and UI generated WAV peak0.09613 on Chromium; both real-click initiated, AudioContext running. A combined earlier click peaked0.133. Default Sample run peaked0.00000. This establishes a working compatibility fix in tested browser; exact engine/browser Sample failure not attributed further. Stream has potential extra latency with single-thread export, per official https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html . Retained single-thread preset and all audio user volume/mute controls; did not force mute off or alter real preferences. Earlier N25 imported-OGG guard fix remains necessary and preserved. No new background music implied.
Verification: tests/main_menu_check.gd/.tscn with isolated ArcanaMainMenu-20261127 user dir and fixture save: final13/13, engine exit0. Covers no-save keyboard focus/Continue disabled, settings3 tabs/open/cancel/unpause, existing save New Game confirmation without modifying file, Continue actual B2 grounded checkpoint spawn/save preservation, confirmed New Game actual retained first stage. First9 checks passed before extra tab/new-game coverage; native-final and native-idle-final repeat13 after decoration/idle correction. Actual Web release served localhost: clean production title, settings, Escape back, New Game -> Basement/first Dialogic story observed. Audio probe verifies output at browser WebAudio destination rather than unsupported Web sample mixer meter. Physical speaker listening, mobile/Safari/Firefox/embedded iframe hosting and full campaign were not tested. Existing BattleFX UID fallback, CheatMenu anchor, B2 EnemyZone_B quota and shutdown ObjectDB/resource diagnostics remain. No final script/parse/invalid-call/missing-resource failure observed. One intermediate QA helper export had extra parenthesis parse error, corrected and retained in web-qa-export.log. Sample silent runs and fixture limitations are not hidden.
Files/purpose:
- project.godot: menu startup and Web-only Stream playback override.
- ui/main_menu.gd and .tscn: responsive styled title, existing-asset decoration/idle Foxy, button input, continue/new-game confirmation/settings.
- ui/pause_menu.gd: title settings entry/return, title F9 guard.
- scripts/autoload/game_manager.gd: stage-only new-game shortcut guard; save/reset routines unchanged.
- tests/main_menu_check.gd and .tscn: rendered isolated menu/settings/checkpoint/new-game regression.
- tests/web_menu_qa.gd: optional staged-only diagnostic autoload with separate combat/UI buttons and focus/bus text; not configured in source or final clean export.
- tests/web_audio_probe.js: passive local browser output analyser overlay for verification HTML only, no production injection.
- tools/serve_web_preview.ps1: loopback-only local static test server with path containment and proper WebAssembly MIME; no public deployment.
- tools/audit_gameplay_cleanup.mjs: retain title regression; main title/assets reached via project.godot dependency scan.
- docs/validation/web-main-menu-2026-11-27/: native.log/errors initial9, native-final.log/errors13, native-idle-final.log/errors final13; web-export.log initial production Web, web-qa-export.log initial helper parse failure, web-qa-2-export.log fixed helper, web-stream-export.log compatibility A/B, web-separated-export.log separate signal verification, web-final-export.log and web-idle-final-export.log clean final packaging; server.log/errors local test hosting; main-menu.png final native render; source-hashes.json six implementation/fixture source/staged matches; results.json observed browser/output/check counts and limits.
- specs/001-integrate-basement-stage/tasks.md and validation.md: cumulative scope, acceptance/evidence and limits; docs/project-changes-2026-11-14.txt: this per-file integration record.
No source editor imports/cache reset/shared-mesh changes by agent; existing large cleanup and dirty caches preserved. uid_cache.bin observed6B7DF2A88F1E88472FB502F5F8DBA209FC76B2E2C26683556C2EFB1510147687, same as N26 observation. Source original export_presets.cfg and B:/gameex/web user export untouched. Disposable Web build at C:/Users/BaoHo/AppData/Local/Temp/ArcanaWebMenu-20261127/index.html has final main menu and test-specific user-directory override; no QA autoload/HTML instrumentation in clean index export. qa.html retains test overlay only. Fresh export from source required for user-distributed build, no deployment/upload performed. Native tests/browsing used isolated save; no independent owner/reviewer acceptance, commit or push. Relevant diff check, audit/probe JavaScript syntax pass. Initial Python server attempt failed because Windows Store alias had no Python installed; loopback PowerShell server used instead, no installation. Temporary top-level server logs to be moved into evidence after stopping local server.

## N28 — Faster base player movement and impact-directed knockback (2026-11-27, planned)
User requests increased basic movement speed and knockback from hit direction instead of facing. Bao player movement/hurt scope explicitly authorized. Static cause: Player discards HurtArea3D direction; Hurt._enter uses -obj.forward()*8. Scope: Player scene base speed6->7.5m/s, forward attack hit direction into hurt, source-position fallback only for zero vector with known attacker; zero/unknown impact gets vertical hop without arbitrary facing-based horizontal push. Preserve magnitude8/hop5/damage/hurt duration/invulnerability/parry/shields and all maps/enemy speeds. AC: actual directional movement25% faster, all facing/impact combinations push with incoming vector, source fallback, collision stops against wall, protected hits do not launch, recovery restores controls. Rendered actual Player fixture and relevant regression; no generator/cache reset/independent acceptance. Implementation/verification pending.

### N28 user steering before completion — 2026-11-27
User explicitly sets base speed15m/s, superseding proposed7.5; implement15 (2.5times original6). Shader/art question is advice scope only: recommend coherent palette/lighting, restrained actor outline and MSAA rather than heavy screen effects; do not silently implement rendering changes. Existing Player.base_movement_speed cache initialized100 in source was already present and is overwritten with actual scene speed in _ready, preserve unrelated source.

## N29 — Face the B1 ladder during automatic climb (2026-11-27, planned)
User adds request to turn Foxy toward ladder rather than front-facing while climbing. Scope Bao local automatic ladder presentation. AC: vertical shaft segment faces authored ladder wall(-Z), side dismount faces route motion, camera-relative sprite direction correct, arrival supported and controls restored. Preserve 15m/s user base speed, fixed ladder speed3m/s, collisions and other stair behavior. Render actual B1 route and check facing while vertical. No independent acceptance asserted.

## N28/N29 FINAL —15m/s player, impact-directed recoil, facing B1 ladder (2026-11-27)
User supersedes proposed7.5m/s with explicit15m/s,2.5times original6. Player scene now exports movement_speed15; cached base is captured by existing _ready/stat pipeline. Enemy scene speeds, movement buffs/skill-tree arithmetic, dash costs/cooldowns and fixed ladder vertical3m/s unchanged. Actual input walking covered7.5000019m in30 physics ticks at60fps. Source base-cache initialization100 was pre-existing and overwritten at runtime, left intact. Initial apply_patch partially wrote the scene then failed to write Player script; inspected and completed exact source edits normally with PowerShell, no permission bypass/cache reset.
Player hurt callback now preserves flattened incoming hit direction, normalizes it, and falls back away from HurtArea3D.attacker position only when incoming direction is near zero. Hurt entry consumes/resets that vector instead of -forward(). Existing8m/s horizontal impulse,5m/s hop,0.5s hurt lock, damage/immune/parry/shield behavior retained. Unknown zero-source impact gets no invented horizontal direction; vertical hop remains. Body facing is retained while displacement follows hit. All16 facing/impact combinations verified at8m/s, actual four-direction motion observed, source fallback/zero/invincible/shield/repeated-hit protection verified, actual wall blocks displacement and recovery restores controls.
B1 vertical ladder segment explicitly faces authored north shaft wall(-Z), independent of approach/current body facing. Side dismount resumes facing route movement. No camera/map/animation asset change; existing run presentation retained. Actual B1 climb reaches(18.89961,11.0105,1.000021), grounded on B2, visibility/camera checks and direction samples throughout y2..10 pass. Castle stair and blocker/cancel checks remain passing at15m/s.
Final rendered Compatibility results: speed/knockback46/46, secret route/walls19/19, world routes/checkpoint/farm/ladder48/48 =113/113, all engine exit0. Initial secret run18/19 failed a pixel blend assertion because clear/faded screenshots used different animated idle poses/camera settling times; material alpha already0.22 and route/collision checks passed. Fixture now freezes same Player pose/physics and settles camera before baseline capture; error0.1652->0.00257 with no wall rendering code change. Final19/19 confirmed with same deterministic scene. Existing BattleFX UID fallbacks/CheatMenu anchor/B2 finite quota and shutdown ObjectDB/resources-in-use diagnostics remain. No final parse/invalid-call/missing-resource error observed. No new Web/export/full-campaign/all-slope test or independent reviewer acceptance; no commit/push.
User visual question handled as recommendation only: coherent stylized dungeon palette (cool shadows/warm torches), reduce noisy floor texture/saturation and overlapping VFX, restrained1px sprite outline and MSAA2x/4x for3D edges. Official Godot renderer docs confirm Compatibility supports MSAA3D/tonemapping/adjustments but not SSAO/SDFGI/FXAA; recommend compatible light effects rather than promising unsupported Web effects. No shader/lighting/material changes implemented in this group. Advice basis: https://docs.godotengine.org/en/4.5/tutorials/rendering/renderers.html and https://docs.godotengine.org/en/latest/tutorials/3d/3d_antialiasing.html ; assessment of scene visual clutter is an inference from inspected game scenes/captures, not a measured defect.
Files/purpose:
- scenes/player/player.tscn: explicit base speed15.
- scenes/player/player.gd: record hit direction/source fallback; face ladder wall on vertical assist segment.
- scenes/player/hurt.gd: consume incoming knockback direction instead of body facing.
- tests/speed_knockback_check.gd/.tscn: isolated real Player movement,16 facing/hit combinations, physical hit paths/protections/wall/recovery.
- tests/secret_room_walls_check.gd: stable same-pose pixel comparison; all authored movement checks still at actual15m/s.
- tests/world_interactions_check.gd: verify facing samples along B1 vertical climb in addition to existing routes.
- tools/audit_gameplay_cleanup.mjs: retain related speed/knockback fixture.
- specs/001-integrate-basement-stage/tasks.md and validation.md: user steering/acceptance/actual verification and limitations; docs/project-changes-2026-11-14.txt: cumulative status/file/integration record.
Evidence docs/validation/speed-knockback-2026-11-27/: runtime.log/errors first46 checks; runtime-final.log/errors repeats46 after final ladder steering; secret.log/errors initial18/19 and secret-final.log/errors19/19 corrected same-pose fixture; routes.log/errors47 original route checks at15 and ladder-final.log/errors48 with explicit facing; secret-room-audit.json records support samples/pixel blend; b1-ladder-landing.png actual arrival capture; source-hashes.json7 source/staged agreements; results.json counts/tuning/limits. Native fixtures use custom isolated data/save; real save/preferences and original export binaries untouched. Existing dirty cleanup/caches preserved. uid_cache.bin observedDA0B7ED421D42E6EDDAAF0DE132E8186859C36D5FAAE351C51CFBF4C54BE1149 differs from N27; no agent source editor/cache hand edits or resets, attribution of external cache changes not established. User authorization covers local Bao movement/hurt/presentation scope; no fabricated teammate approval. Diff whitespace/audit JS syntax pass.

## N30 — HealthbarsAndPotions, enemy balance, burn and boss recovery (2026-11-27, planned)
User explicitly authorizes this gameplay/UI change across Bao player/skills, Duy enemy/boss and Lam/Quan local stage pacing. No independent teammate approval or acceptance supplied. Preserve existing player.tscn movement8/dash15/cooldown1.5/parry0.3, export index path, vendor assets and dirty uid_cache. Shared boundary: float HP/damage through BaseCharacter/HitArea/player states, shield absorption and health_changed listeners; max HP/progression remains integer. No generator/shared mesh edits. AC: supplied pixel art displays HP including half points; skeleton family deals0.5 per hit, arcane mages1; authored roster retained; remove Basement interval1.5/projectile0.65 overrides; burn0.5 per second for1s with reliable final tick, no bonus extension, both fire ultimates ignite surviving targets; learned nodes gold including selected/hover; bosses resume attacks after direct damage/burn and complete phases/death. Reproduce before assigning boss root cause; rendered isolated fixtures and relevant existing player/HUD regressions, no real saves. Implementation/verification pending.

### N30 implemented — final validation pending
All requested local implementation items above are implemented; see the N30 cumulative project-change record for exact shared files and boundaries. Mage rule includes Skeleton Mage1; melee Skeleton Warrior0.5. Focused rendered48/48 and HUD39/39 passed. Extended final focused suite and actual map HP transition suite running. Legacy potion38/41 and obsolete EXP API fixture remain failed/incomplete, not acceptance. No teammate sign-off.

### N30 FINAL — 2026-11-27
- [x] Vendor pixel HP frames on Player/enemies/Dark Fairy with fractional HP/damage pipeline, shield/listener/stage/clone integration.
- [x] Skeleton Warrior0.5; mage family including Skeleton Mage1; remove Basement cadence/projectile nerfs; retain authored roster.
- [x] Burn0.5HP/second for1second, refresh without stacking, reliable final tick/pause/hurt handling; both fire ultimates ignite.
- [x] Learned nodes visibly gold under selection/hover.
- [x] Both bosses attack repeatedly under continuous hits/burn; explicit parry recovers; Fairy phases/death and Executioner summons/death verified.
- [x] Rendered58/58 focused +8/8 actual map HP/respawn +39/39 quick-HUD=105/105 in passing suites; source/staged35/35 hashes, diff whitespace/audit syntax pass.
- [ ] Historical potion suite update:38/41 with checkpoint inventory/old UID failures; unchanged checkpoint rollback policy. Legacy EXP suite update: obsolete exp_points access; not counted as passing.
- [ ] Full manual campaign/exports/independent reviewer-owner acceptance not performed; no teammate sign-off claimed.
Detailed per-file purpose, artifacts, known errors, fixed-burn bonus limitation and verification evidence are cumulative in docs/project-changes-2026-11-14.txt and validation.md N30 FINAL. User player/export edits and dirty cache preserved; no commit/push.

## N31 — Player5HP, one-HP segments, Skeleton family0.5 and other enemies1 (2026-11-27, planned)
User explicitly supersedes N30 Skeleton Mage interpretation: ALL skeletons including ranged mage0.5; ALL other enemies including bosses and special attacks1. Skeleton Mage source is already0.5 at this turn start; preserve it. Bao owns Player/HUD; Duy enemy balance; user authorizes this bounded change, no separate owner/reviewer acceptance asserted. Preserve all prior dirty N30 work, user movement/dash/parry/export changes and source cache. AC: base Player spawns with5HP, existing health upgrades still add HP; Player HP bar has5 one-HP segments at base, half damage empties half segment and1 damage one segment, segment count follows max HP; actual melee/ranged skeleton hits0.5, other mob/boss attacks1 including Executioner skill (remove prior+1 bonus). Preserve vendor gold/red art and prior boss/burn fixes. Scope: Player scene max_health, small HUD separator overlay, Executioner damage/special-attack arithmetic, existing combat fixture plus new rendered HP checks; no map/generator/cache edits. Isolated rendered focused/runtime verification and cumulative per-file record required. Implementation pending.

### N31 FINAL — Player5HP / whole-HP divisions / skeleton0.5 / others1
- [x] Player base5HP; rank2 health upgrade7HP; preserve existing player tuning.
- [x] One HP per Player bar segment:5 base segments, half hit half segment, whole hit one segment; count follows upgrades.
- [x] All skeletons including Mage0.5; other enemies/bosses1, including Executioner special attack.
- [x] Rendered29/29 HP/damage +59/59 combat +8/8 actual map HP/respawn =96/96 PASS; all engine exit0;38/38 selected source hashes agree.
- [x] Cumulative per-file/integration/verification/error/limit record and images/logs saved under docs/validation/hp-segments-damage-2026-11-27/.
No independent teammate acceptance or commit/push. Existing N30 historical Potion/EXP test drift remains separately open; no new full campaign/export acceptance.

## N32 — Expired summon reference breaks typed-array filtering (2026-11-27, planned)
User reports Array to Array[Node3D] assignment plus filter callback Cannot convert Object to Object at arcane_enemy.gd89/_begin_attack. Actual user Godot log confirms exact stack. Static cause: summons typed lambda Node3D parameter converts an already-freed Object before is_instance_valid can reject it; failed filter returns untyped empty Array and typed assignment raises a second error. Earlier14s boss fixtures did not cover natural summoned-unit18s lifetime expiry. Duy enemy lifecycle scope, user authorizes fix; no independent owner/reviewer acceptance. AC: prune freed and queued-for-deletion summon entries without conversion/reassigning typed array, preserve valid entries/order/Array[Node3D] type, repeat attacks/resummoning after natural expiry and killed/free units, no filter/assignment errors. Scope only local Arcane summon pruning and focused lifecycle regression, preserve boss balance/burn/HP and user's newly modified Castle scene with placed Executioner; no map/cache/generator/save changes. Record reproduction and fixed runtime evidence separately. Implementation pending.

### N32 FINAL
- [x] Exact expired-Node3D filter and typed-array assignment errors reproduced before fix (1 failed check, exit1).
- [x] Reverse in-place invalid/queued/null pruning; preserve Array[Node3D], survivor order and array storage.
- [x] Rendered natural18s expiry, killed-unit recovery, replacement summon and Necromancer checks15/15 PASS, exit0; tested source/scene3/3 hashes agree.
- [x] Cumulative per-file/integration/evidence/error/limit record updated; Castle user edit hash unchanged.
No full campaign/export/independent acceptance or commit/push; prior unrelated open test issues unchanged.


## N33 — Straight view, draggable skill menu, HUD shortcuts, Garden stations and bosses (2026-11-27)
User explicitly requests this bounded Bao UI/camera, Lam/Quan map/farm and Duy boss slice; no independent owner/reviewer agreement claimed. Clean git baseline observed. Preserve existing combat, saves, door IDs/locks/targets and floor progression. AC before implementation: camera yaw0 with matching screen-relative movement; left-drag book header and graph background without buying skills accidentally; separate clickable book T and backpack B adjacent to Q; farm inventory tab Nông sản; usable enchant/brewing tables beside Garden seed merchant using bundled assets/current recipes; bosses visibly larger with twice HP; doors against perimeter walls with surrounding local obstructions removed; basement foreground visibility clarified separately. Scope: camera/HUD/skill layout+graph/inventory/farm, local stage scene placement, two boss scenes and focused checks. Validation: disposable isolated-user-data Godot rendered input, navigation/door arrival/collision and menu/station/boss checks plus captures; source cache and real saves untouched. Full campaign/export and independent review remain outside acceptance. Implementation pending.

N33 clarification: user screenshot confirms entire floor/walls vanish near ladders/door blocks; remove floor-based render hiding (retain secret reveal and ceiling-only hiding) and basement wall-fade helper. User additionally requests basement torch asset repair; reuse textured KayKit mounted model and replace cube flames. Boss increase uses visual sprite1.4x, HP2x; body collision/AI/damage unchanged.

### N33 FINAL
- [x] Requested camera/HUD/drag/inventory/station/boss/door/visibility/torch implementation completed within recorded scope.
- [x] Rendered Godot4.7.2 focused66/66 PASS, exit0; actual input and seven door floor-support checks; captures inspected.
- [x] All166 runtime script/scene/resources match staged project; 178 selected total source/staged hashes agree.
- [x] Cumulative per-file/integration/evidence/error/limitation record in docs/project-changes-2026-11-14.txt and validation.md; artifacts under docs/validation/layout-refresh-2026-11-27/.
No full campaign/export, full boss fight/complete ladder-endpoint acceptance or independent owner sign-off; existing warnings remain. No commit/push.


## N34 — Show only the occupied basement floor (2026-11-27, planned)
User reports N33 simultaneous floors lets upper geometry obscure the occupied lower floor; explicitly requests each floor separately. This supersedes N33 both-visible behavior and acceptance. Lam/Quan local presentation boundary; user authorizes correction, no independent review claimed. Preserve all current dirty work including user B2 root translation+5, torch/scene edits, generated UID files and dirty tracked caches. Scope: basement_floor_visibility.gd, focused regression, update superseded layout fixture and retention/evidence docs. AC: B1 visible/B2 hidden below; B2 visible/B1 hidden above; no all-hidden state during ladder movement, normal jumps or door contact; select actual floor surface including edited root transforms; checkpoint/door arrival updates immediately; secret reveal/ceilings/collision policy preserved. Validation: reproduce old overlap, isolated rendered actual scene Player F climb/jump/door arrivals plus exact layer assertions and captures; no map/Player/camera/save/generator/cache edits.


## N35 — Remove double jump and wall slide (2026-11-28, planned)
User adds this request while N34 floor verification is in progress; preserve and complete both. Bao Player/movement/skill-tree ownership, GameManager narrow legacy-SP-load boundary; user explicitly authorizes removal, no independent teammate sign-off. AC: one ground jump only, no second impulse while falling or touching walls; ordinary gravity/no wall-slide state or wall jump; keep existing short coyote grace for walking off a ledge; remove double-jump purchase/UI and ignore legacy rank; refund recorded legacy double-jump spending on load without changing other allocations, inventory or unknown save fields. Scope Player initialization/bonus application, PlayerState jump eligibility, Fall transition/control, Player scene state removal and inert legacy wall-state fallback, progression/UI catalog, targeted load migration, focused rendered input regression. Preserve enemies/shared BaseCharacter, camera, maps, combat and real saves/caches. No generator/commit/push.

N35 clarification (2026-11-28): user explains removal is to prevent jumping outside maps, concerned about missing cells. Add rendered B1/B2/B3 cardinal perimeter jump/push checks and hidden-GridMap collision rays. N34/N35 do not remove any map cells or change collision data. Preserve user-authored current scene transforms.

### N34/N35 FINAL — 2026-11-28
- [x] N34 floor isolation/actual-height/landing/checkpoint correction, rendered19/19 PASS; replaces N33 both-visible acceptance.
- [x] N35 one ground jump and removed wall slide/jump/upgrade with narrow legacy-SP refund, rendered20/20 PASS.
- [x] User containment concern:12 actual wall-jump samples across B1/B2/B3 and hidden GridMap collision rays,48/48 PASS; sampled coverage only.
- [x] All3 final engine exits0; 175/175 source/staged hashes match; Basementfull scene/cells unchanged from N34 start.
- [x] Cumulative per-file/integration/evidence/errors/limitations recorded in docs/project-changes-2026-11-14.txt and validation.md; artifacts docs/validation/movement-floor-containment-2026-11-28/.
No full campaign/export/exhaustive boundary/coyote-grace or independent acceptance; existing warnings retained. No agent commit/push.


## N36 — Player trapped beside wall-mounted door (2026-11-28, planned)
User screenshot shows left side of right-hand B3 door; requests correction of inability to move. Static finding: shared door solid box is offset1.2m in front of visual door and centered at ground height, leaving a capsule-width pocket against north wall and overlapping the visible front interaction apron. Hypothesis: this offset causes penetration/snags; reproduce with actual Player/physics before claiming cause. Lam/Quan local shared door-scene boundary with Bao movement integration; user explicitly authorizes fix, no independent owner sign-off. Scope: door.tscn solid shape alignment only if reproduction supports it, focused rendered all-door approach/escape/near-wall collision and real F round-trip/lock checks, audit/evidence docs. AC: visible front apron has no door-body overlap, actual inputs can leave either side/front, door stays solid at its visual plane and perimeter walls remain intact, nearby F still transitions between B3/B2 with safe supported arrivals, locks/IDs/targets/Spawn/areas preserved. Preserve all dirty N34/N35/cache/generated work. No map cell deletion, Player refactor, generator, real saves/preferences or commit/push.

### N36 FINAL
- [x] Actual door/wall trap reproduced: before2/6 PASS, central Player cannot retreat and stays off-floor.
- [x] Align only shared solid shape to visible door and above-floor extent; preserve area/Spawn/locks/routes/walls/cells.
- [x] Rendered73/73 PASS, exit0: all7 door approach/retreat/support and solid planes, wall-side escape, lock/control restore and real B3/B2 F round trip.
- [x] 171/171 selected hashes agree; cumulative per-file/verification/error/limit record and artifacts docs/validation/door-clearance-2026-11-28/.
No full campaign/export/exhaustive corner/independent review or commit/push; existing diagnostics remain.


## N37 — Freed source passed into HurtArea3D.take_damage (2026-11-28, planned)
User reports exact argument3 previously-freed Object / expected Node3D conversion error. Shared damage-receiver boundary impacts Bao Player/parry/projectiles, Duy enemies/delayed spells and Lam potion areas; user authorizes bounded lifecycle fix, no independent owner/reviewer approval claimed. Static finding: typed source:Node3D conversion happens before take_damage body; delayed Fairy spell retains a Node3D source and can hit after source is freed. Exact user call site unknown without stack, so distinguish reproduced caller from hypothesis about user's original path. Scope HurtArea3D boundary/source attribution and focused rendered regression; caller changes only if evidence requires. AC: freed/queued/null sources deliver intended damage with null attribution, live sources still reach parry/direction consumers, nested signals restore safe prior attribution even if source is freed during callbacks, no new argument conversion/script error; actual delayed spell after caster deletion reproduces then passes; preserve combat values, timing, signal signature, maps/caches/dirty work. Real saves untouched; no generator/commit/push.

### N37 FINAL
- [x] Exact freed third-argument error reproduced in real delayed Fairy spell; before1/2, exit1.
- [x] Safe Variant entry/source validation and live typed attacker accessor; preserve damage/signal/caller behavior.
- [x] Rendered18/18 lifecycle and59/59 existing combat regression PASS, both exit0; 170/170 selected source/staged hashes agree.
- [x] Per-file/integration/evidence/errors/limits recorded cumulatively; artifacts docs/validation/damage-source-lifecycle-2026-11-28/.
Original user call stack unknown; full campaign/export/all lifecycle timings and independent sign-off not performed. Existing diagnostics retained; no commit/push.


## N38 — Restore wall fading without hiding floors (2026-11-28, planned)
User reports walls no longer fade near Player. N33 disabled helper in basement to avoid disappearing terrain; N34 now correctly selects occupied floor. Bao camera and Lam/Quan map presentation shared boundary, user authorizes bounded correction; no independent owner agreement claimed. AC: foreground walls covering actual Player fade locally and restore when moving away; source GridMap cells/collision/shared resources and child floors remain intact; inactive floors stay hidden with no stale proxy visibility; support floor stays opaque; story-camera takeover restores rendering; preserve fixed view, movement, doors and all dirty/cache work. Scope camera_rig.gd enable helper, wall_occlusion.gd self-render-only mechanism or safe wall selection based on available engine API, focused rendered unit/actual-floor/ladder integration and evidence. No geometry/collision edits, generators, real saves or commit/push.


## N39 — Castle arena surface and mounted torch placement (2026-11-28, planned)
User adds: restore solid when no longer occluding, arena decorations near Castle mini boss must not become see-through, and fix protruding torches. Lam/Quan scene/art presentation plus Bao helper boundary, user authorizes bounded edits; no independent review claimed. Static candidate: F1/World/ArenaFloor is an elevated decorative GridMap incorrectly treated as an occluder; floor-name exclusion must cover it. AC: ArenaFloor stays opaque under actual Player; walls fade/restore normally; inspect actual mounted-model back plane and align affected torch anchors/orientation to existing wall faces, preserve lights/resources/collision/map cells. Scope wall helper floor classification, named torch transforms in basement_full/basement_b3/castle only after measurement, focused rendered arena/torch checks and evidence. Optional floor/trần wording clarification pending; preserve established opaque support-floor/per-floor policy while doing independent work. No terrain generation/library regeneration, save/cache edits or commit/push.

N39 clarification: user first selected opaque support floors / restore walls when clear, then narrows scope to handling current wall/arena/torch issues and skipping separate solid-floor work. Preserve existing terrain/floor policy; floor-container exclusion remains the necessary no-disappearing-map guard and ArenaFloor-specific rendering correction. No new floor geometry/policy task.


### N38/N39 FINAL
- [x] Restore local wall fade near body/sprite edges and opaque restoration when clear; preserve source collision/cells/shared materials and parent visual containers.
- [x] Preserve existing per-floor policy and real F ladder; skip separate solid-floor feature per latest user instruction.
- [x] Castle mini-boss ArenaFloor remains authored/opaque while occupied; Castle walls fade and restore.
- [x] Align44 mounted torches (Basement12, B3 four, Castle28) upright/inward with .02m back-plane contact; retain model/light properties.
- [x] Rendered13/13 actual basement,18/18 generic wall and52/52 arena/torch =83/83 PASS, all exit0;172/172 source/staged matches; diff whitespace and audit syntax PASS.
- [x] Cumulative per-file/integration/evidence/error/limitations record and artifacts saved in docs/validation/wall-arena-torches-2026-11-28/.
- [ ] Full campaign/export/all camera angles, historical full layout suite and independent teammate review not performed. Existing UID/anchor/B2/shutdown diagnostics retained. No commit/push.


## N40 — Return to title and unified scene loading (2026-11-28, planned)
User requests replacing in-game Quit with Return to main menu and adding consistently designed loading between scenes. User authorizes Bao menu/UI/input and bounded GameManager transition integration across Lam/Quan stages; no independent owner/reviewer acceptance claimed. Preserve all existing dirty changes including newly modified garden.tscn and editor cache. AC: pause home action and confirmation say Về menu chính, cancel retains game, accept returns to actual title without quitting or writing/deleting checkpoint save; title Continue works repeatedly in same process at exact saved checkpoint; New Game/settings retain behavior. Common transition covers new/continue/doors/respawn/title, renders before loading, uses nonblocking resource load with progress and existing Arcana stone/gold/Foxy assets, covers scene-ready frame then releases input/pause, prevents duplicate/F9 reset during load, and recovers failed load without blank/stuck screen. Existing stage locks/spawn/health/checkpoint rules retained. Scope ui/pause_menu.gd, ui/main_menu.gd, scripts/autoload/game_manager.gd, new ui/scene_loading.gd, focused rendered transition and actual door regression fixtures; no autoload/project registration required, map geometry/scene changes or generator. Lazy GameManager-owned CanvasLayer survives scenes. Main-menu Continue currently relies on first-ever register_stage bootstrap; must explicitly restore saved target/spawn after returning to title. Check rendered title/pause/loading/transition states, save bytes, held input/duplicate requests, failed load and smaller window layout; independent full campaign/export review remains open.


### N40 FINAL
- [x] In-game Về menu chính with checkpoint reminder/cancel; confirmed action reaches title without application quit or save-file mutation.
- [x] Unified persistent loading for new/continue/doors/respawn/title using existing stone/gold/violet/Foxy assets, destination/progress and ready-frame reveal.
- [x] Repeated same-process Continue restores saved B2/Garden scene+checkpoint; menus/pause/input release cleanly.
- [x] F9/duplicate/lock guards and recoverable keyboard error return; failed title start can retry.
- [x] Rendered44/44 focused and73/73 existing actual-door regression PASS,117/117 final assertions, all exit0;171/171 hashes, whitespace/audit syntax checks pass.
- [x] Cumulative per-file/integration/evidence/errors/limits record and six inspected UI images under docs/validation/menu-scene-loading-2026-11-28/.
- [ ] Full campaign/cinematic/export/controller coverage and independent owner review not run; known UID/anchor/quota/repeated-state and exit cleanup diagnostics retained. No commit/push.


## N41 — Safe loading pause across editor suspension (2026-11-28, planned)
User supplies exact SceneTree suspended/set_pause error at scene_loading.gd156 after N40. Bao UI/input/shared transition scope; user authorizes bounded fix, no independent reviewer acceptance. Engine source and local4.7.2 ClassDB show editor suspension separate from gameplay paused and not script-exposed; render/process_frame signals can continue while suspended whereas normal Node processing is suppressed. AC: all loading pause writes and async menu-resume writes wait for a real Node._process callback; scene swap waits for regular processing too; do not force editor resume or discard existing pause ownership; cover/errors/continuation/doors retain behavior. Scope loader frame gate, GameManager safe pause adapter, asynchronous close paths in PauseMenu/InventoryMenu/CheatMenu and focused rendered suspend reproduction/regression. Read-only local debugger harness only in isolated project for exact suspension where feasible; record actual observed result vs limitations. Preserve user dialogue/project config/cache and all dirty work; no generators or real saves.

## N42 — Opening refusal returns to title (2026-11-28, planned)
User edited possession.dtl opening/question/accepted prose and requests No -> main menu. Preserve those edits verbatim; replace only rejection-loop branch with decline signal/end. Scene-local basement_story adapter records decline only during possession and returns via common menu/loading after normal Dialogic completion/restoration; no accepted/seen flag or save for refusal. Yes remains normal progression/save. Validate actual Dialogic choices for No/Yes, no loop or lingering dialogue, title/New Game can reopen offer, controls/camera restored on acceptance and saves preserved. Historical story fixture's No-loop expectation must be updated within opening segment; full unrelated legacy story suite not required. Shared boundary Bao transition/UI and Lam/Quan story; authorized user request, no independent owner acceptance.


### N41 FINAL — loading/editor suspension
- [x] Exact engine error reproduced with native debugger suspension, before fix.
- [x] Regular-processing pause/swap gates; safe persistent-menu closure and continuous loading pause ownership.
- [x] Final native17/17, existing menu/loading44/44 and actual doors73/73 PASS; no final suspended-pause/script errors.

### N42 FINAL — opening refusal
- [x] Preserve user's revised opening/question/Yes prose verbatim; only No becomes decline/end -> existing main-menu transition.
- [x] Actual No/Yes19/19 PASS: no acceptance/save on refusal, usable title/New Game retry, normal controls/camera/save on Yes, Continue skips completed opening.
- [x] Historical opening test expectation updated; full legacy story/loot suite not run.
N41/N42 final153/153 assertions;194/194 hashes; cumulative per-file/integration/evidence/error/limits record and3 inspected images in docs/validation/suspension-opening-return-2026-11-28/. Full campaign/exports/exhaustive debugger stepping/independent owner review remain unperformed; known exit cleanup diagnostics retained. No commit/push.

## N43 — Make weapon combos easier to steer and equipment status readable (2026-11-28, planned)
User says attacks feel stiff and asks to try improvements; also asks to replace the unsupported-looking equipped-item check glyph and keep text readable. Bao Player combat and inventory UI ownership; user explicitly authorizes this bounded change. Preserve current charge/tempo/damage/combo count/hit windows/dash and save behavior. Acceptance: during a light combo, directional input gives restrained movement (target 45% of walk speed) while keeping current facing/attack direction; no input still stops horizontal movement; spear's existing hit-window lunge remains authoritative; charged attacks and cancel/recovery rules stay unchanged. Replace the equipped ✓ glyph with a plain ASCII Vietnamese badge `TRANG BI`, sized/contrasted to fit item tiles; update the inventory hint so the status is explained without a special glyph. Checks: focused rendered weapon-combo fixture asserts responsive bounded movement and existing combo timing/hits; inventory fixture asserts the readable equipped badge and visually checks normal and compact viewport text. Scope only weapon attack state, inventory menu, their existing focused fixtures, tasks/validation/changelog and evidence. No VFX, weapon tuning, stats, maps, enemy/shared BaseCharacter, font resource, save or cache changes. No independent teammate review claimed.

### N43 status — implemented; runtime verification pending
- [x] Light combo now applies 45% directional movement while retaining attack facing; no-input stop and spear hit-window lunge remain in their original paths.
- [x] Equipped-item check glyph replaced with outlined `TRANG BI` text; equipped icon is lowered to keep the status label clear. Inventory hint explains the label.
- [x] Focused combo and inventory fixtures updated to assert steering and the text badge.
- [x] `git diff --check` passes.
- [ ] Godot rendered combo/inventory checks and visual review not run: no Godot executable/process was available in the authorized workspace environment. Treat runtime behavior and visual legibility as unverified until those checks run.
No other project task was changed; no reviewer agreement or runtime acceptance claimed.

## N44 — Fade only lower-screen walls covering Player (2026-11-28)
User clarification: "behind" means walls lower on screen, on the camera side, that visually cover Foxy; it does not mean behind the Player's facing direction. This supersedes N18/N39 side-wall fade behavior, not floor/ceiling policy. Bao camera presentation boundary, user explicitly authorizes the change. Acceptance: an upright wall must cross an existing camera-to-Player sightline and its ground-projected center must be lower on screen than Player; upper-screen and lateral walls remain opaque even if an edge ray crosses them. Existing overhead/support-floor rules, gradual restoration, camera framing, authored cells/materials/collision, and story-camera restore stay unchanged. Scope camera helper, focused generic and actual-basement/Castle fixtures, task/validation/changelog. Godot rendered check required by camera constitution rule. No map/cell, shared mesh, camera path, enemy, save, cache, generator, or unrelated N43 edits.

## N45 — Increase ordinary enemy HurtArea shapes by 25% (2026-11-28)
User requests 25% larger hurtboxes and reports Duy approved the proposed mob scope. This turn's static review narrows the implementation to scenes that actually have a separate `Direction/HurtArea3D/CollisionShape3D`: Crab (and inherited ZoneCrab), Skeleton Warrior, Skeleton Mage, Starfish, Evil Wizard 1 and Evil Wizard 2. Acceptance: scale only each HurtArea collision shape uniformly by1.25; do not change shared body CollisionShape resources, enemy body movement/collision, damage, detection, AI, health or bosses/summons/projectiles. Pelican and Mushroom have no separate HurtArea in their PackedScenes and use body collision/other hit paths; do not enlarge their body collider as part of this approval. User reports Duy approval for the proposed list; direct teammate review is not observed in this thread. Static checks: inspect every target scene node and verify body/detection shapes remain unchanged; `git diff --check`. No Godot run unless separately requested.

## N46 — Prevent ordinary ground mobs from visually stacking (2026-11-28)
User reports ordinary enemy sprites pile together when mobs approach each other. Static finding: ordinary land enemy roots use collision layer8 and mask1, so their CharacterBody motion ignores layer8 peers. Boundary: ground mobs only (Crab/ZoneCrab, Skeleton Warrior/Mage, Starfish, Evil Wizard1/2); add peer-body collision while preserving world, Player, hit-area, detection, damage and projectile behavior. Exclude Pelican flight, mushrooms/carryables, bosses, summons, barrels and projectiles. User reports Duy approved this separate enemy-collision scope; no direct teammate sign-off is claimed. Acceptance: clustered actual mobs keep distinct body/sprite positions; wall/Player collision, chase/attack, death and rescue routes remain usable. Godot runtime validation pending.

## N47 — Reflect hostile projectiles on parry (2026-11-28)
User asks that parried projectiles fly back. Bao Player parry and shared HitArea source dispatch affect Duy projectile scripts; user reports Duy approved this separate scope. Include only traveling Skeleton/Arcane bolts (shared skeleton bullet), Barrel bullet and Pelican bullet. On successful parry, reverse current velocity, reassign attacker to Player and switch the projectile HitArea mask from Player hurt layer4 to enemy HurtArea layer16; keep projectile body/world mask, damage value and lifetime. A returned hit consumes the projectile once, disables its hit area before deferred deletion, and a wall collision also consumes it. Preserve regular enemy parry behavior. Exclude stationary Fairy AoE and Player-owned projectiles. Acceptance/checks: parried bullets survive the initial Player hit, travel opposite their incoming vector, hit at most one enemy, disappear on that hit or a wall/timeout; ordinary enemy parry, un-parried projectile damage and unrelated projectile types retain behavior. No runtime validation yet.

## N48 — Give each melee weapon its own attack sound (2026-11-28)
User reports sword-like shared audio across weapons and requests a distinct attack sound per equipped melee weapon. Bao combat/audio boundary. Map current kinds sword, axe, spear and dagger to distinct existing clips (sword attack1, chop1, sword attack2 with lower pitch, sword attack3 with higher pitch); route light and charged attacks by equipped kind. Keep attack timing, effects, damage, volume bus and inventory unchanged. Acceptance: each kind resolves to its intended distinct resource and no kind falls through to the shared generic weapon cue; audio playback/levels require an in-game listen check. No runtime listening validation yet.

## N49 — Aim Skeleton projectiles at Player position when released (2026-11-28)
User reports Skeleton projectile aim is locked at attack-animation start and misses a Player who moves during the windup. Duy owns Skeleton enemy AI; user reports Duy approved this bounded change. At the existing ranged Skeleton animation attack event, refresh `attack_target` from the current live `found_player` position immediately before creating/launching the bullet. Preserve launch speed, damage, range check/start timing, attack animation and other enemies' aim rules. Acceptance: a Player who moves during windup is targeted at release; static Player still receives the existing aim; melee Skeleton, Wizard, Pelican and other enemy attacks remain unchanged. Godot runtime verification pending.

## N51 — Evil Wizard projectile visual (2026-11-28; reverted at user request)
User asked Evil Wizard's fireball to look different from Skeleton Mage's projectile; Duy approval was user-reported. The pixelfx attachment attempt produced an `add_child` error because `BattleFX.elemental_orb()` already parents the visual. User then asked to switch back to the original asset. Removed the Wizard-specific visual integration and its unused `follow_projectile` helper option; Wizard again uses the existing shared projectile sprite. Keep projectile body, hit behavior, damage, speed and timing unchanged. No new art was generated.

## N52 — Reliable touch activation for ordinary checkpoints (2026-11-28)
User asks to review checkpoint behavior against familiar game checkpoints. Static review found the save/continue/death-reload flow already persists a checkpoint ID, respawns at its authored Spawn with full health, and resets the stage. Gap: the ordinary contact callback called the interaction-gated F action, so a temporary state that blocks interaction could discard first contact without another enter event. Keep the established touch activation and optional F re-save; make touch independent of `Player.can_interact()`, retry while a living Player remains overlapping, guard current/empty checkpoints and paused/loading/conflicting/wrong-stage states, and make the prompt accurately say `Chạm / F: Lưu`. Bao checkpoint/player boundary; no direct teammate review claimed. Acceptance: contact saves once even if first attempted during a temporary interaction lock; remains safe while paused/loading/dead, checkpoint-conflicted or outside active stage; F re-save and ordinary save/respawn behavior remain. Scope: checkpoint.gd, task/validation notes and cumulative change record. Godot runtime respawn/contact playtest required by constitution; no generators, GameManager/save format, stage maps, or inventory rollback policy changes.

## N53 — Make checkpoint rollback consistent across skills and chest loot (2026-11-28)
User clarifies checkpoint review includes enemy state, XP, inventory/equipment and Skill Menu; “được phép” confirms skill points and purchased skills should follow the checkpoint snapshot. N09 already records user-selected XP/level/inventory rollback, with world unlock flags preserved and post-checkpoint EnemyZone kills returning on death. Extend the same snapshot to skill_points, allocations/spending, weapon form, unlocked skills and selected ultimate. Also snapshot only the chest reward claim data needed to undo a claim whose item/EXP inventory is rolled back; retain the chest's rolled contents so a death does not reroll loot, while pre-checkpoint claims stay claimed. Preserve doors/story/boss world unlock flags. The shared GameManager save/checkpoint boundary has Lam approval reported in N09; user separately reports Lam approved the chest presentation/indicator request. Both are reported coordination, not direct teammate sign-off. Bao owns skill state. Acceptance: dying after checkpoint restores all above progress without skill-point/XP mismatch or lost claimed chest reward; later checkpoint commits the new state; Continue without death keeps latest live state; unrelated unlock flags remain. Godot death/Continue/chest/skill-menu playtest required; no SaveSystem version change.

## N54 — Guide players to visible-world chests (2026-11-28)
User requests a chest opening animation and an on-screen-edge arrow pointing toward a chest while it is off camera, except hidden chests. The floor-clear chest already has a five-frame opening sequence; preserve/review it, and add an off-screen directional indicator only for eligible unclaimed ordinary chests. Hidden SecretChest must never emit the indicator. Lam/Quan map and loot-presentation boundary; user reports Lam approval for this bounded presentation change, not direct teammate sign-off. Acceptance: indicator appears only when target is off-screen and loot remains, direction tracks camera/player view and screen edges, hides when chest is visible/claimed, and never reveals SecretChest; opening sequence remains clear and re-entry/reload is stable. Scope chest presentation script/scene and focused visual fixture if appropriate; no generator, loot table/content/rng changes, collider or map geometry.

## N55 — Block gameplay menus while dialogue is active (2026-11-28)
User requests no Skill/Inventory/other gameplay menu input during a running dialogue. Bao UI/input boundary. Acceptance: skill tree, inventory, cheat and pause menu open paths refuse during active Dialogic timeline; F9/New Game cannot interrupt it; normal dialogue choice/advance and menus after dialogue continue unchanged. Scope only UI/GameManager input guards and task/validation/changelog; no Dialogue prose/choice or opening-refusal flow changes. Verify real Dialogic input and each menu entry path in Godot when available.

## N56 — Remove opened chest and simplify its off-screen marker (2026-11-28)
User says the chest should disappear after opening, and the off-screen marker should use only a small icon with the directional arrow, without the text badge. Keep the existing five-frame opening sequence. Spawn/restorе pending rewards first, then free the chest and its indicator; when loading an already-open chest, restore any outstanding drops before removing that chest. Show the compact chest icon/arrow only for unopened eligible chests off-screen; keep hidden SecretChest excluded. Lam presentation approval was reported in N54. Preserve N53 claim reconciliation, rolled items, drop IDs, loot table/RNG and pickup behavior. Acceptance: opening sequence completes, chest vanishes while spawned drops remain collectible; open-chest reload recreates each outstanding drop once then removes the chest; indicator is compact, has no text label, points directionally, hides on-screen and never appears for SecretChest. Scope floor_clear_chest.gd, chest_offscreen_indicator.gd, this task/validation and cumulative changelog. Godot visual/open/reload test pending.

## N57 — Descend the Basement and Castle stairs (2026-11-28, planned)
User requests usable descent at the upper ends of the Basement ladder and Castle staircase, following the existing F interaction and automatic traversal. Lam/Quan map-owner approval was explicitly confirmed by the user for this separate change. Preserve the existing ascending endpoints, trigger shape, route/collision-aware Player movement and floor transitions. Acceptance: F prompt clearly says `Xuống thang` / `Xuống cầu thang` at the upper landing; interaction traverses to the exact existing lower entrance/landing; descent remains floor-supported and does not snag on Castle railing; ascent continues unchanged. Scope: `levels/objects/automatic_stairs.gd` only for direction-correct readable prompt; `levels/level_1/basement_full.tscn` reverse ladder trigger at B2 `(19, 11.2, 1)` back to B1 `(17, 1, 1)`; `levels/level_1/castle.tscn` reverse stair trigger at F2 `(7, 9, 26.5)` back to F1 `(7, 1, 45.5)`; task/validation/cumulative changelog. No movement, collision, map cells, stair mesh, progression or save changes. Required route/landing Godot playtest remains outstanding until performed.

### N57 — Implementation status (supersedes planned label above)
Implemented the two reverse routes and direction-specific F prompts as scoped. Endpoint math and unchanged ascent configuration were statically reviewed; `git diff --check` passed. Godot playtest was not run, so trigger visibility, route completion, landing support, Castle railing clearance and ascent regression remain unverified. See the N57 validation entry for details. No commit/push.

## N58 — Direct active-skill keys and dedicated weapon throw (2026-11-28, planned)
User specifies Z/X/C/V should each cast one of the four active slots, E should be dedicated to the neutral weapon throw, and Rage/ultimate remains R. User confirms each active key should cast directly rather than only select a slot. Bao Player/skill/input boundary; direct user authorization, no separate teammate sign-off claimed. Acceptance: press/release Z/X/C/V selects and casts slots1–4 through the existing mouse aim, cooldown and cast-state path; hold-to-aim remains intact; E starts the same mouse-aimed throw only for an equipped neutral main weapon; R remains ultimate; X no longer triggers carry (K remains); U stays as an optional generic cast key for the currently selected active skill; menus/dialogue and controller bindings retain their guards. Update HUD/Skill Tree/settings/help labels and `README.md`. Migrate only exact saved legacy defaults (1–4, carry X/K, skill U/E, ultimate R/I) so new defaults apply to existing settings while custom bindings remain intact. Scope: `project.godot`, `scripts/autoload/game_settings.gd`, `scenes/player/player.gd`, `scenes/player/states/skillstate.gd`, `ui/player_hud.gd`, `ui/skill_tree_layout.gd`, `README.md`, this feature record and cumulative changelog. No combat balance, mouse targeting, save/checkpoint schema or unrelated action remaps. Static input-conflict and diff checks; no gameplay test requested/performed.

### N58 — Implementation status (source complete, runtime pending)
Implemented the requested direct key flow. Z/X/C/V each select their slot on key-down and use the existing mouse-aimed cast on key-up; existing hold-to-aim and cooldown checks remain in the Player path. E uses a separate `weapon_throw` action and only requests a neutral main-weapon throw; U remains an optional cast trigger for the selected unlocked skill. R is now the sole default ultimate key. K remains for carry; X is free for skill 2 and still works as Dialogic advance while talking because Player input is guarded during dialogue. Existing settings files migrate exact prior defaults; custom bindings are otherwise retained, including moving E off the generic skill action and moving a custom X carry binding away from skill 2. HUD keycaps/tooltips, Skill Tree ultimate marker, settings Help and README match these controls. Static review and `git diff --check` pass. No test or Godot playthrough was run; keyboard press/release timing, aiming and old-settings migration remain runtime-unverified.

## N59 — Buff Wind C, Quét Kiếm Phi Gió (2026-11-28)
Owner: Bao (Player combat/skills/Skill Tree). User directly requested the buff; no separate teammate review claimed. Increase base travel distance from 1.5 m to 2.5 m and keep the existing +0.5 m per `evo_wind_gale` rank. Use that same reach for the straight-line hit check, which damages every eligible enemy along the path. If any target's health crosses from above zero to zero from this dash, omit the normal six-second skill cooldown so it is ready again as soon as the cast state ends. Preserve damage scaling, hit width, aiming, VFX, movement method and all other skills. Update the Skill Tree description. Acceptance: C moves farther; each enemy intersecting the line is damaged once; enemies outside it are unaffected; a lethal hit on any one target resets cooldown; a nonlethal hit retains normal cooldown. Static review and `git diff --check`; Godot playtest of path, multiple targets and lethal/nonlethal cooldown behavior is required by the project constitution and remains outstanding unless run and recorded.

## N60 — Fix Basement B2 downward ladder route (2026-11-28)
User reports the B2 descent is broken. Static route comparison found that the negative ladder height made the shared stair script descend vertically at the upper Area3D's x/z, then move horizontally after reaching B1 elevation. The existing ascent instead moves horizontally at the upper landing before climbing its shaft; reversing it requires the same horizontal-at-top segment and vertical shaft at x=17. Owner boundary: map traversal script, within the previously user-approved Basement/Castle descent work; no new independent teammate review claimed. Change only negative-height ladder route construction in `levels/objects/automatic_stairs.gd`: route from the upper trigger to the final destination plus the absolute ladder height, then descend to the final B1 point. Positive-height ascent and stair routes remain unchanged. Acceptance: B2 descent follows upper point `(19, 11.2, 1)` → shaft top `(17, 11.2, 1)` → B1 landing `(17, 1, 1)`; the existing B1→B2 route and Castle stairs are unchanged. Static route/diff review; actual B2 descent and return-to-B2 playtest is outstanding.

## N61 — Garden/Castle story beats, boss chests and destination placeholder (2026-11-28)
User directly requests the narrative beats and Coming Soon screen. Lam/Quan map/loot approval confirmed by user; no independent teammate sign-off claimed. No Duy enemy-AI/boss scripts will be changed: boss introductions use Castle-local proximity triggers and existing defeated signals. First visit to Garden plays Foxy's reaction, then focuses/zooms on the runtime SeedMerchant and restores the Player camera. First interaction with the Garden Castle door plays its one-time line before travel. First Castle arrival plays its one-time description. First proximity to each Castle boss plays the supplied exchange once and pauses that boss during dialogue. On defeating either boss, show that boss's own persistent floor-clear reward chest. Interacting with F2's unfinished destination door opens a dismissible Coming Soon overlay without changing stage. Replace Garden's placeholder with: `Có ai đang chăm sóc khu vườn này sao?`
Scope: new Garden/Castle story controllers and Dialogic timelines/character resources; `project.godot` Dialogic registration; `garden.tscn` and `castle.tscn` hooks/reward markers; `levels/objects/door/door.gd` optional pre-travel timeline and Coming Soon routing; a small new overlay script; feature/validation/changelog records. Preserve all provided dialogue verbatim otherwise, existing Garden merchant/farm data, Castle boss AI, separate boss deaths, reward roll/drop behavior, chest IDs/save persistence, door collision/geometry and scene transitions. Acceptance: one-time scenes persist their seen flags; the Garden shot returns camera target/FOV; each intro runs once and does not allow an active boss to attack through it; each boss spawns only its own chest once after its defeat and rewards remain saved/claimable; F2 door shows a centered Coming Soon screen and can close without leaving Castle. Static source and diff review. Required Garden camera and boss/door gameplay playthrough remains pending until recorded.

### N61 — Implementation status (source complete; runtime pending)
Implemented one-time Garden/Castle arrival and door-dialogue hooks with saved flags, the first-arrival camera focus/zoom on the existing `Farm/SeedMerchant`, first-approach boss-dialogue triggers, per-boss persistent reward chests through the existing `clear_portal.gd`, and an F2 Coming Soon modal. The boss controllers use existing `defeated` signals; no enemy-AI file changed. User-confirmed Lam/Quan approval applies to map/loot scope. No Godot runtime test/playthrough was run; camera framing, dialogue rendering/timing, boss pause/resume, chest behavior and modal close are unverified. DCH resources use names/colors without new portrait art. No commit/push.

## N62 — Make the active-skill HUD border a brief highlight (2026-11-28)
Owner: Bao (Player HUD/input presentation). User requests the skill-slot colored border to flash when pressed, then turn off instead of remaining on until another slot is selected. Preserve `selected_active_slot` for gameplay and generic-skill behavior; change only HUD feedback. Scope `ui/player_hud.gd`, task/validation/cumulative records. Acceptance: slot 1–4 flashes green briefly on slot-change input then returns to neutral gray even though that slot remains selected; repeated presses restart the flash; ultimate readiness border, cooldown overlays, icons/tooltips and skill cast/selection behavior are unchanged. Static diff check; runtime visual timing remains pending unless observed.

### N62 — Implementation status (source complete; runtime pending)
The HUD now starts a 0.45-second highlight on the existing slot-change signal, holds the green border briefly, then fades it to neutral gray. The initial HUD sync does not flash. Player `selected_active_slot` and all cast logic remain unchanged. No Godot visual run was performed; timing/color appearance remain unverified.

## N63 — Castle boss introduction and reward reference runtime errors (2026-11-28)
User reported a physics callback warning when the Castle intro disables a boss and a clear-portal error indicating the Necromancer reward has no encounter container. Fix only the Castle integration: defer boss `process_mode` changes made from the trigger callback; serialize the typed `encounters` and `clear_reward` Node references on each boss reward node using `node_paths`, matching the existing Basement clear-portal scene format. Acceptance: no immediate process-mode change in the physics callback; both Castle reward nodes resolve their encounter container and reward marker at scene load. Static scene/script inspection plus `git diff --check`; Godot runtime reproduction remains necessary to verify the reported errors and chest behavior. Preserve boss AI, chest rules and all unrelated workspace changes.

### N63 — Implementation status (source fixed; runtime pending)
Applied deferred process-mode changes for the boss intro and added the missing `node_paths=PackedStringArray("encounters", "clear_reward")` serialization to both Castle reward nodes. The source-level cause is addressed; no Godot run was performed, so runtime error disappearance and reward spawning remain unverified.

## N64 — Keep lateral walls opaque during lower-screen fade (2026-11-28)
User reports walls at the left/right still fade and reiterates that only walls behind Foxy on the lower screen should fade. Refine the existing N44 camera-wall scope: remove the extra camera-right/left sprite-edge sightline anchors so side walls crossed only by those lateral rays stay opaque. Keep the lower-screen ground-projection gate, centerline rays, wall restoration, floors/ceilings and collision unchanged. Acceptance: a lower-screen wall intersecting Foxy's centerline can fade; a lateral wall that only intersects an edge ray remains opaque. Static source inspection and `git diff --check`; no Godot visual run is claimed, so actual placements remain runtime-unverified.

## N65 — Clarify and improve Skill Tree folio (2026-11-28)
Owner: Bao (Player skills / Skill Tree); this user supplied the review findings. Preserve current purchase rules, skill IDs, progression, book art, pause/input lifecycle and existing worktree changes. Scope: `ui/skill_tree_layout.gd`, `ui/skill_tree_graph.gd`, `ui/skill_tree_node.gd`, this task/validation record and the cumulative change record. Keep the existing detail/confirmation/hover features and make their idle/selected states clear; make locked, available, purchased and focused nodes distinct, with visible dependency links; replace character-stat abbreviations with recognizable pixel-style pictograms; improve label contrast, size and spacing; standardize Vietnamese tab/chapter terminology, clarify SP-per-level wording, show the selected weapon form and state page numbering; move the drag hint away from the page border; normalize zoom controls; separate free reset from close and require reset confirmation. Acceptance: no instruction refers to a missing control; idle confirmation is visible but disabled, selection updates details/cost/requirements and enables only valid actions; nodes with unmet gates/prerequisites show a lock, while reachable nodes that only lack current SP remain unlocked but non-purchasable; open dependencies are brighter/thicker than closed ones; all stat nodes show full Vietnamese names and non-abbreviated icons; headings/tab names agree; no reset can occur from a single footer misclick. Static source review and `git diff --check`; no runtime test or screenshot is requested/performed in this task. Mobile pinch and gamepad navigation remain a separate follow-up because they need a distinct input/layout acceptance pass.

### N65 — Implementation status (source complete; runtime pending)
Updated `ui/skill_tree_layout.gd`, `ui/skill_tree_graph.gd`, and `ui/skill_tree_node.gd` within the planned Player/Skill Tree UI scope. The review's main missing panel already existed in source; the idle action is now visible and disabled, node selection/hover fills the detail panel, and only valid actions enable confirmation. Added explicit lock badges for unmet gates/prerequisites, clearer status coloring and directional branch arrows; added code-drawn pixel icons for character stats; enlarged/darkened node and help labels; centered the two-node mobility branch; unified Vietnamese labels; clarified the 3-SP level reward and active Dao Găm/element; labeled folio pages 2 and 4 as sections I and II; moved the drag hint; resized zoom controls; and added a reset confirmation dialog separated from close. Purchase costs, IDs, gates and progression behavior were not changed.

Static review and `git diff --check` passed for the three UI scripts. No tests, Godot run or screenshot were performed. Visual fit, font rendering, lock/arrow legibility, dialog placement and input behavior remain runtime-unverified. Mobile pinch and gamepad focus navigation are deferred. No independent teammate agreement or acceptance is claimed.

### N65 parser follow-up (2026-11-28)
Godot reported `Could not resolve class res://ui/skill_tree_layout.gd` because `ui/skill_tree_node.gd:131` had an extra indentation level before a top-level `draw_string`, causing the node script parse to fail. Removed the extra tab. The earlier layout/derived-class resolution messages were cascading errors; no class path or preload change was needed. Godot editor reloaded `skill_tree_node.gd`, `skill_tree_layout.gd`, and `skill_tree.gd` without script errors. `git diff --check` passed. The layout script editor still shows 11 warnings, which were not individually reviewed. No scene/gameplay run or test was performed.

## N66 — Redesign the inventory as a shared three-column menu (2026-11-28)
User requests one fixed three-column inventory frame across Equipment, Consumables, and Farm tabs. Acceptance: the left column always shows the four named equipment slots with a separate Q chip, type-matched muted empty art, and current character stats; the middle column keeps all three counted tabs visible, shows a minimum 20 empty-or-filled inventory cells, and combines seeds/produce with zero quantities dimmed; the right column always provides selected-item name/type/real catalog stats/description and context action, defaulting to the first available item or a clear empty-state message. Keep B/Q/Esc on one footer line. Retain existing item/action/save/farm APIs; do not add capacity, combat stats, seed rules or menu gameplay. Correct the starter name to “Kiếm cũ”. Scope: `ui/inventory_menu.gd`, localized starter/slot labels in `scripts/item_catalog.gd`, this task/validation record and cumulative project-changes record. Owner Bao inventory UI/catalog text. No teammate review claimed. Static source and diff review; rendered layout, compact viewport, focus/navigation and actions require Godot runtime review and remain pending unless observed.

### N66 implementation status (source updated; runtime review pending)
- [x] Shared frame now has fixed loadout, central categorized grid/tabs, and parchment details columns; header/footer retain close/SP and B/Q/Esc controls.
- [x] Equipment, consumable and combined farm tabs show counts; inventory grid always has at least 20 cells; farm quantities of zero are dimmed.
- [x] Initial category selection defaults to the first item; details include type, available catalog bonuses/count, description and existing equip/unequip/use actions. Farm details describe the existing F interaction.
- [x] Corrected starter label and removed Q from the reusable consumable slot name.
- [ ] Godot rendered review and compact viewport inspection not run. Source behavior, GDScript parsing, item-action navigation, text fit and visual styling are not runtime-verified.

N66 parser correction (2026-11-28): Godot reported that the empty-slot `definition` local at `ui/inventory_menu.gd` was inferred from `Dictionary.get()` as Variant, with warnings treated as errors. The local now has an explicit `String` type and string conversion. This resolves the reported static typing issue by inspection; no Godot rerun was performed, so any later parser/runtime diagnostics remain unverified.

## N67 — Unify empty inventory slots in grayscale (2026-11-28)
User says empty cells look owned because they retain the colored slot skin and differ in appearance. Acceptance: empty bag cells and unequipped loadout cells use the same muted charcoal fill, neutral gray border and consistent square dimensions; empty loadout cells use monochrome weapon/shield/potion/charm line icons. Zero-count farm cells use the same neutral empty-cell skin and grayscale, dimmed crop art. Owned item tiles retain their existing colored presentation. Scope: `ui/inventory_menu.gd` plus this task/validation/cumulative record. No item/gameplay/save behavior changes. Static diff review; rendered comparison against the supplied reference remains pending unless observed.

### N67 implementation status (source updated; rendered review pending)
- [x] Empty bag/loadout/farm cells share a flat grayscale style and 72×72 cell dimensions; filled inventory and farm cells use the same square dimensions.
- [x] Empty equipment placeholders use code-drawn monochrome weapon, shield, potion and charm glyphs; zero-count farm icons are desaturated and dimmed.
- [x] Owned items retain the existing colored item art and selected/equipped highlighting.
- [ ] No Godot render or screenshot comparison was performed; contrast, pixel scaling and visual fidelity to the supplied image remain unverified.

## N68 — Enlarge loadout equipment tiles and item art (2026-11-28)
User says the equipment display should be the largest and clearest part of each slot, not tiny. Acceptance: the four left loadout tiles use a larger 100×100 presentation; item art scales up substantially while keeping the separate “ĐANG DÙNG” badge legible; empty-slot glyphs scale with the larger tile. The center bag grid and its 72×72 cells remain unchanged. Preserve three-column layout, item selection/actions and grayscale empty styling. Scope: `ui/inventory_menu.gd`, this task/validation and cumulative project-changes record. No item/gameplay/save changes. Static diff review; confirm fit and visual hierarchy in Godot is pending.

### N68 implementation status (source updated; runtime review pending)
- [x] Equipped and empty loadout tiles enlarged to 100×100; equipped art expands from48×30 to80×76 and the status badge gets more room.
- [x] Empty line icons scale with their loadout tile; central inventory and farm cells stay72×72.
- [ ] No Godot render or screenshot review; left-column fit, actual texture visibility and resemblance to the user's reference remain unverified.

## N69 — Rework title menu and new-game confirmation (2026-11-28)
User requests a title-menu composition matching the supplied reference: logo at left, animated Foxy with four floating elemental orbs, compact vertically centered menu, highlighted Continue, separated red-brown Quit, language control, version and status beneath the panel. The new-game dialog must dim the background, use the menu frame, describe permanent save deletion and the current checkpoint, focus Back by default, style New Game red-brown and omit a close X. Scope is `ui/main_menu.gd` and this feature's task/validation plus cumulative change record. Menu presentation only; retain existing Continue/New Game/settings/quit actions and existing save/checkpoint APIs. Current four assets represent Fire, Earth, Water (ice orb artwork), and Wind. Checkpoint detail reads GameManager's already-loaded checkpoint ID. No gameplay/system/owner boundary changes or separate teammate approval claimed. No new test requested; static source review and diff formatting check only; Godot runtime/render check remains pending.

### N69 implementation status (source updated; runtime review pending)
- [x] Logo is in the left column; Foxy sits below it with four individually phase-offset floating elemental orbs.
- [x] Compact menu panel is vertically centered; Continue uses a warm selected fill, light border/glow and `▶`; Quit has a dashed divider and red-brown styling.
- [x] Language control and version label are placed at top-left and bottom-left; current continue/checkpoint status is below the menu.
- [x] New Game confirmation uses a dark overlay and matching stone panel, explicit permanent deletion text, dynamic checkpoint ID, Back focus and red-brown New Game button; no window X.
- [ ] No Godot parse, interaction or screenshot review was performed. Scaling, focus navigation, dialog text fit and actual visual resemblance remain unverified.

## N70 — Compact Skill Tree reset confirmation (2026-11-29)
User supplied a screenshot showing the Skill Tree's reset prompt stretched across almost the entire viewport with oversized one-line text and focus on the destructive action. Acceptance: replace that system-sized window with a compact centered in-scene modal; wrap its message; dim and block the background; focus “Quay lại” by default; style “Hoàn điểm” as a secondary red-brown action; keep Esc as cancel; preserve the exact existing refund/reset operation. Scope: `ui/skill_tree_layout.gd`, this task/validation and cumulative record. No GameManager or progression changes. Static source and diff review; no Godot run or screenshot verification requested/performed.

## N71 — Polish the title menu and add its animated scene (2026-11-29)
User requests a more intentional title-screen composition, animated Foxy/orbs and tower parallax, day/night lighting, logo/panel polish, accessible menu feedback, confirmation dialogs, save metadata, and entry points for Settings, Achievements and Credits. Acceptance: place the checkpoint note with clear separation from the panel; show distinct VI/EN choices; animate Foxy and four orbiting gems over layered parallax towers with dust/mist and local-time day/night tint; add a warm logo accent and focus/hover/click feedback; support keyboard/gamepad focus and a visible key hint; fade Continue/New Game and confirm Quit/overwrite; disable Continue without a usable save and show checkpoint/floor plus last-modified date when available; expose Settings, Achievements and Credits; divide settings into Controls, Audio, Graphics and Language tabs. Preserve existing stage-change/save/checkpoint APIs and existing game settings behavior. Scope: `ui/main_menu.gd`, `ui/pause_menu.gd` (shared settings tabs), N71 task/validation record and cumulative project-change record. No gameplay/ownership-system, save-schema, map, or combat changes. Static source/diff review; no tests requested. Godot runtime/render review should check responsive layout, navigation/focus, modal flow, time-of-day presentation and shader rendering.

### N71 — Implementation status (source updated; runtime pending)
Implemented the title-menu scene, navigation feedback, modal entries and settings-tab labels as recorded in N71 validation. Static source review and `git diff --check` passed; no runtime verification or reviewer sign-off claimed. Time played/screenshot metadata and achievement backend are not available; English translation and menu music/ambient remain unfinished.

## N72 — Match Settings to the title-menu pixel style (2026-11-29)
User requests visual consistency and clearer, safer settings interactions. Acceptance: use the shared Hearthmark pixel panel/button/tab/scroll skins and pixel title font; use an opaque dark backdrop so the title menu cannot show through; make the guidance line describe the active tab; keep keyboard rows visually grouped and show Primary/Secondary headers; provide category headings, more legible key names, a clear unassigned label and an orange animated binding state while capturing; retain and clearly surface duplicate-binding errors; style row hover/focus; keep scroll controls inset and fade the viewport edge; disable Apply unless values/bindings differ from baseline; ask before discarding dirty changes; keep reset confirmation explicit about resetting all settings; preserve existing save/apply/display confirmation behavior; add mute toggles only for the existing Music/SFX/UI buses. Do not invent voice/ambient bus, screen-shake, brightness, pixel scaling, accessibility, locale or controller remapping APIs where the project has no implementation. Scope: `ui/pause_menu.gd`, existing-bus mute defaults/application in `scripts/autoload/game_settings.gd`, N72 task/validation and cumulative project-change record. No combat/gameplay/map/save-progress changes. Static source review and `git diff --check`; no tests requested. Godot visual/input review should cover tab focus, scrollbar, dirty prompts, remapping and mute behavior.

### N72 — Implementation status (source updated; runtime pending)
Implemented the shared pixel skin, settings layout and dirty-state feedback in scope. The user's parser report for `ui/main_menu.gd` was traced to missing closing parentheses on the mouse-enter/exit signal connections and corrected. Static review/diff check and remaining limits are recorded in validation. No reviewer sign-off claimed.

## N73 — Type the scene-loading menu pause ownership flag (2026-11-29)
User reports Godot cannot infer `menu_owns_pause` in `ui/scene_loading.gd:165`. Acceptance: give the expression an explicit `bool` type and explicit conversions for dynamic autoload properties if needed; clear the parser diagnostic while preserving the existing pause-ownership result and handoff. Scope: that expression in `ui/scene_loading.gd`, this task/validation, and the cumulative project-change record. No transition, pause, or menu behavior change. Static source review and `git diff --check`; no tests requested. Godot parser/runtime check remains pending if the executable is unavailable.

### N73 — Implementation status (source updated; parser verification pending)
`ui/scene_loading.gd` now explicitly types `menu_owns_pause` as `bool` and converts each dynamically sourced ownership flag to bool. This preserves the existing OR semantics. Static review and `git diff --check` passed; Godot parsing/runtime was unavailable, so compiler acceptance remains unverified. No reviewer sign-off claimed.

## N74 — Correct Settings tab match indentation (2026-11-29)
User reports a GDScript `match` parse error at `ui/pause_menu.gd:400`. Acceptance: move the shared `_set_tab_hint(index)` call outside the tab `match` arms, preserve all four tab contents and their hint update, and clear the reported parser syntax issue. Scope: that indentation in `ui/pause_menu.gd`, task/validation, and cumulative change record. No settings behavior changes. Static source review and `git diff --check`; no tests requested.

### N74 — Implementation status (source indentation corrected; parser verification pending)
Moved `_set_tab_hint(index)` out of the `match` arms so all four tab patterns are complete. Static review and `git diff --check` passed; no Godot parser/runtime check was run. No reviewer sign-off claimed.

## N75 — Fix title-menu StyleBox type mismatch (2026-11-29)
User reports Godot rejects checking the `StyleBoxTexture` returned by `InventoryMenu._skin()` as `StyleBoxFlat` at `ui/main_menu.gd:117`. Acceptance: preserve the pixel-texture panel skin, remove the incompatible type test, and retain a separate drop shadow without changing panel geometry or behavior. Scope: title-menu panel creation in `ui/main_menu.gd`, task/validation and cumulative change record. Static source review and `git diff --check`; no tests requested.

### N75 — Implementation status (source updated; parser verification pending)
The `StyleBoxFlat` test on `InventoryMenu._skin()`'s `StyleBoxTexture` result was removed. The textured pixel frame remains, with a transparent flat Panel sibling supplying its shadow. Static review and `git diff --check` passed; no Godot parser/runtime check was available. No reviewer sign-off claimed.

## N76 — Defer Settings shell until shared pixel skins are ready (2026-11-29)
User reports `InventoryMenu._skin()` cannot find `panel_stone` when called from `PauseMenu._build_shell()`. Static startup-order review shows `PauseMenu` precedes `InventoryMenu` in the autoload list; InventoryMenu loads `slices.json` and creates its shared Theme only inside `_ready()`. Acceptance: defer Settings shell construction until that autoload initialization has completed; preserve the pixel theme, viewport/scene signal setup, default hidden state and menu behavior. Scope: `ui/pause_menu.gd`, N76 task/validation and cumulative change record. No global autoload reorder or settings/gameplay logic change. Static source review and `git diff --check`; no tests requested.

### N76 — Implementation status (source updated; runtime verification pending)
`PauseMenu._ready()` now sets its process mode/layer immediately and defers shell/theme construction, signal wiring, layout and initial hide to `_finish_ready()`. This lets the later `InventoryMenu` autoload finish loading the skin dictionary and shared Theme before `_build_shell()` calls `_skin()`. Static startup-order/source review and `git diff --check` are recorded; no Godot runtime check was available. No reviewer sign-off claimed.

## N77 — Fix menu modal null Label and add progress-based achievements (2026-11-29)
Owner: title-menu UI scope; no GameManager/SaveSystem changes. Acceptance: remove fragile dynamic path Label writes in the title-menu confirmation; fail safely with an explicit diagnostic if required controls are missing; replace the placeholder achievement message with a readable list showing unlock state/progress for milestones derived only from existing saved GameManager fields (basement checkpoints/B2 clear flag, player level, unlocked skills, collected EXP sources); keep achievements read-only and add no save keys; size the shared pixel modal to fit the list while remaining bounded by viewport. Preserve New Game, Quit and Credits modal behavior. Scope: `ui/main_menu.gd`, N77 task/validation and cumulative change log. Static source review and `git diff --check`; no tests requested. Runtime check remains unperformed: opening achievements with/without save, text fit, other dialogs and keyboard close are pending. No ownership boundary crossed; no reviewer sign-off claimed.

### N77 — Implementation status (source updated; runtime verification pending)
`ui/main_menu.gd` now retains typed references for confirmation labels, checks those controls before assignments, computes seven read-only milestone rows from existing saved checkpoint/B2 clear/player level/skills/EXP-source data, and expands the modal to a viewport-clamped height for the list. No new save fields or progression mutations were added. Static inspection and `git diff --check` passed; runtime parsing, interaction and visual fit remain unverified. No reviewer sign-off claimed.

## N78 — Remove Credits and make achievements scrollable (2026-11-29)
Owner: title-menu UI scope. Acceptance: remove Credits from the main menu and remove its unused handler; place achievement content in a real vertical ScrollContainer with mouse-wheel/scrollbar behavior and keyboard/controller `ui_up`/`ui_down` steps while the list is open; keep the close action reachable; ensure the dim shade and menu root resize to the full viewport on layout updates; preserve the N77 data-derived achievements and existing confirmation behavior. Scope: `ui/main_menu.gd`, N78 task/validation and cumulative change log. Static source review and `git diff --check`; no tests requested. Runtime review for wheel, keys/controller, viewport coverage and dialog fit remains pending. No shared progression/save change and no reviewer sign-off claimed.

### N78 — Implementation status (source updated; visual/input verification pending)
Removed the title-menu Credits button and handler. Achievement text now lives in a vertical ScrollContainer; wheel/scrollbar interaction is native, and `ui_up`/`ui_down` steps scroll while the achievement dialog overflows. The root Control and dark shade are reset to full-viewport anchors/size on layout updates. Static source review and `git diff --check` passed; Godot parsing, wheel/controller input, viewport coverage and modal fit remain unverified. No reviewer sign-off claimed.

## N79 — Redesign achievement cards, progress and locked hints (2026-11-29)
Owner: title-menu UI scope; no shared progression/save changes. Acceptance: use a left-aligned two-line card per achievement with a separate icon and compact status badge; visually darken locked cards and use a distinct warm/gold mark for unlocked cards; show clear locked-condition hints and consistent floor names; include an unlocked/12 overview and progress bar; increase the modal scroll area, remove excess top spacing, make the scrollbar thumb wider/inset, and fade the bottom edge only when more content remains. Keep mouse-wheel, keyboard/controller up/down scrolling and close action; retain full-viewport shade and N78 Credits removal. Scope: `ui/main_menu.gd`, N79 task/validation and cumulative change record. Static source review and `git diff --check`; no tests requested. Godot visual/input verification is pending. Achievements remain derived from existing GameManager state; no new save fields or gameplay rewards. No reviewer agreement claimed.

### N79 — Implementation status (source updated; visual/input verification pending)
The modal now builds 12 left-aligned cards with separate icons, bold RichText titles, condition/completion lines, dim locked styling and warm unlocked badges. It includes the opened/12 label and bar, a taller/tighter scroll area, inset 20-pixel scrollbar and a bottom fade that is shown only when more entries remain. Static review and `git diff --check` passed. Godot parsing, row fit, contrast, progress accuracy and scroll/fade behavior remain unverified; no reviewer sign-off claimed.

## N80 — Fix achievement modal density and scrollbar gutter (2026-11-29)
Owner: title-menu UI scope; no progression/save changes. Acceptance: place opened-count, progress bar and percentage on one compact aligned row; increase the viewport-clamped modal/list height and retain 8–12px breathing room before Close; align progress and card edges; reserve an explicit scrollbar gutter and remove the dark track column while keeping a visible wider thumb; display locked hints with readable muted contrast and omit the locked badge while preserving the lock glyph; keep the bottom fade and all 12 achievements. Scope: `ui/main_menu.gd`, N80 task/validation and cumulative change log. Static source review and `git diff --check`; no tests requested. Godot visual/input validation remains pending. No shared data/owner boundary change; no reviewer agreement claimed.

### N80 — Implementation status (source updated; runtime appearance pending)
The achievement count, meter and explicit percent now share one row. The dialog grows to the viewport clamp; progress and cards use matching left/right insets accounting for the reserved scrollbar width. The scrollbar track is transparent with a clear gold thumb; the scroll content has 10px bottom padding. Locked hints are brighter and only unlocked achievements show a badge. `git diff --check` passed. Godot visual/input behavior remains unverified; no reviewer agreement claimed.

## N81 — Compact achievement cards and unique icons (2026-11-29)
Owner: title-menu UI scope. Acceptance: reduce card height, inner padding, icon and body text enough to show at least about three cards in the achievement viewport at the normal game resolution; add a distinct decorative symbol for each of the 12 existing milestones; preserve two-line title/condition hierarchy, unlocked/locked contrast, progress/header row, scrollbar gutter, fade, keyboard/controller/wheel scrolling and all unlock criteria. No data/save/gameplay changes. Scope: `ui/main_menu.gd`, N81 task/validation and cumulative change log. Static source review and `git diff --check`; no tests requested. Godot visual verification remains pending. No reviewer agreement claimed.

### N81 — Implementation status (source updated; visual verification pending)
Achievement cards are 60px high with tighter inner padding and gaps, smaller icon/body text, and a distinct decorative symbol on each of the 12 entries. The two-line title/condition hierarchy, lock styling, progress header, scroll behavior and unlock criteria are preserved. Static source review and `git diff --check` passed. Actual visible card count, glyph fallback and text fit remain unverified in Godot; no reviewer sign-off claimed.

## N82 — Improve gameplay HUD readability (2026-11-29)
Owner: presentation-only gameplay HUD scope. User requests a HUD refresh guided by the supplied screenshot: clearer health/rage/experience bars; consistent Vietnamese labels; consistent slot frames and readable key labels; intentional empty/ultimate icons; visible shortcut bindings; and cooldown/press feedback. Acceptance: health has an unsegmented red fill over a dark missing-health track plus a legible current/max readout; rage is a substantial, aligned bar with obvious purple/orange fill, in-bar Vietnamese label and current value/readiness; experience has a high-contrast visible fill with level/EXP labels grouped close to it and no English LV/EXP text; action/menu slots use a shared neutral frame with color only for active/ready highlights, empty/ultimate slots use subtle icons rather than dashes/plain key placeholders, key labels have a readable outlined style, every shortcut including dash and skill tree has its binding, cooldown overlays remain and held actions show a pressed state. Preserve action mappings, health/rage/experience calculations, progression, skill unlocks, cooldowns and menu behavior. Scope: `ui/player_hud.gd`, `ui/hud.tscn`, N82 task/validation and cumulative project-change record. No gameplay/save/shared-system changes. Static source review and `git diff --check`; no gameplay tests requested. Runtime sizing, legibility, cooldown/pressed rendering and resemblance to the supplied reference remain unverified absent a Godot render. No reviewer agreement claimed.

### N82 — Implementation status (source updated; runtime appearance pending)
- [x] Health uses an unsegmented texture progress bar, shows current/max HP with outlined text, and keeps the dark missing-health atlas visible.
- [x] Rage is aligned to the health width at 14px tall with a purple fill, gold ready state, in-bar label, and current/maximum value.
- [x] Experience uses a framed cyan bar centered below the skill row; Vietnamese level/experience labels sit directly above it.
- [x] Skill/menu slots share neutral frames; slot and key-label sizes increased; empty slots use subtle glyphs, the ultimate has a star silhouette, and inventory/quick item/dash/parry/skill-tree key hints remain visible.
- [x] Existing cooldown overlays now cover dash/parry as well as skills/ultimate; held actions receive a light border and brighter fill.
- [x] Godot 4.7.2 headless runtime parsed the HUD fixture and checked rage text/value updates plus HUD bounds at five viewports (see N83 validation).
- [ ] Pixel-level contrast/reference match and visible held-key/cooldown countdown behavior still need an interactive render review. The final HUD fixture exits 0 but reports one resource still in use at shutdown; no reviewer agreement claimed.

## N83 — Fix HUD value formatting and responsive screen fit (2026-11-29)
Owner: presentation-only HUD and title-menu layout. User reports a Godot formatting error when rage updates and says HUD slots and New Game controls no longer fit the display; asks to recheck all. Acceptance: remove unsupported rage-value format specifiers; fit every HUD skill/menu slot, health/rage/XP bar and label within the viewport at baseline 480×270, square, narrow portrait, and wide-short viewports; fit the main New Game button and New Game confirmation controls at the same resolutions; keep input actions, gameplay values and menu actions unchanged. Scope: `ui/player_hud.gd`, `ui/main_menu.gd`, existing HUD/title-menu check fixtures, N83 task/validation and cumulative project-change record. Add viewport-bound assertions and run Godot fixtures in isolated user-data directories. No save/gameplay changes. Record the actual engine result and any remaining limits; no reviewer agreement presumed.

### N83 — Implementation status (source updated; requested runtime checks pass)
- [x] Replace unsupported `%g` rage formatting with numeric string conversion; runtime fixture verifies `35.5 / 100` and the rage value.
- [x] Scale and center the complete bottom HUD group based on viewport width and keep XP bar/labels within the viewport.
- [x] Preserve full-rect anchors in title-menu resize handling, expose a shared size-based layout helper, and wrap the New Game confirmation title so the panel fits narrow portrait widths.
- [x] HUD fixture passed 129/129 checks; New Game layout fixture passed 26/26 bounds/open-confirmation checks at 480×270, 360×360, 360×270, 800×270 and 270×480.
- [ ] Interactive visual review of pixel contrast, cooldown countdown/held-key effects, and full gameplay scene handoff remains pending. The menu layout fixture intentionally ends after measuring the visible confirmation flow. No reviewer agreement claimed.

## N84 — Match reference HUD layout and keep overlays/notices visible (2026-11-29)
Owner: presentation and display layout only. User reports the menu backdrop/overlay does not fill the screen, New Game confirmation has no visible buttons, and level-up notices are covered by the HUD; asks to arrange HUD position and size like the supplied reference. Acceptance: scale the complete HUD in proportion to the 480×270 design viewport while keeping HP/rage top-left, item/skill shortcuts grouped above the lower edge, and a near-full-width EXP bar with level/EXP labels at its ends; keep level-up messages above the base HUD layer and clear of HP/rage bars; make the title/dialog shade cover the game viewport, show both confirmation actions within the dialog and keep them usable; use fullscreen as the default display mode while preserving the settings option to switch back to windowed modes. Scope: `ui/player_hud.gd`, `ui/main_menu.gd`, `scripts/autoload/game_settings.gd`, `project.godot`, HUD/menu regression fixtures, N84 task/validation and cumulative change record. No gameplay/progression, input mapping, save schema or teammate-owned system changes. Check geometry and visibility at 480×270, 360×360, 360×270, 800×270 and 270×480; inspect rendered confirmation/HUD when available. Preserve existing user settings and report if they override the new fullscreen default. No reviewer agreement presumed.

### N84 — Implementation status (source updated; targeted runtime checks pass)
- [x] Scale the gameplay HUD from the 480×270 design viewport; keep HP/rage at upper-left, center the lower item/skill cluster and extend the cyan experience bar to 32 logical pixels from each side, with Vietnamese level/experience labels above it.
- [x] Put level-up notices on their own CanvasLayer above the gameplay HUD; place them clear of the HP/rage bars and verify visible state, layer order and viewport fit.
- [x] Reapply full-rect menu/shade anchors; constrain the short confirmation message viewport so its Back and New Game buttons stay inside the dialog, while long achievement dialogs retain an expanding scroll region.
- [x] Set fullscreen as the first-run default in project and settings defaults; keep saved display settings and existing windowed/borderless choices intact.
- [x] Godot 4.7.2 headless HUD fixture passed 150/150 and menu layout fixture passed 42/42 at 480×270, 360×360, 360×270, 800×270 and 270×480. Non-headless fixture renders passed 151/151 and 42/42; inspected 480×270 renders show the HUD groups and XP placement matching the reference layout, and the modal frame/actions fully visible.
- [x] The project user settings file currently contains `window_mode=0`, so the existing user's windowed preference overrides the new fullscreen default as intended; it was left unchanged.
- [ ] Actual desktop fullscreen switching, cooldown countdown/pressed-state visual review and full new-game scene handoff remain unverified. Godot logs retain vendor invalid-UID fallbacks, `ui/cheat_menu.gd:115` opposite-anchor warning, and one resource-in-use shutdown error from the headless HUD fixture. No reviewer agreement claimed.

## N85 — Match player HUD scale to supplied reference (2026-11-29)
Owner: presentation-only player HUD. User asks to rebuild/scale the player HUD to match the newly attached reference exactly. Acceptance: use the screenshot's 2628×1480 aspect ratio against the 480×270 design viewport; position/size HP near (12,10) at about 116×11 logical px, Rage near (12,22) at about 116×8, maintain the bottom skill/item group at about half viewport width and close to the lower edge, and size the XP track to about 212×4 with an 8–9px bottom inset and compact end labels; preserve existing health/rage/XP values, action mappings, slot icons, cooldowns and responsive fitting. Scope: `ui/player_hud.gd`, `ui/hud.tscn`, `tests/quick_item_hud_check.gd`, N85 validation/task state and the cumulative project-change record. No gameplay, save, progression, menu or display-mode changes. Checks: compare a 480×270 render to the normalized reference; assert measured HP/Rage/XP geometry and all-control bounds at the five existing test viewports; run Godot headless and rendered fixture checks plus `git diff --check`. No unresolved design question or shared-owner boundary change; no reviewer agreement presumed.

### N85 — Implementation status (source updated; geometry checks and rendered comparison pass)
- [x] Set reference-scale HUD geometry: HP renders at about 116×11 logical px at (12,10), Rage at 116×8 at (12,22), and the bottom utility/skill cluster is 246px wide with a 17px bottom inset at the 480×270 design size.
- [x] Size the cyan EXP track to 212×4 at x≈121, centered near 47.3% viewport width, with a 9px bottom inset and Vietnamese labels close to either end.
- [x] Compensate bottom/right/center anchors for the smaller CanvasLayer transform so controls stay on their intended viewport edges. Health/rage/XP values, input actions, icons, cooldowns and gameplay state sources remain unchanged.
- [x] Update the HUD fixture to measure canvas-transformed geometry and bounds, including labels, all slots, utility controls and notices. Godot 4.7.2 passed 200/200 headless checks and 201/201 rendered checks across 480×270, 360×360, 360×270, 800×270 and 270×480.
- [x] Inspected the clean design-viewport HUD render in a 1280×720 fixture window against the supplied image; HP/rage insets and widths, lower group width and XP track scale align with the measured reference. No rage-formatting or GDScript parse error occurred in final runs.
- [ ] No automated pixel-difference comparison or full gameplay-scene capture was performed; the inspected image is from the isolated HUD fixture. Logs still include vendor invalid-UID fallbacks, the existing `ui/cheat_menu.gd:115` opposite-anchor warning, and fixture shutdown resource-leak messages. No reviewer agreement claimed.

## N86 — Level 1 waves, hidden room and skill practice (2026-11-29)
Owner boundary: user confirms all required approvals for this slice are in place. This records the user's authorization; it does not claim separate teammate sign-off. Scope: keep `B1/Room1` as the no-wave Spawn Room with its practice dummy; put first-combat waves in `B1/Room2` and boss waves in `B1/Room3`; integrate the existing secret room and exit; and grant fresh-run skill points. Preserve the B1-to-B2 route, chest/save keys and unrelated working-tree changes.

Acceptance: `B1/Room1` has no wave and contains a practice dummy whose HurtArea uses the player-hit collision layer. Live hit reception remains to be checked. `B1/Room2` and `B1/Room3` use editable `RoomWaveConfig` resources with three waves; each activation closes its configured gates and plays the room cue; enemies spawn at room markers at least 5m from the player after a short effect; current-wave completion uses enemy signals and tree-exit fallback, including falls and boss summons; wave labels display/fade; Room3 clear gates the existing exit. The hidden chamber starts invisible, reveals on the existing secret-wall break with a fade, retains the one-time chest and has a discovery clue. Fresh New Game starts at level 1 with 3 unspent skill points.

Planned checks: static review of resource/node paths, signal lifecycle and save behavior; `git diff --check`; then Godot parsing and a manual room/skills/exit playtest when authorized. Do not treat source inspection as runtime proof. No tests were requested or run for this slice.

### N86 — Implementation status (source updated; runtime verification pending)
- [x] Added `WaveEnemyEntry`, `WaveData`, `RoomWaveConfig`, and per-room `.tres` resources: the first combat room (`B1/Room2`) has 3 / 4 / 6 regular enemies; the later boss room (`B1/Room3`) has 4 / 6 / 1 enemies, with an executioner boss in its final wave.
- [x] Added `RoomWaveSpawner` with the existing `health_changed` signal, `tree_exited` fallback, fall watcher, spawned summon tracking, player-distance filtering, disabled enemy collision/processing during the 0.65s reveal, gate sounds, and a centered wave label. `BasementRoom` delegates only when an optional spawner is assigned. `B1/Room1` remains the no-wave Spawn Room.
- [x] Added five `SpawnPoints` to each combat room (`B1/Room2` and `B1/Room3`); neither the Spawn Room trigger nor its exit gate is part of the wave lock flow.
- [x] Hidden `B1_5` until `HiddenGate_B1_5` reports its existing persistent break; its existing one-time chest stays intact. The wall now gives a small warm light clue and emits a local reveal signal.
- [x] The exit checks `bsm1_room3` and fades before calling the existing `GameManager.change_stage`. The Inspector default is `res://levels/level_2.tscn`, but this repository has no such scene, so the existing scene override to `res://levels/level_1/basement_2.tscn` is preserved.
- [x] Fresh `GameManager.new_game()` grants and saves three level-1 skill points and updates the checkpoint baseline; loaded existing saves are not rewritten by this change. Added a stationary 1000-HP barrel-art training dummy in the Spawn Room, with a layer-16 `HurtArea3D` compatible with the player's existing hit mask; it does not attack or drop EXP. Actual hit reception remains runtime-unverified.
- [x] Correction after the user's room-layout clarification: `B1/Room1` is only the Spawn Room and has no waves; wave resource 1 is assigned to first combat room `B1/Room2`, wave resource 2 (including the final boss) to `B1/Room3`.
- [x] Updated exported Node reference serialization for both `WaveSpawner` nodes by declaring `spawn_points` and `enemies_container` in their scene node-path lists; the scene already contained the target nodes and relative paths. The reported runtime error still needs a Godot recheck.
- [x] Applied the user's enemy-theme preference to both Level 1 wave resources: regular melee entries use Skeleton Warrior, ranged entries use Skeleton Mage, and the final Room3 entry remains the Undead Executioner boss, matching the B1 roster in `basement_full.tscn`.
- [ ] Godot parse/load, combat/door interaction, spawn distance, boss-summon cleanup, hidden-room reveal, New Game/save behavior, and exit transition have not been run. Implementation is not runtime-verified; no reviewer sign-off is claimed.

## N87 — Boss spawn reliability and B2/B3 waves (2026-11-30)
User requests fixing the missing mini boss, extending waves to B2, and boss-only B3. Prior user-reported owner authorization carries forward; no independent review claimed. Scope: shared RoomWaveSpawner lifecycle, B1 boss resource, B2/B3 scene wiring and dedicated wave Resources, focused regression fixture and records. AC: B1 final wave actually instantiates one Executioner; B2 has themed finite waves and locks/unlocks each room; B3 has one Dark Fairy encounter without regular-enemy waves; exits require their floor's final encounter. Preserve existing clear/chest/checkpoint IDs and unrelated edits. Checks: isolated Godot fixture using actual scenes/resources, wave progression and boss visibility/HP, clear gating, restored-clear state, and git diff --check. Collision/traversal and cinematic playtests remain separately required.

### N87 — Implemented and isolated runtime checks
- [x] B2 Room1/Room2 use three Skeleton Warrior/Mage waves (3/4/6); Room3 uses 4/6 regular enemies followed by one Executioner. B3 uses a single one-Dark-Fairy wave; no ordinary-enemy entries. Existing boss skills, including their effects/summons, are retained.
- [x] Shared spawner sets marker position before add_child/_ready, serializes wave advances with one pending transition, and defers tree-exit fallback so live reparenting is preserved while actual removals count. Boss entry count is explicitly 1. Existing B1 wave mapping stays in place.
- [x] B2 and B3 exits now require bsm2_room3 and bsm3_boss. Original gate, clear/chest/checkpoint keys and stage targets are retained.
- [x] Isolated Godot 4.7.2 headless scene fixture: 191 PASS / 0 FAIL, engine exit 0; all six encounters complete, both Executioners and the Dark Fairy reveal with positive HP, spacing/gate state/restored-clear/fallback checks pass.
- [ ] The reported missing B1 mini boss did not reproduce in the clean-progress baseline: it already revealed one Executioner. These changes harden shared lifecycle and verify current spawn behavior; they do not establish the original user's root cause. Manual traversal/combat/cinematic playtests and the T022-T024 handshake remain pending. No reviewer sign-off/commit/push.

## N88 — Main Menu to split basements, story pacing and room chests (2026-11-30)
User requests connecting the existing story to Basement1/2/3 and Main Menu to Basement1, with a chest after every combat room. Scope: new-game entry in GameManager, scene-local story adapter/timelines, departure dialogue coordination, boss completion signal and room reward wiring; existing user-reported ownership approval carries forward. AC: actual New Game enters basement_1 with3 skill points; old integrated checkpoint references remain compatible; possession/practice -> B1 clear -> B2 arrival/clear -> B3 arrival/DarkFairy intro/defeat play once, restoring input/camera and completing before departure; each of6 combat rooms yields one persistent chest, Spawn Room none. Checks: isolated Godot menu/story/room fixture, dialogue interruption/seen flags, chest uniqueness/restoration, wave regression, diff check. No independent reviewer acceptance presumed.

### N88 — Implementation and verification
- [x] New Game and no-checkpoint fallback enter basement_1 via NEW_GAME_STAGE; legacy FIRST_STAGE/checkpoint mapping remains for old integrated saves. Menu checkpoint/achievement labels and loading destination names recognize f1/f2/f3.
- [x] Added five split-route timelines: basement_practice, basement_1_clear, basement_2_arrival, basement_2_clear, basement_3_arrival. Existing possession and Dark Fairy intro/defeat remain in use; only completed dialogue records its seen flag. Exits wait for outstanding route dialogue before fading.
- [x] Six combat rooms have reward markers/unique chest IDs. Spawn Room has no reward; existing final-room chest IDs retained. Bosses with defeated signals now hold room completion/reward until their defeat sequence finishes.
- [x] Rendered Godot route fixture passes13/13: real menu New Game, opening/practice, B1-B2-B3-Garden exits, interrupted arrival, checkpoint/Continue without repeated dialogue, zero-HP boss waiting for defeated and one boss chest. Rendered wave fixture passes224/224, including one chest per room, no duplicate on repeated clear and one restored unopened chest. Both engine exits0.
- [ ] Manual dialogue pacing/shot composition, natural player combat/cinematic playback and opened-loot persistence were not newly playtested; controlled fixture drives Dialogic and room/boss completion. No full campaign/reviewer acceptance.

## N89 — Wave callbacks after Stage removal (2026-11-30)
User reports no spawn/cannot clear B1 Room2 and supplies get_tree/create_timer null stack. Scope: common spawner cancellation and focused wave fixture, under existing authorization. AC: deferred enemy-removal callbacks do not advance waves, create timers or persist clear after Stage teardown; both B1 combat rooms activate from physical Player/Area overlap and spawn all configured waves. Guard _exit_tree/_check_enemy_removed/_mark_enemy_removed/_advance_wave against detached/deleting nodes. Reproduced exact stack in isolated pre-guard variant:223 PASS/1 FAIL, null-tree/create_timer errors. Current headless and rendered fixtures224/224 PASS, no script/runtime error, engine exit0. Ordinary no-spawn symptom not reproduced with current scene/resources; current real save read-only inspection had first-combat bsm1_room2 already cleared/chest claimed. Real save was not modified. Manual user-session reproduction remains distinct from controlled physics-trigger checks; no acceptance/commit/push claimed.

## N90 — Resolve wave only after all planned spawns (2026-11-30)
User clarified first combat room B1 is stuck at wave2/3 after all visible enemies were cleared, and explicitly requests evaluating clear only after every configured actor is spawned. Scope: RoomWaveSpawner pending-spawn accounting and reveal ordering, targeted regression using early enemy removal. Prior reported ownership authorization persists. AC: deaths during spawning are recorded but cannot advance the wave; all planned spawn slots resolve before checking remaining enemies; removed reveal actors cannot abort later spawns; final clear opens gates/drops exactly one chest. Check before/after adversarial wave fixture and existing physical wave/route checks as appropriate. Existing dirty files/caches preserved; no save reset/reviewer agreement.

### N90 — Implemented; before/after race verified
- [x] Count pending spawn slots and completed instantiations explicitly. Enemy death/removal can reduce the live set during spawn, but _try_finish_wave/_advance_wave require all planned slots resolved and spawning finished before advancing/clearing.
- [x] Play the warning effect before instantiating/adding an enemy. Hidden actors can no longer enter target groups and be removed during that await, which previously returned false and silently aborted the rest of the wave.
- [x] User follow-up: show Đã dọn sạch phòng! using the existing centered gold/shadow wave popup, fade/scale and automatic cleanup. Final-room completion still emits once and creates one chest/opens gates; loaded completed rooms do not replay it.
- [x] Isolated old-spawner race reproduced wave2 stuck with actor totals[3,1,0],6 failed checks and no reward/open gate. Fixed headless race14/14, rendered final15/15, totals[3,4,6], one clear/reward and both gates open, exit0. Actual HurtArea damage/death animations exercised; final popup screenshot reviewed.
- [x] Rendered full physical-trigger wave/chest/teardown regression224/224, WAVE_FAILURES=0, exit0. git diff --check passes.
- [ ] This verifies a concrete matching failure mode; the exact callback/skill that removed an actor in the user's session was not captured. No manual full run, all legacy/cinematic suites, reviewer agreement, commit or push. Existing running coroutine must be replaced by reloading the scene; real saves were not edited.

## N91 — Spawn every enemy in a wave as one batch (2026-11-30)
User reports seeing only2 Mages in wave2 and no transition after killing them, then explicitly chooses spawning the entire wave at once. Scope: shared RoomWaveSpawner batch planning/reveal/instantiation plus regression fixtures/records; prior reported authorization persists. AC: wave2 produces2 Warriors+2 Mages in one frame after one shared reveal; every batch position is distinct, walkable, clear of world geometry and >=5m from Player; waves larger than marker count use safe offsets; no partial-batch clear; existing boss/teardown/reward behavior preserved. Checks: isolated actual-scene rendered tests for batch counts/frame/positions, six-room regression and teardown. Do not attribute the original user session to an unobserved cause.

## N92 — Restore basement boss encounter dialogue (2026-11-30)
User requests dialogue upon encountering mini bosses and boss. Prior reported owner approvals remain; no direct reviewer sign-off. Scope: scene-local BasementStory and wave provider hook for B1/B2 Executioner introductions, one story timeline, focused dialogue runtime fixture and cumulative records. AC: B1/B2 final wave waits for their respective once-only dialogue before the Executioner spawns; an interrupted dialogue does not mark it seen; Dark Fairy keeps existing B3 introduction/defeat dialogue and cinematic; no global boss AI/castle dialogue edits. Validate real Dialogic and wave flow in an isolated save, then diff check. N91 batch work remains in progress and will be recorded separately.

## N93 — Right-hand weapon and visible parry pose (2026-11-30)
User requests fixed right-hand held weapon and visible parry weapon animation. User previously authorized all relevant owner changes; no separate reviewer agreement implied. Scope: floating_blade.gd camera-relative held pose/parry offset and parry.gd pose lifecycle; focused rendered fixture and records. AC: weapon remains on right screen side for four view directions/camera rotations, moves during parry and returns to held pose after normal/early exit, preserves parry timing/collision and attack/skill visibility. Checks: isolated actual player/weapon Godot fixture across directions with success/cancel, rendered visual check where practical; diff check. Existing user changes preserved.

### N91 — Batch spawn validation
Implemented all-at-once spawn with separate ground/collision-checked positions, common warning effect, 5m player-distance recheck and wave_spawned signal. Headless actual-scene fixture371/371 passes after final recheck and N92 story integration, exit0; B1 wave2 contains2 Warriors and2 Mages in one frame. No rendered batch run after final distance check or manual combat playtest. Prior user stopped Computer Use; it was not resumed.

### N92 — Boss dialogue implementation
B1/B2 final Executioner waves await a dedicated dialogue with distinct persistent flags; cancellation does not set a flag and is retried. B3 retains Dark Fairy existing real proximity intro and defeat story/cinematic. Rendered Godot actual-wave/actual-Dialogic fixture13/13, exit0, including B1 interruption/retry, B2, and B3 natural proximity intro. Manual pacing, B3 actual full defeat cinematic and full campaign remain unverified.

### N93 — Weapon pose/parry implementation
Held sprite positioned at right screen-side hand for four view directions and camera yaw; parry interpolates raised/rotated weapon pose and resets it on exit. Actual Player rendered/headless fixture48/48 each, exit0: four directions x four camera angles, movement and reset. This confirms right screen-side placement; whether anatomical right-hand depiction matches every animation frame needs visual art review. Natural play, attack cancels, parry success timing and all equipment are not newly playtested.

## N94 — Keep the weapon on the character’s left hand (2026-11-30)
User clarifies that “left” means the character’s anatomical left hand, not a fixed screen side. Scope: correct held-weapon offset in `scenes/player/weapon/floating_blade.gd`, update `tests/parry_weapon_pose_check.gd` to assert the camera-projected anatomical hand offset, and update validation/change records. Acceptance: across all four facings and four camera yaws the held weapon position follows the character’s left axis projected onto the billboard plane; existing parry movement and pose restoration still pass. Check the isolated Godot player fixture and `git diff --check`. No gameplay timing, hitboxes, inventory or saves change. Visual pixel-level grip alignment remains a limitation because the fixture checks transforms rather than a rendered frame.

## N95 — Back-worn weapon and more B2 Wizards (2026-11-30)
User asks to undo the recent hand-held/parry weapon pose changes, display the weapon strapped behind the Player, and add more Wizards to B2. Scope: `scenes/player/weapon/floating_blade.gd`, restore the prior parry-state flow in `scenes/player/parry.gd`, update `tests/parry_weapon_pose_check.gd`, increase Skeleton Mage entries in `levels/level_1/b2_regular_waves.tres` and `b2_final_waves.tres`, and record validation. Acceptance: the weapon stays at the back and behind the player for all four facings/four camera yaws, remains stationary during parry, B2 regular waves remain totals3/4/6 and contain more Skeleton Mages, B2 final room remains4/6/1 with one Executioner. Check focused weapon fixture, six-room wave regression and `git diff --check`. No save/schema or boss changes.

## N96 — Float the weapon visibly behind the turning character (2026-11-30)
User clarifies “behind the character” means attached to the character’s back and visible over the body sprite, like Genshin Impact, not behind the Sprite3D draw layer. Scope: refine `floating_blade.gd` world-facing back/shoulder projection, front-of-body sprite depth and gentle float; extend the focused fixture to verify back-relative placement, left/right orientation, front visibility and bobbing. Acceptance: in all four facings and four camera yaws the weapon follows the character’s back/shoulder, stays visible when the back-facing sprite is shown, floats subtly, and does not add a parry pose. Check Godot headless and rendered fixture plus `git diff --check`; inspect a rendered back-facing frame.

## N97 — Main Menu route, restored floating weapon, B2 Necromancer and Coming Soon gate (2026-11-30)
Status: implemented; focused Godot fixtures pass. The user’s latest correction supersedes N97’s earlier request for a center-back visible-over-body placement: restore the floating weapon behavior from before the hand-held changes when available. The exact legacy float/sway implementation was found in commit `4460ee59` and restored, with one compatibility method for current cinematic callers.

Scope: verify the existing Main Menu New Game route to Basement1; restore legacy floating-blade animation and depth behavior; switch B2’s final mini boss to Necromancer with a once-only pre-spawn intro; place Coming Soon on Garden -> Castle and remove it from Castle’s future-floor door. Acceptance: New Game targets `basement_1.tscn`; blade returns to its authored mount with subtle legacy bob/sway and no new parry pose; B2 spawns exactly one Necromancer after its intro; Coming Soon is shown at Garden’s Castle entrance only. Preserve B2 wave totals, B1/B3 bosses, other routes, save flags and existing player combat. Validate the focused weapon, boss dialogue, wave and route/story fixtures plus `git diff --check`. User-reported authorization carries forward; do not claim independent reviewer agreement.

## N98 — Restore the original held blade, shrink it and lower its grip (2026-11-30)
Status: implemented; Godot visual/runtime verification remains pending. The latest user correction supersedes the N97/N98 floating/back placement requests. Restore the original hand-held pose from the pre-edit baseline, reduce only the legacy blade sprite to 82% scale, and move the hand anchor down by three source pixels. Keep existing parry behavior. Update the existing pose fixture to the new expectations. Check `git diff --check`; do not claim a Godot fixture run unless performed. No reviewer sign-off presumed.

## N99 — Move the held weapon to the left hand side (2026-11-30)
Status: implemented; visual/runtime verification pending. Invert the hand-side offset so the weapon appears at the character’s left side across facings; update the existing pose fixture’s expected offset. Preserve N98’s legacy-blade scale and lower hand anchor. Check `git diff --check`; do not claim Godot verification unless run. No reviewer sign-off presumed.

## N100 — Opposite-hand grip, upright sword tip and outward front edge (2026-11-30)
Status: implemented; Godot/render verification pending. Supersedes N99’s hand-side placement per the latest reference screenshots. Restore the opposite hand offset, orient the sword tip straight up, and set a deterministic horizontal flip for the front-facing (`down`) view so the sharpened edge faces outward. Keep N98’s legacy blade scale/lower anchor and existing parry behavior. Update the existing pose fixture. Check `git diff --check`; do not claim runtime verification unless run. No reviewer sign-off presumed.

## N101 — Correct the blade tip to render pointing upward (2026-11-30)
Status: implemented; visual/runtime verification pending. User reports the sword points down in the rendered front view and clarifies that “flip” means horizontal mirroring. Adjust the target angle for the Sprite3D billboard convention so the blade points up; keep `Sprite3D.flip_h` as the horizontal sharpened-edge orientation for the front-facing pose. Update the existing pose fixture. Preserve the opposite hand, reduced legacy size and lowered hand anchor. Check `git diff --check`; do not claim a Godot render/test unless run. No reviewer sign-off presumed.

## N102 — Lean the upright sword 30 degrees outward (2026-11-30)
Status: implemented; visual/runtime verification pending. Angle the blade tip 30 degrees away from the player’s center based on which hand holds it, keeping the tip raised and the front-view horizontal flip from N100/N101. Preserve opposite-hand placement, N98’s size/lower hand anchor and parry behavior. Update the existing fixture expectation. Check `git diff --check`; no Godot verification claimed unless run. No reviewer sign-off presumed.

## N103 — Reverse the 30-degree lean and switch hands (2026-11-30)
Status: implemented; visual/runtime verification pending. User’s screenshot correction supersedes N102’s tilt direction and N100’s hand placement. Move the grip to the opposite hand, reverse the 30-degree lean, and invert the horizontal flip selection to keep the sharpened edge outward in front view. Preserve tip-up orientation, legacy blade size/lower anchor and parry behavior. Update the existing pose fixture. Check `git diff --check`; no Godot verification claimed unless run. No reviewer sign-off presumed.

## N104 — Keep separate Left/Right hand poses and correct Right grip (2026-11-30)
Status: implemented; visual/runtime verification pending. User confirms the Left screenshot is correct and the Right screenshot needs the other hand. Keep the distinct Left and Right offsets; change only the Right-facing horizontal blade flip/grip so the sword is held by the opposite hand. Preserve N103’s reversed 30-degree tilt, tip-up target and N98’s scale/lower anchor. Update the existing fixture. Check `git diff --check`; no Godot verification claimed unless run. No reviewer sign-off presumed.

## N105 — Swap Right-facing grip and rotate clockwise (2026-11-30)
Status: implemented; rendered verification pending. Change only the Right-facing pose: move its hand anchor to the opposite side and rotate the existing Right orientation 90 degrees clockwise. Keep Left/up/down poses unchanged, retain Right horizontal flip, and preserve weapon scale, lower anchor, other facing poses and parry. No test fixture added or run. No reviewer sign-off presumed.

## N106 — Reverse Right-facing weapon rotation (2026-11-30)
Status: implemented; rendered verification pending. Based on the user's screenshot correction, rotate the Right-only sword pose an additional 180 degrees from N105 to correct the observed counterclockwise result. Preserve the opposite-hand anchor and all other facing poses. No test fixture added or run. No reviewer sign-off presumed.

## N107 — Apply the corrected sword angle to Left (2026-11-30)
Status: implemented; rendered verification pending. Apply the current Right-facing target rotation to Left as requested, preserving each facing's own grip offset and horizontal sprite flip. Up/Down remain unchanged. No test fixture added or run. No reviewer sign-off presumed.

## N108 — Package all current changes in one user-requested commit (2026-11-30)
Status: committed as `401f295f`; full path-by-path purpose inventory and validation limits recorded in `docs/project-changes-2026-11-14.txt` under N108. Scope is every current tracked modification and untracked file from the reviewed working tree, including tracked generated Godot caches and the existing B1 `.TMP` scene snapshot as explicitly requested. No reviewer sign-off presumed.

## T094 — Optional Recovery and NPC Branch Rooms in B1
- [x] Implement two optional branches off the existing B1 connector, relocate both to the screenshot-marked open areas, and add connecting corridors. N114 removes the recovery-caretaker instance and moves Traveler into that side room; N115 changes his one-time gift from EXP to a healing potion. No branch is required for B1 progression.
- Owner/reviewer: Lam / Quan (map integration review). Scope: `levels/level_1/basement_1.tscn` and new scene-local NPC dialogue/reward assets only. Preserve combat rooms, main route, pathfinder, checkpoints, shared Player/manager/save systems, and existing library/cache resources.
- Acceptance: two optional branches connect to the existing corridor; the first branch now contains Traveler with a one-time persistent healing-potion gift; existing map route stays intact.
- [x] Static check after relocation: 975 unique Floor cells and 383 unique Wall cells; both room footprints, corridor runs, four open thresholds, NPC placements, referenced resource paths, and `git diff --check` pass.
- [ ] Godot scene-load/traversal/dialogue/reward playtests remain NOT RUN; final visual placement and runtime behavior are unverified. No generator execution or reviewer sign-off claimed.

## N112 — Rotate the sword 180 degrees when facing left
- [x] Implementation: left-facing held sword uses its current side-facing pose rotated exactly 180 degrees (300° to 120° normalized); right/up/down poses, grip offsets, flip, parry and attacks remain unchanged. Existing fixture expectation updated.
- Owner boundary: Bao-owned weapon presentation; this is limited to the user's requested left-facing visual pose. No Player/combat API changes. No teammate review/sign-off presumed.
- [x] Static check: existing fixture expects 120° for left, 300° for right; `git diff --check` passes.
- [ ] Godot visual/runtime verification remains NOT RUN; no rendered result is claimed.

## N113 — Use the supplied Traveler art and update his dialogue
- [x] Implementation: the B1 NPC formerly shown as Khoa/Researcher uses `assets/npc/Traveler.png` as the in-world sprite and Dialogic portrait; the NPC is named Traveler in-game and has matching Vietnamese story/reward lines. The one-time EXP reward, repeat dialogue, and current scene transform remain intact. The user-added PNG is referenced without alteration.
- Scope: basement NPC scene/script, B1 instance, Traveler character definition and two Traveler timelines. No shared Player, inventory, save, or Dialogic infrastructure edits.
- [x] Static checks: image/scene/script/dialogue resource paths resolve; `git diff --check`.
- [ ] Godot texture import, scene visual and dialogue checks remain NOT RUN; no runtime behavior is claimed.

## N114 — Replace the first-room NPC with Foxy-sized Traveler
- [x] Implementation: remove the recovery-caretaker instance and move Traveler plus his PNG to its room transform. Calculate the 256 px texture pixel size from Foxy's 64 px frame so both display at 4 world units. Keep Traveler's one-time EXP and dialogue.
- Scope: B1 NPC instances and local sprite sizing only. Preserve the supplied PNG, other B1 room geometry, dialogue content, and unrelated user edits.
- [x] Static checks: current B1 scene has one Traveler and no caretaker instance; room transform, image, EXP/dialogue refs, 4-unit sprite calculation and `git diff --check` pass.
- [ ] Godot visual and import checks remain NOT RUN; don't claim runtime appearance.

## N115 — Change Traveler's one-time gift from EXP to a healing potion
- [x] Implementation: Traveler grants one `healing_potion` through the existing item reward path; no EXP is configured. First and repeat dialogue both describe the potion. Existing one-time reward flag is preserved.
- Scope: B1 Traveler reward property, two Traveler timelines, task/validation/change records. No shared inventory, Player, save, or reward-system changes.
- [x] Static checks: `healing_potion` exists in item catalog, scene uses the item reward path, first/repeat dialogue matches, `git diff --check`.
- [ ] Godot interaction/reward check NOT RUN. An existing save that has already recorded the Traveler's one-time reward flag will continue to show it as claimed.

## N116 — Arcana room blessings and combat feedback (2026-11-30)
User authorizes gameplay/FX/mechanics improvements and states all required permissions obtained. Owners: Bao (combat/build/UI), Lam/Quan (room rewards), Duy (enemy status integration). User authorization is recorded; independent reviewer agreement is not claimed.
Scope: stage-local reward controller/UI, room registration, player melee/parry hooks, BattleVFX adapter and pixelfx collect-burst export.
Acceptance: one nonstacking blessing per cleared wave room; three deterministic unowned choices from six; saved stage-scoped choices survive reload/death; other stages do not inherit effects; empty rooms excluded; bounded proc cooldowns; modal deferrable, responsive, keyboard-focusable and restores pause/mouse. Existing gates/chests/story retained.
Validation plan: isolated Godot fixture with disposable save/settings for reward/proc/lifecycle behavior, parse/load, rendered UI inspection, diff review. Full campaign balance remains a playtest task.
- [x] Implementation and isolated validation complete; see N116 result below for pending full-campaign acceptance.

### N116 result
- [x] Implement six stage-scoped blessings, saved nonduplicating room choices, deferred selection UI and pixelfx reward/proc feedback.
- [x] Add wave/remaining-enemy display, including pending spawn slots.
- [x] Isolated headless and rendered integration checks: 32/32 each; existing wave regression: 371 PASS / 0 FAIL. UI bounds and captured render reviewed; git diff --check passes.
- [ ] Full natural campaign playtest/balance/export and independent reviewer acceptance remain pending; existing engine diagnostics retained in validation log.

## N117 — Progression, linked skills and Gold economy (2026-11-30)
User requests redesign of EXP/SP/skill synergy and separate trade currency; prior explicit cross-owner permissions persist (Bao progression/combat/UI; Lam/Quan economy/farm; Duy enemy status integration). Independent acceptance not claimed.
Design/AC: 10 EXP per pickup point, threshold120+60*(level-1), +2 SP/level, fresh start3SP. Skills unlock sequentially at earned-SP gates1/3/5/7 with costs1/1/2/2; ultimates require active2/4, gates7/11, costs3/4. Character ranks cost1. Existing learned skills and exact refund ledger retained. Projectiles prime a4s same-element combo mark; melee or damaging area/beam skill consumes once for50% extra damage and8 stamina. Element-specific finisher benefits make chains distinct. Skill descriptions explain chains and prerequisites.
Gold: start50, earn5 per EXP pickup equivalent, seeds10, enchant20 per rank; inventory trade tab buys priced potions/gear and sells unequipped nonstarter items at one-quarter purchase value. Backend validates funds/items. Old enchant/seed SP refunded once, including checkpoint snapshot; gold and farm state roll back with inventory to prevent death trade duplication. Keep serializer/schema compatibility via extra versioned fields.
Validation: isolated Godot economy/migration/checkpoint/purchase and combo tests; UI rendering; source diff. Full campaign balance remains playtest work.
- [x] Implement progression costs/prerequisites and exact legacy refunds; separate Gold buy/sell, seed and enchant transactions; save/checkpoint migration.
- [x] Implement four-element mark/finisher combos, support-melee priming, Ma Hoa timing, Hoa No HP guard and fire evolution; synchronize graph, descriptions and visible feedback.
- [x] Isolated Godot 4.7.2 final headless 61/61 and rendered Compatibility/ANGLE 61/61; N116 regression 32/32; inspect trade, selected-skill description, combat burst and mark screenshots; git diff --check passes.
- [ ] Full natural campaign playtest/balance, export and independent owner/reviewer acceptance remain pending. Existing engine diagnostics are recorded in validation.md; no real-save/cache edits or commit/push performed.

## N118 — Arcana grimoire and readable enemy statuses (2026-12-01)
User requests remove/reduce combo toast, raise enemy statuses, seal entry in skill book, repeated page-turn transition, distinct Arcana styling, three inscribed lines with explicit replacement and revisit. Bao UI/combat, Duy status presentation, Lam/Quan room-reward integration; prior user permission retained, no independent sign-off. Preserve room claims separately from three active slots, migrate old saves deterministically, retain stage scope. AC: no large combo toast; status icons clear of health; seal tab opens animated violet book, three saved lines, choice then explicit destination/overwrite, only slotted effects active, revisit with no pending reward, combat/modal safety. Validate isolated real-stage save/slot/replacement/pause flows and rendered book/status placement. Implementation/checks pending.
- [x] Implement three active slots, saved room history, explicit destination/overwrite, revisitable violet seal folio with repeated page turns and inscription pulse.
- [x] Remove combo toast and floating reward button; elevate combo mark/slow icon above health and separate horizontally.
- [x] Isolated book fixture: 29/29 headless and 29/29 rendered; adapted slotted-proc regression: 27/27; progression/economy regression: 61/61. Inspect book choice/overwrite/inscribed and status screenshots; git diff --check passes.
- [ ] Natural campaign/controller playtest, every enemy sprite/camera combination and independent owner acceptance remain pending. Existing vendor/engine cleanup diagnostics retained.

## N119 — More and faster Arcana page turns (2026-12-01)
User requests faster and more repeated turns, including leaving the seal tab. Bao-owned book presentation; existing user permission retained. AC: five fast sheet cycles when opening Arcana or crossing into/out of its tab; normal tab changes use one fast cycle; pause/input shielding still releases at completion. Scope: SkillTreeLayout timing/sequence, existing book fixture timing and cumulative/validation records. Check isolated Godot book fixture and diff; no new assets/save or combat changes. Implementation/checks pending.
- [x] Implemented; rendered Godot book fixture 30/30 with entry/exit timing checks. No independent reviewer agreement claimed.

## N120 — Mirror the Left-facing weapon horizontally (2026-12-01)
User requests horizontal flip for the Left-facing weapon. Bao-owned presentation, prior authorization retained. Current Left already uses flip_h=true; invert that pose to false relative to its current appearance, preserving the existing grip/tip rotation and other facings. Update existing pose fixture expectation and verify in isolated Godot. No changes to attacks, parry rules or assets; independent reviewer acceptance not claimed. Implementation/checks pending.
- [x] Implemented; corrected existing fixture setup for deferred facing/current camera/projected grip. Headless Godot 80/80 checks over four facings/four camera yaws, including parry. Visual human acceptance remains pending.

## N121 — First-room dummy tutorial (2026-12-01)
User requests a tutorial at the first-room dummy explaining core game mechanics. Bao-owned controls/combat/UI; existing cross-owner authorization persists. Start after the existing B1 practice dialogue, once per save; approach the dummy, land a practice hit, try dash and parry, open the skill book, learn an active skill and try it. Explain that HP costs/skill points are shown before learning, EXP levels grant SP, Gold buys items, and cleared combat rooms can grant up to three Arcana inscriptions. Nonblocking, remappable-input prompts with skip and saved completion; no forced movement/camera or dummy combat changes. Scope scene-local tutorial adapter and B1 scene. Static source integration reviewed; runtime playtest not performed in this turn per current verification instruction.
- [x] Implemented scene-local optional sequence triggered after the opening practice dialogue; no dummy/AI or map geometry changes.
- [x] User then requested removing the tutorial popup; removed the scene adapter/resource and restored the dummy's original label. Tutorial popup no longer appears.
- [ ] Runtime scene reload after removal was not performed.

## N122 — Rename elemental combo marks as seals (2026-12-01)
User requests names “Ấn Phong, Ấn Hỏa, Ấn Băng, Ấn Lôi” instead of wind/fire/ice/lightning marks. Change only the floating label text; keep underlying element IDs, colors, effects, timers, save and book rewards unchanged. Static diff review; no runtime verification requested.

## N123 — Replace unsupported menu glyphs in itch/Web build (2026-12-01)
User reports square/missing glyphs in the itch menu. Replace decorative/icon symbols in main menu visible labels with Web-safe text: DAY & NIGHT, no symbol before HÀNH TRÌNH CỦA FOXY, LÊN/XUỐNG for navigation, and ASCII > focus/hover marker. Settings itself has no icon in source; the missing glyph there came from the button focus marker. Scope: main-menu presentation only; no input, focus, settings or save behavior changes. Static source/diff review; runtime Web export/render not verified.
- [x] Replaced unsupported glyphs shown in main-menu title, footer and focused buttons.
- [ ] Runtime itch/Web render not performed.


## N124 — Reliable, steerable melee impact (2026-12-01)
User asks to research and improve fighting enemies. Bao owns player combat; shared HitArea contact interface also affects Duy integrations. Prior recorded cross-owner user authorization (N116/N117) retained; no independent owner acceptance claimed.
Scope: weapon_attack.gd, Player melee hookup, optional HitArea automatic-contact filter, focused fixture and evidence/records. Preserve damage, charge costs, combo counts, 0.5s end cooldown, dash cancellation, slash/ice-shield assets, enemy AI, saves and pre-existing dirty files.
Acceptance before implementation: at most one automatic contact per target per swing; independent enemies can each be hit; next swing rearms; disabled/interrupted swings reject late contact rewards. New swing commits current movement direction, active swing keeps direction. Only damaging normal/stationary heavy contact gets local impact hold (45ms light, 65ms heavy/final), once per swing, without global pause/time scale; dash and one-click combo buffer remain responsive. Explicit HitArea.hit callers remain compatible.
References: Nicolas Kraj, GDKeys Anatomy of an Attack (https://gdkeys.com/keys-to-combat-design-1-anatomy-of-an-attack/), attack phases and impact pacing; Godot Area3D (https://docs.godotengine.org/en/stable/classes/class_area3d.html), enter signals/physics-delayed overlaps. Local tuning is proposed under this improvement request, not source-mandated values or proven campaign balance.
Checks: disposable project/custom save directory; actual Player/Enemy, physical contacts plus controlled re-entry/interruption/multi-target/buffer/direction; headless/rendered, progression regression and diff check. Natural campaign/balance and independent review remain limits. No unresolved dependency for this slice.
- [x] Implement and verify focused changes: final rendered melee 78/78; regression and limits recorded below.

### N124 aiming update — explicit user request (initial design; surrounding mobile targeting superseded by N128)
User additionally requests normal attacks automatically find targets or follow the mouse. Normal strikes now prioritize mouse/camera aim with a narrow 25-degree nearby-enemy assist; gamepad/mobile use movement/facing with a 70-degree forward auto-target cone. Candidate must be alive, visible, on the same floor (within1.5m), within weapon-scaled nearby reach and unobstructed by world collision. No forced backward turn, distant pursuit, movement teleport, or mid-swing tracking. Reacquire at each normal strike; charged attacks retain existing targeting. Check camera projections/yaws, target priority, occlusion, dead/hidden/distant/other-floor rejection, no-target fallback and input-device switching.

## N125 — Short active harvest instead of passive waiting (2026-12-01)
User asks to apply mentor review and confirms continuation; accepted direction replaces long farming wait with short action minigame. Lam owns farm; Bao interaction/UI; prior recorded cross-owner authorization retained, independent review not claimed. Scope farm_controller.gd, new small timing UI and focused tests. AC: one seed starts three 2-second timing rounds; misses/timeouts still yield1 produce, three successes yield2; F/remapped interact, ui_accept and button supported; 0.18s input debounce; close/reload preserves completed rounds and stock, no reroll of completed rounds; legacy planted records immediately harvestable; brewing/10Gold seeds/checkpoint policy unchanged. Play through actual UI, cancellation/resume, duplicate/invalid callback and save checks; render responsive layout. No full economy/balance acceptance claimed.

## N126 — Encounter variety and tactical cover (2026-12-01)
User requests mentor's diverse mobs/obstacles. Duy roster, Lam/Quan scene composition, Bao targeting; existing cross-owner authorization retained. Use existing EvilWizard1 projectile caster and EvilWizard2 close-range dual attacks in B2 regular/final lead-in waves; retain wave counts3/4/6 and4/6/1, B1 introductory roster and boss identities/clear flags. Add two small existing DecorProp crate cover objects to B1 Room2 and each B2 room, outside center/reward/door/spawn markers, with path-blocker membership. No generator, AI, map-cell or shared pathfinder rewrite. AC: wave batches still complete/gates/rewards resolve; cover blocks player/projectiles/aim ray and can be walked/dashed around; spawned enemies remain clear of cover, room paths connected. Checks actual-scene headless/rendered wave fixture plus physics traversal/cover fixture and screenshots. Natural full-campaign balance remains separate.

## N127 — Reusable mentor gameplay skill (2026-12-01)
User explicitly requests one skill.md; create project-local .agents/skills/mentor-gameplay/SKILL.md following skill-creator, with actionable review-to-implementation/verification guidance and current project entry points. No new blanket permissions or mandatory redesign from this one example. Validate YAML/name/references and inspect for placeholders; bundled validator if runtime available. Include skill in cumulative change record.

### N126 integration follow-up — actual pathing finding
Runtime fixture discovered existing basement Pathfinder has zero graph points because it accepts lowercase floor_ while MVP items use Floor_UnevenBrick. Existing Skeleton/Arcane chase vectors also move directly at targets, ignoring the available graph. For the new cover to be usable, add scene-local Floor_ prefixes (B1/B2 only) and an EnemyCharacter approach-direction/line-of-sight helper used by Skeleton/Arcane chase; preserve other mobs, attacks/damage, boss patterns and graph implementation. Review boundary expands to scripts/enemy.gd, scenes/enemies/skeleton/skeleton.gd, scenes/enemies/arcane/arcane_enemy.gd under prior user cross-owner authorization. Verify actual enemy walks around cover and melee cannot hit through it. Initial dash fixture incorrectly expected >4m from the existing3m dash; correct the test to the actual15m/s*0.2s distance, not the gameplay speed.

## N128 — Mobile action feel from user video (2026-12-01)
User requests Soul Knight-like play using existing assets and supplies B:/Screen Recording 2026-12-01 102441.mp4 (99.53s). Sampled12 frames; observed left joystick, prominent right attack, dodge/skill controls, and tutorial says holding attack repeats attacks. This is design reference, not permission to copy new external art or replace the game. Reuse existing Joystick Pack/weapon UI assets. Mobile ATK hold emits bounded normal-attack pulses with release between them; provide a separate charge button retaining existing held attack behavior. Desktop hold-to-charge unchanged. Auto targeting on mobile/controller may select nearby enemies around the player, with alignment preference; mouse keeps directional priority. Respect pause/menu/dialogue/death, release all synthesized actions on release/hide/tree exit. Validate simulated multitouch/hold/release, charge, pause and real Player integration. Actual phone/browser export remains pending. Update mobile feature task/validation records too.

### N124–N128 final implementation/verification state (2026-12-01)
- [x] N124: per-swing contact filtering, damage-confirmed impact hold, PC pointer assist and mobile surrounding auto-targeting; rendered 78/78.
- [x] N125/N126: timed harvest/save compatibility, existing enemy variety and cover; headless and rendered 68/68, including real Player walking/dash and Skeleton/Wizard routing. B2 Room1 cover aligned to grid centers at z11/17.
- [x] N128: hold-repeat normal attacks, separate charge, imported Joystick Pack assets, unscaled HUD CanvasLayer, separated action circles; actual Player rendered 18/18.
- [x] N128 Web follow-up: native mobile/web_android/web_ios visibility; desktop/touch laptop hidden. Exported component tested in Chromium device emulation for desktop, touch laptop, Android and iPhone: 4/4; mobile two-touch move+jump/release passed.
- [x] Regressions: progression/economy 61/61, rendered basement waves WAVE_FAILURES=0. Skill validator and git diff --check pass.
- [ ] Physical phones/Safari, complete game Web export/hosting, natural full campaign balance and independent reviewer acceptance remain unverified. Component Web fixture uses stub actors; it is not a full game port or phone performance test. No commit/push.

## N129 — Two-thumb directional combat (2026-12-01)
Owner: Bao. User requests existing-asset gameplay/control improvements toward Soul Knight mobile. Implemented in ui/mobile_controls.gd and the existing Player melee input adapter: center ATK hold retains auto-target repeat; drag selects exact camera-relative heading; movement/attack retain separate finger ownership beyond control circles. Existing Joystick Pack supplies direction handle; pressed buttons retain consistent size. Blocked gameplay releases native and synthetic actions; touch ownership is canceled on interruption. PC controls and authored combat timing preserved. Acceptance and file/review scope are recorded in specs/002-mobile-controls/tasks.md.
Verified: actual Player touch fixture headless and rendered 34/34; windowed rendered melee regression 78/78; exported-component Chromium profiles 4/4. Physical phones/Safari, natural campaign/menu usability, full game Web performance and independent review remain unverified. No new cross-owner system edits, no commit/push.


## N130 — Immediate held melee and combat feedback (2026-12-01)
Owner: Bao (input/combat/camera/FX); Duy shared enemy health signal integration under existing recorded N116/N117 cross-owner user authorization. No new teammate/reviewer approval claimed. User explicitly removes melee charge, superseding N128/N129 charge-preservation guidance on PC and mobile. Scope: weapon_attack.gd, player_state.gd, player.gd aim-ray adapter, mobile_controls.gd, camera_rig.gd, battle_vfx.gd, enemy.gd; existing pixelfx spawn/poof export; focused feedback fixture and mobile regression. Preserve existing dirty changes, slash/ice-shield assets, enemy death animations, loot, wave timing, saves and generators.
Acceptance before implementation: first normal swing starts on press; sustained PC/touch hold chains normal strikes and restarts after authored combo cooldown without charge/stamina cost; tap stops after one strike, release stops future repeats, dash cancels immediately, interrupted touch requires fresh press. Remove mobile CHARGE. Bounded short camera translation reacts to confirmed melee damage/player damage/death, keeps yaw/pitch and gameplay aim unchanged, clears on pause/control loss/snap and has exported intensity control. Enemy death adds one short world-anchored poof independent of enemy deletion, no false death on initialization/repeat health notifications, no loot/clear changes. Checks: disposable Godot/custom-user actual Player/CameraRig/Enemy scenes, sustained four-weapon input, touch integration, rendered shake amplitude/decay/aim and death lifecycle; relevant wave/impact regressions and diff check. Physical phones/Safari/natural campaign and independent review remain separate. Status: implementation in progress; runtime unverified.

N130 implementation update: first contact per swing now adds existing pixelfx impacts/hit-spark (faster playback, finisher scale) alongside bounded camera response. Existing normal slash output preserved; removed obsolete charged attack FX branches. Regression fixtures updated only where charge expectations are superseded: mobile separate CHARGE and two synthetic heavy-phase cases; contact dedup, health/Arcana, dash and cursor checks retained. New feedback fixture covers five weapons including starter blade, missed swings, camera amplitude/decay/pause/aim, received damage and actual Skeleton death/EXP lifecycle. Initial rendered feedback41/41, mobile33/33 passed; interim melee77/78 failed obsolete charged-contact expectation, not a reported gameplay regression. Final rerun pending. Web initial launch missing NODE_PATH; rerunning with bundled Playwright.


### N130 final state — implemented and controlled-runtime verified
- [x] PC/touch press starts ordinary swing immediately; five weapons including starter blade repeat on sustained hold, stop on release and preserve end-of-combo cooldown. Tap does not buffer itself; dash cancels. Charge attacks and the dedicated touch charge button removed by explicit user instruction.
- [x] Damage-confirmed pixel contact spark/stronger finisher impulse, received-damage shake, one-shot enemy poof, stable gameplay aim and configurable/capped shake integrated using existing assets.
- [x] Godot4.7.2 Compatibility/ANGLE rendered feedback47/47, melee76/76 including actual OS pointer, mobile33/33; actual basement wave regression371 PASS and WAVE_FAILURES=0. Exported real mobile component Chromium/Edge emulation4/4 with17 mobile buttons and no page errors.
- [x] Contact sheets plus rendered death/mobile screenshots inspected; git diff --check passes (existing CRLF normalization warnings).
- [ ] Physical phone/Safari, natural full campaign feel/balance, complete-game Web export/performance and independent owner/reviewer acceptance remain unverified. Existing shutdown ObjectDB/resource warnings persist. No commit/push. Detailed evidence in validation.md and docs/validation/combat-feedback-2026-12-01/.


## N131 — Readable melee hitbox slash (2026-12-01)
Owner: Bao. Explicit user request: add slash feedback so the player can understand attack reach. Scope: existing WeaponAttack visual integration, a small runtime range-slash helper/shader and actual-scene verification. Reuse exported pixelfx melee/sword-slash frames; no raster/legacy slash/shield edits and no combat, enemy, map or save-rule changes. Existing dirty N124–N130 work preserved; no new cross-owner edits or independent reviewer approval claimed.
Acceptance before implementation: a ground-plane slash footprint is aligned to the actual BoxShape3D transform/size (including equipment width/reach and reach enchant); low wind-up preview and brighter active window make the real X/Z footprint readable in all four directions. Reuse existing art inside a translucent edge/fill constrained to that footprint. Keep depth testing, pause with the attack timeline, hide immediately on exit/dash/cancel, and reuse one mesh per Player without accumulation. Authored billboard slash, committed strike direction, hold-repeat, hit timing/damage/dedup and all previous FX remain unchanged. Checks: disposable Godot/custom user actual Player, four facings/five weapons/reach enchant, rendered visual footprint/active window/cancellation/pooling and existing melee regression. Physical phones/natural campaign remain separate. Status: in progress, runtime unverified.

N131 rendered iteration: initial fixture84/86 missed the first short active window while first Player/HUD/shader pipelines initialized; later19 direction/weapon cases and geometry/cancel checks passed. Add initial fixture warm-up before timed cases; preserve original failed log. Visual inspection found the north-facing ground slash covered by the Player billboard. Keep a subtle exact-footprint ground plane and draw the existing slash on a second plane near the top of that same real hitbox, both depth-tested and X/Z-constrained; one reusable helper with two fixed meshes, no per-strike allocations. This refines the earlier one-mesh assumption for four-direction readability without changing hitbox/damage. Final verification pending.


### N131 final state
- [x] Existing slash atlas reused for an in-box cut plus subtle exact-footprint preview; size/rotation inherit actual hitbox, equipment and reach enchant. No art/damage/timing/input changes.
- [x] Low wind-up, bright active frame, frozen pause/impact phase, immediate dash/exit/end hiding and one reusable two-mesh helper implemented.
- [x] Actual Player rendered range86/86 across five weapons/four directions; existing melee76/76 including OS cursor. All four sword directions and spear/axe/enchant screenshots inspected.
- [ ] Natural campaign/cold-start performance, real phones/full-game Web GPU and independent reviewer acceptance remain unverified. Existing engine shutdown cleanup warnings remain. See N131 validation and evidence directory; no commit/push.


## N132 — Single horizontal sword sweep, corrected user intent (2026-12-01)
Owner Bao. User clarifies N131: one animated sword sweep lying flat in X/Z and sized to actual hitbox, not a rectangular footprint/overlay. Supersede N131 rim/fill/two-plane design. Scope existing melee_range helper/shader and WeaponAttack visual dispatch only; reuse unchanged bundled sword-slash atlas, crop transparent padding in UVs, one reusable horizontal mesh near top of real hit volume for top-down readability. Remove old duplicate camera-facing normal slash dispatch. Preserve normal attack timing/damage/contact/hold/aim, all non-melee effects, enemy/map/save code and baseline dirty work. Acceptance before implementation: no footprint/border/fill, one animated visible crescent per strike, its plane X/Z dimensions/transform follow hitbox including equipment/enchant, moving frames and alternating sweep, immediate dash/end cleanup, no growth with hold. Checks existing actual Player range fixture updated for single elevated plane and animation progression, four facings/five weapons/enchant, rendered screenshot inspection and76-case melee regression. No new owner approval or natural/device acceptance claimed.


## N133 — Match Arcana-to-personal page-turn direction (2026-12-01)
Owner Bao. User explicitly requests Arcana/Ấn -> personal skills to flip in the same direction as Arcana -> elemental skills. Inspect actual current tab IDs and turn sheets; preserve all other tab directions, five-leaf cadence, page content and pause ownership. Scope one direction-selection branch in ui/skill_tree_layout.gd (already dirty) and observed-sheet assertions in existing arcana_book_check fixture. Acceptance before implementation: both Arcana exits use the same existing RIGHT sheet and complete on the selected tab with normal book tint/content; other transitions unchanged. Validate actual rendered book transition/atlas sheets in disposable project/custom user, not just a static expression. No independent reviewer acceptance claimed.


### N132 final state
- [x] Superseded N131 rectangle/ground preview with one animated horizontal sword sweep, cropped from unchanged existing art and fitted to real box size/heading/reach/enchant. Removed duplicate normal billboard slash; gameplay untouched.
- [x] Rendered actual Player sweep107/107, melee76/76; all four facings and enlarged spear screenshots inspected.
- [ ] Natural campaign/cold-start/device/full-game Web performance and independent acceptance remain unverified; existing engine shutdown cleanup warnings persist.

### N133 final state
- [x] Arcana -> personal now uses the same existing RIGHT animation as Arcana -> elemental. Other tab directions/cadence/content/pause unchanged.
- [x] Rendered actual Arcana book33/33 including observed live sheet equality and final personal-page pause/tint.
- [ ] Real-device/browser animation and independent reviewer acceptance remain unverified. No commit/push.


## N134 — Ground-level full-width elemental sweep (2026-12-01)
Owner Bao. User requests lowering the single horizontal sword sweep almost to the ground, filling the hitbox width, and coloring by element. Supersedes N132 upper-plane placement and weak source-tint treatment. Scope existing melee_range helper/shader, its WeaponAttack configure color argument and existing actual Player sweep fixture. Preserve one mesh, actual box X/Z/reach/enchant, normal strike timings/damage/contacts/aim/hold, other FX, assets and unrelated dirty work. Acceptance before implementation: the plane sits at the real hitbox bottom+0.025 (authored Player ground height~0.075), width/depth still match actual box; animated per-frame source crop removes width padding so the bright blade occupies~90%+ of plane width during active frames. Recolor source blue to Wind mint, Fire orange/red, Ice blue and Lightning yellow with a bright white core, based on equipped resonance. Neutral blade remains pale. Preserve depth test and natural actor/terrain occlusion, pause/impact/dash/end cleanup. Check actual Player all facings/five weapons/enchant, rendered frame motion, low height, mesh count, actual elemental colors/screenshots and relevant melee regression in disposable project/custom user. Phone/full-game Web/campaign acceptance and independent sign-off remain separate.


### N134 final state
- [x] Single horizontal sweep lowered to the real hitbox bottom+0.025, width/depth still exactly follow actual hitbox and equipment/enchant. Per-frame UV crop expands visible blade width without increasing damage range.
- [x] Equipped-element colors implemented: Wind mint, Fire orange/red, Ice blue, Lightning yellow; neutral pale, white core retained. No bitmap edits or duplicate/range-outline FX.
- [x] Actual Player rendered147/147 plus melee76/76; all four palette screenshots inspected.
- [ ] Natural campaign/terrain/actor occlusion coverage, cold-start and real phone/full-game Web GPU acceptance, independent review remain unverified. Existing shutdown warnings persist. No commit/push.


## N135 — Garden NPC trading, remove backpack shop (2026-12-01)
User explicitly moves buying/selling to a Garden NPC and removes it from backpack. Bao owns inventory/UI, Lam Garden farm merchant integration under prior recorded N116/N117 cross-owner user authorization; no independent sign-off claimed. Scope InventoryMenu trade UI removal/rejection, existing Farm merchant dialogue/menu (Garden-only item trade), seed_merchant timeline and actual UI/transaction fixture. Reuse existing GameManager buy/sell prices, atomic checkpoint/save transaction guards, merchant sprite, seed/brew paths and UI panel. No shop-price/economy/save schema/map generator changes. Acceptance before implementation: bag has no trade tab or trade entry; Garden NPC can open item buy/sell after dialogue, non-Garden seed sellers cannot; transactions show prices/Gold and protect equipped/starter items/stacks/checkpoint conflicts; close/return releases interaction, stale callbacks cannot trade after closing; seed/brew/harvest and existing bag features remain available. Validate actual Garden/dialogue/menu, real buy/sell persistence/rejection, backpack and relevant progression/farm regressions in disposable project/custom user. Status in progress.


## N136 — Tâm Bão sustained nearby Lightning damage for2s (2026-12-01)
User explicitly changes ultimate_lightning_1 from a burst into continuous Lightning damage to nearby enemies for2 seconds. Bao owns Player/skill; Duy shared periodic-damage delivery helper under prior recorded N116/N117 cross-owner authorization, no independent reviewer acceptance. Scope Player finite physics-time storm, narrow EnemyCharacter periodic-hit delivery through existing HurtArea (same stagger bypass as burn, no AI rewrite), skill-book description, actual-scene fixture. Preserve current7m radius/2.5m floor band,20s cooldown/rage requirement/cinematic and existing damage budget: current scaled4x attack total split into8 fractional ticks at0,.25,..1.75s, effect active until2s. Re-evaluate live eligible nearby targets each tick around current Player; one initial combo consume/first-contact freeze/reward per target, no self-generated rage from DOT or repeated stagger. Stop on death/dialogue/removal; pause freezes duration; no stacking. Retain existing lightning FX/status assets, normal control and other ultimates. Validate per-tick real HP/timestamps, moving targets/player, range/floor/dead exclusions, pause/death/teardown and real Skeleton lethal death/EXP; relevant combat/economy regression. Status in progress.


## N137 — Chosen-element normal-attack traits (2026-12-01)
User explicitly requests normal attacks inherit the chosen element: Fire burns, Ice slows, Lightning stuns, Wind increases attack speed. Bao combat/skill UI; Duy existing enemy status APIs under prior recorded N116/N117 user authorization, no new AI edits or independent review approval. Scope Player selected-element trait delivery, WeaponAttack per-strike element/tempo snapshot and damage-confirmed per-target hook, skill-book descriptions and focused fixture. Source of truth is GameManager.weapon_form chosen through skill tree, not fixed equipment resonance. Before choosing, normal hits have no passive trait; keep equipment-only visual tint fallback. Conservative reversible tuning: existing burn0.5HP/1s refresh/no stacks; Ice50% slow1s; Lightning existing freeze/stun0.2s; Wind25% faster normal swing and combo-end attack recovery. No basic-attack stamina/damage/range change. Use selected element for slash tint after choosing; snapshot at each strike and reset tempo when changing/clearing. Apply states only to real living damage-confirmed normal contacts, once per target per swing; preserve contact/Arcana/skill/ultimate interfaces, N135 shop and N136 storm. Tests actual Player/HitArea/Enemy overlap, no-element/miss/duplicates/multiple victims, Fire tick/refresh, Ice slow/expiry, Lightning stun/release, Wind tempo/recovery and element switching; relevant melee/economy/storm/farm checks. No natural campaign/device balance acceptance claimed. Status in progress.

N137 scope refinement: common freeze is movement-only for Skeleton/FSM mobs. Add generic EnemyCharacter apply_skill_stun/update lifecycle (physics AI + animation pause, game-time expiry and prior-state restore), leaving other freezes/burn unchanged; test actual attack animation/block/resume. Prior cross-owner user authorization retained, no new independent sign-off.

N137 verification follow-up: corrected initial SP setup reaches26/27; actual Ice expiry/restoration check failed while other selected-element traits passed. Existing slow implementation combines a SceneTree wait with a wall-clock deadline and starts another coroutine on every refresh; source shows an early callback can skip restoration, and later duplicate callbacks can restore already-cleared base=-1. Exact failing callback timing was not instrumented (root-cause timing remains hypothesis). Replace this narrow slow lifetime with one game-time remaining duration in existing Enemy _process, refreshed by max duration and restoring base speed once. Test real expiry, pause and repeated-hit refresh. This also affects existing slow skill callers; preserve speed factor/refresh semantics and run relevant regressions under prior shared owner authorization.


### N135 final state
- [x] Backpack trade tab/builder/entry removed; actual Garden merchant dialogue owns item buy/sell using existing transaction backend/prices. Seed/brew and inventory equipment/consumables/farm preserved.
- [x] Fixed merchant title/Gold stays visible while rows scroll. Real dialogue/UI/save/stale/checkpoint/non-Garden checks31/31; economy62/62 and farm68/68 pass.
- [ ] Natural campaign/phone/browser shop acceptance and independent review remain pending; known shutdown diagnostics remain.

### N136 final state
- [x] Tâm Bão deals8 fractional Lightning ticks over2s around current Player, preserving old total budget/radius/cooldown/rage; finite targeting, pause/cancel and real periodic lethal callbacks implemented.
- [x] Actual HP/movement/pause/death/teardown/Skeleton EXP integration19/19, final shared-code regression passes; description/presentation synchronized.
- [ ] Full campaign balance/all enemy/cinematic variants, real device/browser performance and independent acceptance remain unverified.

### N137 final state
- [x] Selected-element ordinary attacks: Fire0.5HP/1s refreshable burn, Ice50%/1s slow, Lightning true0.2s action/animation stun, Wind1.25x swing/recovery rate. Selected color/tempo snapshot and per-target damage-confirmed delivery preserve other combat.
- [x] Slow expiry repaired as one game-time lifecycle after real26/27 failure; restore/pause/refresh now verified. Selected-trait fixture29/29, final melee76/76, economy62/62, farm68/68, storm19/19 pass.
- [ ] Natural campaign/balance, all actors/cinematics, real phone/full-game Web and independent reviewer acceptance remain unverified. No commit/push; detailed diagnostics/evidence in validation ledger.


## N138 — Reference-style control guide popup (2026-12-01)
Owner Bao. User requests an instruction popup matching attached visual reference. Add independent HUD canvas: dark translucent card, gold border/title, white labels/cyan instructions below health. Accurate PC InputMap/mobile instructions, non-modal input-transparent body, close and reopen buttons, session-only collapsed state, hidden during menus/dialogue/death. Responsive bounds avoid joystick and action circles. No save/input bindings, combat, map, generator or ownership changes. Actual HUD fixture and existing mobile regression plus rendered screenshot inspection required. Preserve all previous dirty changes/caches. Status in progress; physical phone/Safari and independent reviewer acceptance remain unverified.

### N138 final task state — implemented and controlled-runtime verified
- [x] Reference-style non-modal dark/gold control card under health; white/cyan rows, close button and question-mark reopen. Body ignores mouse/touch. Session-only collapse survives actual Player/HUD recreation; no save/settings mutation.
- [x] PC uses current InputMap bindings and refreshes remaps; mobile reads actual action labels, explains joystick and auto/manual aim plus held normal attack. Hidden during dialogue, pause/menus and death; responsive separate canvas avoids joystick/action circles in rendered landscape/portrait.
- [x] Godot4.7.2 Compatibility/ANGLE actual HUD fixture21/21 and existing actual mobile integration33/33 pass. Three screenshots inspected. Detailed conditions/limits in validation.md and docs/validation/control-guide-2026-12-01/.
- [ ] Physical phone/Safari, natural full-game usability and independent reviewer acceptance remain unverified. Existing vendor UID fallback, anchor and shutdown diagnostics persist. Prior dirty changes/caches preserved. No commit/push.

## N139 — Enemy and boss tactical variety (2026-12-01)
User explicitly authorizes previous proposal and boss extension. Scope Duy enemy AI/shared combat integration; user authorization is not teammate sign-off. Skeleton hurt preserves cooldown, locked-direction warning/lunge and ranged spacing; arcane alternating finite warning zones/projectiles, duelist/Executioner lunge and heavy recovery; Dark Fairy distance-aware choices and rotating phase-two lanes. Health/damage, finite waves, introductions, gates/rewards retained.
Acceptance/checks: rendered actual-scene physics for warning delay/direction lock/dodge, floor/wall safety, hurt/parry interruption, cooldown, zone cadence/caps/cleanup and boss phase/recovery; existing melee/status and wave regressions. Natural campaign balance/device performance unverified.
Status: implementation in progress; no runtime or reviewer acceptance claimed.

### N139 final state
- [x] Skeleton telegraph/lunge, finite retaliation/cooldown preservation, ranged spacing/locked aim; caster finite warned zones and cleanup.
- [x] Executioner/duelist lunge, boss punish windows and Dark Fairy adaptive choices/alternating spell lanes.
- [x] Rendered actual-scene fixture39/39, melee76/76, sequential traits29/29, wave371 checks/zero failures. Failed intermediate/concurrent evidence retained with limitations in validation.md.
- [ ] Natural campaign balance, all terrain/actor variants, real devices/full-game Web and independent owner acceptance remain unverified.

## N140 — Restore crop growth; timing only at harvest (2026-12-01)
User confirms planting as before and minigame at harvest. Lam farm/save integration, Bao player interaction; authorization is user's request, no teammate approval asserted. Restore90s timestamp growth/visual stages; seed consumed once and plant UI closes; three timing rounds only on mature crop, resume/save/cancel/timeout and bonus remain atomic. Preserve old crop/partial round saves and checkpoint rules. Check actual-scene planting/growth/early rejection/harvest/input/timeout/reload/brew.
## N141 — Necromancer hurt volume
Duy enemy collision. Enlarge only receiving-damage capsule to match large sprite, retaining locomotion collider. Verify rendered shape and real attack-area overlap at newly covered torso/side, outside miss and ordinary-enemy isolation.
## N142 — Merchant Buy/Sell subtabs
Lam/Bao merchant UI. Fixed Mua/Bán selector, one list visible at a time, tab-specific stale-action guards and transaction/pricing/save behavior retained. Actual Garden/dialogue, each tab, buy/sell, scrolling/header and rejects.
## N143 — Gold earned only from trading
Shared progression/economy. Remove automatic Gold conversion from award_experience, covering chest and mob pickups; retain EXP/levels/SP, unique claims, chest item drops and existing starting/saved Gold. Sell remains sole gameplay Gold increment. Verify real chest opening/pickup/restore and EXP awards no Gold, sales earn Gold, save/duplicate guards and existing economy regression. No retroactive subtraction.
Status all four: in progress; preserve incoming N139 changes, .godot/uid_cache.bin and newly generated test UID. No generators/production saves/commit/push.

## N144 — Faster projectiles / N145 — Normal attacks break hostile projectiles
User adds both requests while N140–N143 are active. Bao combat/projectile and Duy enemy projectile integration. Increase enemy/player flight speeds by40% while preserving range/damage and existing stage scaling; normal melee active volume consumes only hostile breakable projectile bodies, synchronously disarming damage and avoiding duplicate consumption. Reflected/friendly projectiles, skill contacts and inactive/cancelled swings remain excluded. Check actual flight/contact with all three hostile projectile families and existing melee/parry regressions. Status in progress; no owner/reviewer sign-off claimed.

### N140–N145 final task state
- [x] N140 restored timestamp growth; harvest-only minigame, progress/legacy/checkpoint/atomic rewards. Farm72/72.
- [x] N141 larger separate Necromancer hurt capsule with real side/upper hits/outside miss.
- [x] N142 fixed exclusive Mua/Bán subtabs; real Garden trade34/34.
- [x] N143 EXP/chests no longer grant Gold; sales income and existing balances preserved. Economy62/62; real chest pickup/restore included in new26/26 fixture.
- [x] N144 faster enemy/player flight with existing Stage scaling; descent launch and CCD for bombs.
- [x] N145 ordinary melee destroys hostile shots, preserves reflected shots, disarms immediately and cleans up on exit. New26/26 and melee76/76.
- [ ] Natural campaign balance, all variants/terrain/lowFPS, physical devices/full-game Web and independent reviewer acceptance not verified. Known shutdown diagnostics/historical failed fixtures remain documented. No commit/push.

## N146 — Illustrated main menu background (2026-12-01)
Owner: Bao/UI integration, directly requested by user. Scope: approved generated day/night background PNG, main_menu.gd backdrop rendering and text contrast; no shared gameplay interfaces or other-owner systems. Preserve existing cache/import changes. Acceptance: the exact chosen scenery fills every viewport without distortion/blank bars, title and existing buttons remain readable, background cannot intercept input, current settings and confirmation remain usable. Checks: source diff, isolated Godot import and existing menu layout fixture, rendered landscape/portrait screenshot inspection. No unresolved design dependencies; no teammate/reviewer approval claimed. Status: in progress, runtime unverified.

### N146 final state
- [x] Approved illustrated day/night scenery copied byte-for-byte into assets/ui/main_menu, preloaded by the actual main menu. Aspect-preserving centered cover replaces procedural towers/time-of-day background; existing sparkles retained. Full-viewport vignette and local label shadows improve contrast.
- [x] Isolated Godot4.7.2 headless menu layout42/42 after final change; rendered ANGLE/AMD780M preview6/6 including texture, initial focus, settings open/cancel, New Game confirmation/Back. Inspected1280x720,540x960 and portrait confirmation captures.
- [ ] Physical devices/Web and independent reviewer acceptance unverified. Portrait intentionally crops scenery edges (tower may be outside crop) and retains existing compact centered two-column menu. Existing footer crowding and vendor/anchor warnings not addressed. See validation.md for historical failed checks and exact limits. No commit/push.

## N147 — Unified upper-right buff area (2026-12-01)
Owner Bao/HUD. User requests skill/status buffs below HP move beside potion buffs. Scope ui/player_hud.gd presentation only; no potion/skill mechanics or save changes. Reparent active-status strip into existing PotionHUD, align right, match badge text readability and wrap rows within bounded viewport width. Preserve countdown/expiry, potion shield meter, skill-tree visibility and mouse passthrough. Acceptance: simultaneous ATK/speed/ice-shield and potion badges occupy top-right shared stack; none left below HP; all fit landscape/square/portrait without HP overlap; timers update/expire and skill-tree hide/restore works. Checks: real Player/HUD rendered fixture, existing quick-item/HUD regression, diff check. Prior N146 and source cache/import changes preserved. Status: in progress; no independent review claimed.

## N148 — Generated UI art previews (2026-12-01)
User requests panel, buttons, tabs, background and icons. Built-in imagegen produces five coordinated purple-stone/gold/amethyst PNG previews shown inline, following earlier preference for chat display. Scope art previews, not global menu reskin implementation. Inspect all five for content/legibility and distinguish generated designs from engine-integrated assets. No shared interface changes or reviewer acceptance.

### N147 final state
- [x] ATK/speed/ice-shield status strip moved into existing upper-right PotionHUD below potion icons;10px labels, right-aligned flow rows, bounded46% width (max360 logical HUD units), explicit right offsets. Mouse passthrough and skill-tree parent visibility retained. No Player/potion mechanics changed.
- [x] Real Player/HUD rendered fixture32/32: actual protection/strength application, all three skill statuses, four screen ratios, bounds/right-side/HP separation, potion/status row separation, hide/restore/countdown/expiry. Existing quick-item/HUD rendered regression201/201. Landscape/portrait captures inspected.
- [ ] Physical devices/Web/natural campaign and independent review unverified. Controlled time advancement and status seeding documented in validation; existing vendor/anchor/shutdown diagnostics remain. Prior N146/dirty cache/import changes preserved. No commit/push.

### N148 final state
- [x] Built-in imagegen generated and displayed five original coordinated previews: panel, four button states, three tab states, quiet menu background, twelve-icon sheet. Purple stone/antique gold/amethyst style; no text baked into assets. All five visually inspected.
- [ ] Preview art is not a global menu reskin and has not been integrated, sliced, nine-patch tested or checked at small device sizes. Following earlier chat-only image preference, files remain in built-in generated-image storage. No acceptance/reviewer agreement claimed.

## N149 — Apply generated Arcana menu art (2026-12-01)
Owner Bao/UI, directly authorized by user after N148 previews. Shared theme boundary: inventory, pause/settings, main menu, skill-book controls and Garden merchant/brewing presentation; user request authorizes presentation integration, no Lam/Duy agreement asserted. Scope: project-local original5 PNGs and deterministic UI slices, preparation script, reusable image-backed skin/icon helper, existing menu adapters and evidence/docs. Preserve all incoming N146/N147 changes, caches/import sidecars, menu logic, save/economy/skill rules, book animation, gameplay art and map ownership. Acceptance: panel/button/tab/background/icon art visibly used; readable normal/hover/pressed/disabled/focus/selected states; no growing minimum-size/layout regression; real inventory/settings/trade/skill actions still work at landscape/portrait. Checks: isolated Godot import, rendered menu gallery and appropriate existing menu/HUD/trade/skill regressions, diff check. Generation complete in N148; this task prepares/imports and applies those exact assets, no image regeneration or map/library generator run. Status: in progress; no independent review claimed.

### N149 final state — applied and controlled-runtime checked
- [x] Exact five generated originals preserved in project;21 normalized PNG slices prepared offline with Godot, including main/quiet body frames, button/tab states and12 icons. New cached image-skin helper adapts shared menus. Actual normal/focus/disabled/selected presentations and landscape/portrait gallery inspected.
- [x] Main menu, inventory/detail/slots, pause/settings/dialogs, Garden merchant/brewing shell and skill-book controls/background use the kit. Book animation, item/spell art, transactions, saves, progression and gameplay remain native existing logic.
- [x] Final main layout42/42; rendered quick-HUD201/201; Garden trade34/34; skill-book pause/cinematic65/65; gallery3/3. Inventory156/171 and settings41/53 have exactly the same15/12 failing labels with pre-art HEAD UI baseline; this is NOT full acceptance. The old settings fixture's ContentScroll lookup corrected only in isolated test copy.
- [ ] Existing failures/shutdown warnings, physical devices/Web export, natural campaign/owner review remain unresolved. Portrait retains existing compact/multi-column layouts; no new responsive redesign claimed. No commit/push. Detailed files/evidence in cumulative ledger and validation.md.

## N150 — Main menu/loading visual corrections (2026-12-01)
User supplies3 screenshots and requests five corrections: main text/frame alignment, visible focused Continue, evenly centered elemental orbit, border-only focused Back, aligned loading labels. Owner Bao/UI; scope ui/main_menu.gd, ui/arcana_theme.gd, ui/scene_loading.gd and focused evidence/docs. Preserve N146-N149 and all incoming dirty files including Traveler.png/cache; no image regeneration, gameplay/loader sequencing/save-rule or other-owner changes. Acceptance: existing-save/no-save/conflict Continue states are legible; live text remains inside frame at landscape/portrait/small logical sizes; save/status/footer do not overlap; four equally spaced elements orbit actual portrait center and rotate about their centers; Back keeps purple interior with edge focus, title/loading headings sit within their own decorated row. Checks: isolated rendered save/no-save/focused modal/loading progress+error, geometry/color/orbit sampling, existing42-check layout and real loading transition/error retry if suitable. Status: in progress; no reviewer agreement claimed.

### N150 final task state — implemented and controlled-render verified
- [x] Focused Continue uses light text; disabled no-save state remains readable. Main button labels stay centered without focus-prefix padding, hover translation or press scaling.
- [x] Main heading is a dedicated framed row on quiet body frame; save summary/status are inside panel and footer is separate. Existing42/42 layout plus saved/no-save frames inspected; four requested window ratios fit.
- [x] Elements use four quarter-turn phases, equal112x72 orbit centered on actual bobbing portrait and centered rotation pivots; sampled through full revolution.
- [x] Confirmation Back and loading-error Back keep purple normal face and border-only focus; no gold tab face. Confirmation cancel/save preservation checked.
- [x] Loading uses quiet outer frame + explicit centered heading row and aligned details. Rendered focused fixture78/78 including actual scene transition/error Back/retry to real menu. Separate deterministic23% captures at3 sizes.
- [ ] Physical devices/Web, independent review and natural full campaign unverified. Existing vendor/anchor warnings and prior N149 unrelated baseline failures remain open. No gameplay/save/loader-state-machine change, commit or push. Evidence/limits in validation.md and cumulative record.
