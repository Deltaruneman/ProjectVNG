# Feature Specification: Continuous B1/B2 Basement Stage Integration

> Current decision: T087 (2026-11-13) below supersedes the historical B3 checkpoint ban
> and legacy-reset rules. T086 visibility repair remains. Original sprint text is retained
> as history; apply the explicit supersession table rather than inferring design from code.

## Applicability note — audit 2026-11-13

This file retains approved sprint requirements and their history; source behavior is not
silently promoted into design. Current code is branch `feature/playercontrolandmap`, HEAD
`42471e4c`, not the original feature branch named above. The later recorded T071/T075
B2-clear-gated separate-B3 route refines the original sprint-only B3 prohibition for that
follow-up; unsupported old-B3 checkpoint recovery is still unresolved. T084 supersedes
T082's former facing-based quick-tap expectation with camera-center aiming.

See [current implementation](../../docs/project-current-state.md),
[audit validation](../../docs/project-audit-validation.md), and BUG-005–010 in the bug log.
BUG-003/004 were not reproduced in bounded current retests; no fix/closure is asserted.
B2 continuation visibility, navigation, Pelican damage and duplicate HUD fail current
integration checks. B1 clear/parkour persistence, farmable ordinary-enemy SP, Hidden
entrance and boss/exit placement remain explicit design/validation questions, not amended
FRs. No acceptance scenario or task was checked off by this audit.


**Feature Branch**: `basement-split-floors`

**Created**: 2026-11-04

**Status**: Draft updated with final user decisions; Q1-Q4 resolved; runtime acceptance unverified

**Input**: Adapt existing integrated Prototype 1 using Option B: one active B1/parkour/B2
stage with preserved Hidden B1.5 content. B3 is inaccessible this sprint; preserve its separate
scene. Record the Nov 4-7 map scope and coordinated wave dependencies. Documentation only.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Keep one continuous playable basement (Priority: P1)

The player explores B1 and B2 in one active stage, without scene changes on the physical
parkour route. Hidden B1.5 remains preserved content; its entrance is deferred.

**Why this priority**: Stage integration is the foundation for subsequent map work.

**Independent Test**: Godot playtest the available main route with existing player abilities;
record stage identity, loading events, player/camera/HUD counts, registration, and errors.
Full gated-route acceptance also requires the subsequent map tasks and Duy's wave interface.
A fixture or simulated clear may isolate integration checks but cannot prove gameplay wave completion.

**Acceptance Scenarios**:

1. **Given** the continuous stage is active and parkour access is unlocked,
   **When** the player physically travels B1 through parkour to B2,
   **Then** no stage change, reload, or stage re-registration occurs.
2. **Given** the player crosses a playable floor boundary or respawns,
   **When** gameplay settles, **Then** exactly one active Player, CameraRig, HUD, and
   stage registration exist, with correct camera tracking and usable route visibility.
3. **Given** the current Hidden B1.5 room and HiddenGate_B1_5 wall,
   **When** integration is reviewed, **Then** their geometry, collisions, behavior, and
   existing connections remain intact. Necessary reference repairs are documented and
   preserve those properties; no entrance mechanic or wave-clear coupling is introduced.
4. **Given** the main route, **When** the player proceeds toward B2,
   **Then** entering or exiting Hidden B1.5 is not required or tested for sprint acceptance.

### User Story 2 - Activate checkpoints and recover progress (Priority: P1)

The player activates a nearby visible temporary checkpoint by pressing F. Activation shows
an interaction prompt beforehand, changes the marker color, and displays "Checkpoint activated."
Checkpoint progression is forward-only; reaching a floor alone does not activate its checkpoint.

**Why this priority**: Respawn and restart must preserve earned floor progress without
moving the active checkpoint backward.

**Independent Test**: With isolated save fixtures, test B1/B2 activation, prompt and feedback,
forward-only progression, the three death cases below, and application restart. Inspect
checkpoint ownership, stage identity, endpoint, clear/unlock state, and wave-reset outcomes.
Wave outcomes require Duy's coordinated dependency; no runtime result is asserted here.

**Acceptance Scenarios**:

1. **Given** a nearby eligible temporary checkpoint, **When** the player stands near it,
   **Then** an interaction prompt is visible; pressing F activates it, changes its marker
   color, and displays exactly "Checkpoint activated." Proximity or floor arrival alone
   does not activate it. Final art is not required.
2. **Given** B2's checkpoint is active, **When** the player approaches or presses F at B1's
   checkpoint, **Then** B1 cannot replace the active B2 checkpoint. No downgrade is persisted.
3. **Given** B1 is not cleared, **When** the player dies,
   **Then** respawn is at B1 and B1's waves restart.
4. **Given** B1 is cleared and B2's checkpoint has not been activated, **When** the player
   dies in B2, **Then** respawn is at B1, unfinished B2 waves restart, B1 stays cleared,
   and parkour stays unlocked. Reaching B2 has not activated its checkpoint.
5. **Given** B2's checkpoint is active, **When** the player dies,
   **Then** respawn is at B2 and unfinished B2 waves restart; B1 stays cleared and
   parkour stays unlocked. A cleared floor must not be treated as unfinished.
6. **Given** an activated B1 or B2 checkpoint and earned clear/unlock state,
   **When** the application restarts, **Then** the checkpoint, cleared floors, and unlocks
   persist. Unfinished floor waves restart; individual enemy health and partial wave
   progress are not restored or saved this sprint.
7. **Given** a retained B1/B2 checkpoint, **When** activation, death recovery, and saved-game
   continuation are checked, **Then** it belongs to the intended Stage and its unique ID
   and scene reference restore the correct location. With no checkpoint, start at B1's
   default spawn in the continuous stage.
8. **Given** an explicitly identified old test checkpoint referencing standalone B1 or B2,
   **When** the approved narrow compatibility reset is used, **Then** checkpoint progress
   resets to continuous B1's starting point. Preserving the old checkpoint location is
   unnecessary; unrelated save data and valid new-stage checkpoints remain intact.

### User Story 3 - End playable progression safely at B2 (Priority: P1)

The player cannot access B3 this sprint. After B2 clear, a placeholder gate toward B3 opens,
but a safe boundary still prevents leaving the playable area. Separate B3 work is preserved.

**Why this priority**: The sprint must communicate B2 completion without exposing unfinished areas.

**Independent Test**: Before and after a genuine B2-clear event, approach and interact with
the terminal area and attempt to pass the boundary. Verify gate state, safe containment,
and zero B3 loads. Gate opening is a subsequent map task dependent on Duy's completion event.

**Acceptance Scenarios**:

1. **Given** B2 is unfinished, **When** the player approaches the B3-facing gate,
   **Then** the gate remains closed and B3 cannot load.
2. **Given** B2 has been cleared, **When** its completion is received,
   **Then** the placeholder gate opens while the safe boundary prevents traversal beyond
   the playable area. Interacting or repeatedly approaching cannot load B3.
3. **Given** any supported sprint launch, checkpoint recovery, or application restart flow,
   **When** its destination is resolved, **Then** it does not load B3.
4. **Given** integration changes, **When** content is reviewed,
   **Then** integrated B3/GroundExit geometry is absent from the continuous stage,
   and the separate B3 scene and its existing work are preserved for the future.

### User Story 4 - Complete safe parkour with sufficient clearance (Priority: P1; subsequent map work)

The player gains parkour access after B1 clear, can traverse B1/B2 with suitable ceiling
clearance, and can miss a jump and retry without fall damage or newly introduced hazards.

**Why this priority**: These are actual Nov 4-7 map outcomes following the integration foundation.

**Independent Test**: Godot playtest the complete main route, ceiling clearance, intentional
missed jumps, landings, and retries with existing movement. Compare health and hazard behavior
before/after misses. Do not assume a teleport, lethal fall, or new recovery mechanic.

**Acceptance Scenarios**:

1. **Given** B1 is uncleared, **When** the player approaches parkour access,
   **Then** it is locked; once B1 clears, it unlocks and stays unlocked across death and restart.
2. **Given** the approved current abilities, **When** the player traverses the completed
   route, **Then** B1/B2 ceiling geometry provides clearance without requiring changes
   to player movement, combat, colliders, or abilities.
3. **Given** parkour is accessible, **When** the player misses a jump,
   **Then** falling causes no fall damage, lethal fall, or new hazard and the player can
   safely retry. Record the landing and retry route rather than inferring success.

### Edge Cases

- B2 arrival without F activation; B1 interaction after B2 activation; repeated F presses.
- No checkpoint, active B1 checkpoint, and active B2 checkpoint on death and application restart.
- B2 death before checkpoint activation must preserve B1 clear and parkour unlock.
- Restart during unfinished waves versus after floor clear; never restore enemy health or
  partial wave progress, and never restart a cleared floor as though it were unfinished.
- Falling at different parkour segments: health unchanged by the fall and a safe retry route.
- B2-clear gate opens while the independent safe boundary still contains the player.
- Old B3-facing transitions or saved references must not load B3 in sprint gameplay.
- Legacy B1/B2 path/UID references versus valid continuous-stage checkpoints; preserve unrelated data.
- Missing/unknown save references outside the identified legacy set: no new blanket reset policy.
- Nested checkpoints with wrong Stage ownership; duplicate IDs or runtime singleton instances.
- Hidden-area reference repair accidentally changes wall collision, connections, or visibility behavior.
- Pre-existing movement/geometry defects block the route; report them separately from regressions.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Retain B1, parkour, B2, and Hidden B1.5 content in one active continuous stage.
  Physical B1-to-B2 traversal MUST NOT change/reload or re-register the stage. The hidden
  entrance is excluded from traversal acceptance.
- **FR-002**: Preserve Hidden B1.5 and HiddenGate_B1_5 geometry, wall, collisions, behavior,
  and existing connections. Necessary integration reference repairs MAY be made only
  when documented and verified to preserve those properties. No entrance design, opening
  mechanic, always-open wall, or B1-wave-clear linkage is included this week.
- **FR-003**: At stable gameplay and after load/respawn there MUST be exactly one active
  Player, CameraRig, HUD, and stage registration. Verify counts, camera tracking, and route visibility.
- **FR-004**: B3 MUST be inaccessible this sprint. No transition, supported checkpoint
  recovery, or startup flow may load B3. B3 round trips, checkpoint behavior, and entry/return
  endpoints are not acceptance requirements. Keep the separate B3 scene for future work.
- **FR-005**: Remove integrated B3/GroundExit geometry from the B1/B2 stage while preserving
  the separate B3 scene and its existing work. A safe B2 terminal boundary MUST remain.
- **FR-006**: Preserve existing integrated content and scene/resource dependencies except
  necessary, documented integration changes. Later map geometry work has the distinct
  scope below; hidden-area repairs remain limited by FR-002.
- **FR-007**: Establish B1/B2 spawn points and checkpoints with correct Stage ownership,
  unique stage-local IDs, and scene-path/UID compatibility. Activation, death recovery,
  and application restart MUST restore the intended checkpoint location in the continuous
  stage; absent checkpoint progress starts at B1's default spawn.
- **FR-008**: Checkpoint progression MUST be forward-only. An activated higher-floor
  checkpoint cannot be replaced by a lower-floor checkpoint. Reaching a floor alone
  MUST NOT activate its checkpoint. Apply the rule to B1/B2 without enabling future floors.
- **FR-009**: Explicitly identify legacy standalone B1/B2 checkpoint references, including
  supported path/UID representations. Old test saves matching that set MAY reset checkpoint
  progress to continuous B1's starting point; preserving old locations is not required.
  Do not delete/reset unrelated save data or valid new-stage checkpoints. Record and test
  the reset's narrow scope. Other invalid references are not covered by this approval.
- **FR-010**: Introduce no new loading, spawning, or navigation errors. Compare equivalent
  before/after routes; distinguish integration regressions from pre-existing movement or
  geometry defects. Report every acceptance blocker, even if pre-existing.
- **FR-011**: Required verification includes Godot playtests of traversal, collision,
  camera, falling/retrying, respawn, checkpoint interaction, restart, and terminal containment.
  Separate static findings, hypotheses, and runtime-verified behavior. Record checks not
  run, reasons, and limitations; static/headless checks alone do not prove gameplay acceptance.
- **FR-012**: B1 completion MUST unlock parkour and B1 clear/parkour unlock MUST persist
  across death, including B2 death before checkpoint activation, and application restart.
  Wave completion/reset/persistence interfaces require coordination with Duy; this feature
  MUST NOT implement his systems or invent wave counts, composition, or defeat definitions.
- **FR-013**: Player movement, combat, colliders, and abilities MUST remain unchanged in
  this feature; any proposed movement change requires Bao's coordination and approval.
  Geometry/clearance and Double Jump concerns MUST NOT be solved by unauthorized player
  changes. Duy's enemy behavior remains protected.
- **FR-014**: Keep integration as the first feature's foundation. Ceiling repairs, parkour
  completion, and the B2-clear gate are subsequent map work recorded below, not permission
  to implement now. Final checkpoint art, hidden entrance, B2 visual completion, future
  boss work, Garden elevators, future floor travel, and unrelated refactors remain excluded.
  One checkpoint per floor is intended direction; no future-floor work is implied.
- **FR-015**: Before B1 clear, death MUST respawn at B1 and restart B1 waves. Death in B2
  before B2 checkpoint activation MUST respawn at B1 and restart unfinished B2 waves,
  while preserving B1 clear and parkour unlock.
- **FR-016**: Death after B2 checkpoint activation MUST respawn at B2 and restart
  unfinished B2 waves, preserving B1 clear and parkour unlock. Cleared-floor progress
  MUST NOT be discarded by these resets.
- **FR-017**: A checkpoint MUST have a visible temporary marker and an interaction prompt
  when the player stands nearby. Pressing F activates an eligible checkpoint, changes its
  marker color, and displays exactly "Checkpoint activated." Floor arrival or proximity
  without F does not activate it. Lower-floor interaction cannot downgrade progress.
  Final art is deferred; no specific final color or asset is required.
- **FR-018**: Application restart MUST preserve the activated checkpoint, cleared floors,
  and unlocks. Unfinished floor waves restart. Individual enemy health and partial wave
  progress MUST NOT be saved this sprint. This is a coordinated persistence dependency,
  not permission to implement enemy systems.
- **FR-019**: Missed parkour jumps MUST cause no fall damage. Do not introduce fall damage,
  lethal falls, or new hazards. Validate safe landings and retrying with current abilities.
- **FR-020**: As subsequent map work, B2 clear MUST open a placeholder gate toward B3
  while retaining a safe boundary preventing travel beyond the playable area. Gate opening
  depends on Duy's wave-completion interface and MUST NOT trigger any B3 scene load.

### Key Entities *(include if feature involves data)*

- **Active basement stage**: B1/parkour/B2, preserved Hidden content, one player/camera/HUD,
  one registration, and stage-owned B1/B2 checkpoint/spawn identities.
- **Checkpoint progression**: activated floor and unique checkpoint identity, advanced by
  nearby F interaction; lower-floor activation cannot replace higher-floor progress.
- **Persistent floor state**: cleared floors and unlocks, including B1 clear/parkour access;
  retained alongside the checkpoint across application restart.
- **Unfinished wave state**: restarts in the approved death/restart cases; enemy health and
  partial wave progress are not persisted. Wave definitions remain with Duy.
- **B2 terminal gate and safe boundary**: visible completion response plus independent
  containment, with no B3 transition. Separate B3 is a preserved future asset only.
- **Legacy checkpoint reference**: explicitly identified standalone B1/B2 reference eligible
  for the narrow approved checkpoint reset, preserving unrelated data.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: The available B1-to-parkour-to-B2 route has zero stage reloads/changes and
  zero stage re-registrations; stable gameplay has one player, camera, HUD, and registered
  stage. Full route clearance/completion also depends on subsequent map work (FR-001/003).
- **SC-002**: Review finds Hidden geometry/behavior/collisions/connections preserved and
  zero added entrance mechanics or wave-clear links. Every necessary reference repair
  has a documented reason and preservation check; no hidden-entry test is required (FR-002).
- **SC-003**: B1/B2 checkpoint fixtures restore the correct location after death/restart.
  Any approved legacy reset returns only identified legacy checkpoint progress to B1;
  valid new checkpoints and unrelated data remain intact (FR-007/009).
- **SC-004**: B3 is loaded zero times across supported sprint traversal, interactions,
  checkpoint recovery, and restart checks. Boundary attempts cannot leave the playable area;
  the separate B3 scene remains preserved (FR-004/005).
- **SC-005**: Acceptance runs show zero new loading, spawning, or navigation errors.
  Every unrun check and blocking baseline defect is listed; blocked scenarios are never
  reported as passing (FR-010/011).
- **SC-006**: Review accounts for all necessary integration changes and finds zero
  integrated B3/GroundExit geometry or unauthorized player/enemy changes (FR-005/006/013).
- **SC-007**: All three death cases pass: pre-clear B1 returns to B1/restarts B1; B2 without
  activation returns to B1/restarts unfinished B2; activated B2 returns to B2/restarts
  unfinished B2. B1 clear and parkour unlock persist once earned (FR-012/015/016).
- **SC-008**: Every B1/B2 checkpoint presents a nearby prompt, accepts eligible F activation,
  changes marker color, and displays "Checkpoint activated." B2 arrival alone never
  activates it; B1 cannot replace an active B2 checkpoint (FR-008/017).
- **SC-009**: Restart checks preserve every tested activated checkpoint, cleared floor,
  and unlock while restarting unfinished waves without saved enemy health or partial
  wave progress (FR-018). Missing interfaces block these checks, not their documentation.
- **SC-010**: Subsequent map acceptance demonstrates B1/B2 clearance and the completed
  parkour route with current abilities, plus intentional missed jumps and safe retries
  with zero fall damage, lethal falls, or newly introduced hazards (FR-013/019).
- **SC-011**: Subsequent map acceptance shows the B2-facing gate closed before B2 clear
  and open after clear, with the safe boundary effective in both states and zero B3 loads
  (FR-020). Wave-dependent gate opening remains blocked until the interface exists.

## Assumptions

- This is integrated Prototype 1, governed by constitution v1.0.0; final build deadline is
  2026-12-15. The Nov 4-7 map scope is 2026-11-04 through 2026-11-07.
- Option B remains approved for continuous B1/B2 stage integration. Final sprint decisions
  supersede previous B3 access/round-trip and B3 checkpoint acceptance.
- Current player abilities are the traversal baseline. No additional ability or new hazard
  is assumed. Detailed wave counts/composition/defeat definitions are not specified here.
- These are approved requirements, not observed runtime behavior. No gameplay checks ran
  during this documentation update.

## Approved Architecture and Scope Boundaries

Adapt `levels/level_1/basement_full.tscn` as the active B1/parkour/B2 stage, preserving
Hidden B1.5 and HiddenGate_B1_5. Keep `levels/level_1/basement_b3.tscn` separate and preserved,
but inaccessible this sprint. Do not compose fully active standalone stages or enable B3
loads. These are feature decisions, not permanent constitution rules.

### Nov 4-7 map scope and sequencing boundary

| Scope item | Boundary | Dependency and acceptance |
| --- | --- | --- |
| Stage integration | First feature foundation | One active stage; preserve dependencies/Hidden content; exclude integrated B3/GroundExit and B3 loads |
| B1/B2 spawn points and checkpoints | Foundation integration outcome | Correct ownership, IDs, nearby-F feedback, forward-only progress; coordinated save/round interfaces |
| B1/B2 ceiling geometry and clearance | Subsequent map task after foundation | Map geometry repair; current player abilities; Godot clearance playtest; Bao approval for any proposed movement change |
| Parkour completion accessible after B1 clear | Subsequent map task after foundation | Duy's completion/unlock interface; persistent unlock; missed-jump landing and retry validation without fall damage/new hazards |
| B2-clear placeholder gate | Subsequent map task after foundation | Duy's B2-completion interface; open gate while retaining safe boundary; zero B3 loads |

This table records scope and dependency boundaries only; it is not a generated task plan.
Subsequent map outcomes remain required for the Nov 4-7 scope, even when they are outside
this first foundation feature. Foundation completion MUST NOT be claimed as completion of
those map tasks or their wave-dependent acceptance. Final visual polish remains deferred;
that does not defer the parkour completion and safety work listed above.

Lam and Quan coordinate map integration/geometry. Duy owns wave/enemy systems; completion,
reset, and persistence require coordinated interfaces and an identified review boundary.
Bao owns movement/combat/abilities; player movement changes need his coordination and approval.
Team leadership transfers neither owner's work. Shared Stage/checkpoint/save/starting-stage
changes require affected-system impact and reviewer identification before implementation.

One checkpoint per floor is intended direction, limited here to B1/B2. Garden elevators,
future floor travel, boss work, Hidden entrance, and final checkpoint art remain out of scope.
Preserve current modifications, docs, resources, and tracked caches. This update changes
only the spec and requirements checklist on `basement-split-floors`; no gameplay edits,
generators, branch changes, planning, implementation, commits, or pushes are authorized here.

## Evidence and Current Compatibility Findings


Evidence below is static inspection on 2026-11-04, not a runtime audit rerun.
The supplied audit conclusions and constraints are retained; no separate completed audit
report was found in the inspected documentation. No unseen audit result is asserted.

| Source | Static finding | Implication requiring verification |
| --- | --- | --- |
| `basement_full.tscn` | Contains B1/B1_5/B2 and integrated B3/GroundExit; root is named Basement and uses floor visibility script | Remove only excluded integrated content; assess root-name compatibility with Stage-dependent callers |
| `basement_floor_visibility.gd` | Extends Stage; changes visibility, not collision or enemy execution | Hidden floors may still obstruct movement; actual traversal/camera effects remain unverified |
| `levels/stage.gd` | Registers stage; expects Player and CameraRig; resolves spawn IDs among descendants; comments require root name Stage for factory lookup | Verify registration, root-name dependencies, and spawn uniqueness |
| `checkpoint.gd` | Activation requires owner to be a Stage; records owner scene path and ID | Verify B1/B2 ownership; baseline activation does not establish the approved nearby-F interaction |
| `game_manager.gd` | FIRST_STAGE is standalone basement_b1; respawn uses saved stage/ID; startup continuation depends on FIRST_STAGE | Starting-stage, continuation, and checkpoint compatibility require coordinated review |
| `save_system.gd` | Version 1 stores stage/ID/flags; unsupported/invalid files return empty data | Static baseline only; approved legacy checkpoint reset must preserve unrelated data and valid new checkpoints |
| `game_manager.gd` load/register logic | Missing stage clears in-memory checkpoint; existing scene paths are not remapped; missing IDs reach Stage's warning path | Legacy standalone paths can remain loadable but incompatible with Option B; no runtime save behavior verified |
| `basement_b2.tscn`, `basement_b3.tscn` | b2_up targets B3/b3_down; b3_down targets standalone B2/b2_up via UIDs | Historical routing only; B3 loading must be inaccessible this sprint; separate B3 remains preserved |
| `basement_b1.tscn`, `basement_b2.tscn`, `basement_b3.tscn` | Checkpoint IDs b1_start, b2_start, b3_start | B1/B2 identities inform narrow legacy detection; B3 checkpoint acceptance is outside this sprint; actual user save contents not inspected |
| `project.godot` | Main scene UID matches standalone B1 | Verify launch destination alongside manager starting-stage reference |
| B3 Door_b3_exit | No destination configured; marked as unfinished ground exit | Ground-exit completion is outside this feature; report baseline limitation without inventing its destination |
| `tests/basement_full_check.gd`, `basement_walk_test.gd`, `basement_split_check.gd` | Existing checks assume old full/split layouts, including integrated B3 markers | Existing checks are not Option B acceptance evidence; future validation must account for outdated expectations |

`docs/build_progress_1.md` describes historical parkour and wave-trigger progress.
It does not establish finite-wave completion; the current user-supplied finding that finite
waves are absent governs this feature's dependency boundary.

User clarification establishes that HiddenGate_B1_5 is currently a textured wall without
an opening mechanic. This is supplied design/current-state evidence, not a new runtime test.

## User-Approved Clarification Record

- **Q1 resolved — legacy compatibility**: Retain the narrow explicitly identified old
  standalone B1/B2 test-checkpoint reset to continuous B1, without old-location migration,
  unrelated data deletion/reset, or resetting valid new-stage checkpoints (FR-009).
- **Q2 resolved — Hidden scope**: Preserve room/wall/collision/behavior/connections;
  allow necessary documented reference repairs only. Entrance remains deferred (FR-002).
- **Q3 resolved — death and restart state**: B1 clear and parkour unlock persist, including
  B2 death before activation. Apply the three approved death cases; application restart
  preserves activated checkpoint/clears/unlocks and restarts unfinished waves. Do not save
  individual enemy health or partial wave progress this sprint (FR-012/015/016/018).
- **Q4 resolved — activation**: Stand nearby, show prompt, press F, change marker color,
  display "Checkpoint activated." Progress is forward-only; floor arrival is insufficient
  (FR-008/017). Temporary markers suffice; final art remains deferred.
- **Fall safety**: Missing jumps causes no fall damage; no lethal falls or new hazards.
  Falling and retrying require playtests (FR-019).
- **B3 scope superseded**: No B3 access, round trips, or checkpoint acceptance this sprint.
  Preserve separate B3; B2 clear opens a placeholder gate behind a safe boundary with no
  B3 load (FR-004/005/020).
- **Actual map scope**: Foundation integration and B1/B2 spawns/checkpoints precede the
  ceiling/clearance, parkour completion, and wave-dependent B2 gate map tasks above.

## Dependencies, Questions, and Acceptance Blockers

- **D1 — wave completion interfaces**: Finite waves remain absent per the supplied audit.
  Coordinate B1/B2 completion with Duy for parkour unlock and B2 gate opening. Do not invent
  counts/composition/defeat rules or implement his systems. Real completion checks remain
  blocked until the dependency exists; a simulation is not gameplay verification.
- **D2 — clearance and movement coordination**: Ceiling/parkour repairs are subsequent map
  tasks. Potential Double Jump/ceiling effects remain unverified; playtest current abilities
  and coordinate with Bao. Any player movement change requires his prior approval.
- **D3 — runtime validation**: All gameplay acceptance remains unverified. No Godot loading,
  traversal, camera, fall/retry, checkpoint, death, save/restart, or containment checks ran
  in this documentation-only update. Existing defects remain blockers when they prevent acceptance.
- **D4 — reset and persistence interfaces**: Coordinate checkpoint identity, floor clear,
  unlock, unfinished-wave restart, and persistence responsibilities with Duy and the affected
  save/checkpoint reviewers. Approved outcomes are settled; interface support is not verified.
  Do not save enemy health/partial wave progress or choose additional wave rules.
- **D5 — subsequent map acceptance**: Ceiling clearance, completed parkour/retries, and
  B2-clear gate checks need the later map tasks. Track them separately from integration
  failures; completing the foundation does not satisfy SC-010/011.
- **Residual exception policy**: Missing/unknown save references outside explicitly identified
  legacy B1/B2 are not covered by Q1's reset approval. If encountered, record the case for
  an explicit handling decision, preserve unrelated data, and do not allow B3 to load.
  This is an exception boundary, not an unresolved Q1-Q4 gameplay rule.

Q1-Q4 are resolved; no active clarification markers remain. Exact wave definitions stay
with Duy's work, not invented here. Interface availability and runtime evidence remain
completion dependencies. Record each blocker with affected requirement, evidence, owner,
and required verification or decision. Stop before planning or implementation.


## T087 — current user decision: B3 doors and explicit checkpoint

User explicitly authorizes related scene/script implementation, with no commit/push.
This is a recorded design decision; no Quan/Bao/Duy acceptance is implied.

| Historical requirement | Current scope that supersedes it |
| --- | --- |
| US3, FR-004, SC-004 blanket B3 load/checkpoint/recovery prohibition | T071/T075 retain B2-clear-gated separate B3 entry; T087 permits new explicit-F B3 checkpoints and their recovery. Unmarked old B3 saves remain held. |
| FR-020 / SC-011 placeholder-only B3 route with no B3 loads | Actual separate-scene B3 route remains clear-gated; its down door returns to combined B2. No next-map destination is invented. |
| US2 scenario8, FR-009, SC-003 and Q1 narrow legacy checkpoint reset | Current no-silent-reset decision: exact old B1/B2 path/UID + known ID pairs normalize in memory to the same B1/B2 ID, without rewriting disk or losing checkpoint progress. |
| Residual exception policy / T027 / contract treating every B3 checkpoint as unsupported | Only `b3_start` with the new explicit contract and b2_cleared is supported; unmarked, unknown-ID, future-contract or missing-clear B3 data stays unchanged and blocked. |
| T044 integrated B2→B3 floor connector | T086 retains only existing integrated floor endpoints; B3 remains a separate scene. |

### Current acceptance requirements

- **B3-R1 Exit**: retain Door_b3_exit, empty target_stage/target_door, disable transition
  interaction and F prompt. No fallback, empty-path load or door-triggered error.
- **B3-R2 Down**: F returns to `basement_full.tscn` B2 via its dedicated door arrival
  `Door_b2_up/Spawn` (spawn ID `b2_up`), separate from checkpoint. Supported arrival is
  outside the trigger, B2 displays and Player moves, with no loop or checkpoint mutation.
- **B3-R3 Activation**: reuse explicit nearby-F checkpoint detector for Checkpoint_b3;
  prompt, active tint and exact `Checkpoint activated.` feedback only on acceptance.
  Walking past/entering scene does not activate. Current checkpoint repeated F causes
  no save write or feedback replay.
- **B3-R4 Recovery/rank**: B3 new checkpoint rank3; B1/B2 ranks1/2 cannot overwrite it.
  Death/restart restores B3 Spawn even after returning by door to B2; door destination
  remains B2 regardless of active B3 checkpoint. Preserve payload, SP and clear flags.
- **B3-R5 Compatibility**: new v1 JSON saves carry
  `basement_checkpoint_contract="explicit_b3_v1"`, canonical B3 + b3_start and b2_cleared.
  Path/UID aliases accepted for that contract only. No implicit old-B3 migration/reset,
  rank guessing or recovery fallback. Known B1/B2 identities are preserved; unknown pairs
  remain held. Serializer version stays1; no new policy for unsupported file formats.
- **B3-R6 Integration**: keep T086 and B2-clear gate; verify F after Settings, spawn support,
  camera/floor visibility and save preservation in isolated synthetic-data runs. Do not
  alter incoming layout/library/AI/Player/camera or claim independent reviewer agreement.

Executed results and manual limits are appended to tasks/validation and
[project audit validation](../../docs/project-audit-validation.md).

## Milestone 1 — Garden potion brewing (2026-11-25)

Lam approved this slice on `features/BasementandGarden` at `1e410e4`. The main Garden
merchant offers Điều chế Thuốc beside Mua bán. Brew uses the merchant panel, keyboard
focus and close controls. Closing Brew returns control to gameplay. The seed shop
retains its return to dialogue. The sketch merchant keeps its existing menu.

The NPC displays each ingredient's owned and required quantities and the potion reward.
The recipe grants one Bình hồi phục (`healing_potion`) for one harvested Dưa leo and
one harvested Dứa. Seeds cannot pay the cost. Confirming rechecks the same produce
counts exposed by Inventory B → Vật phẩm, updates the farming state and potion stack
together, and submits both in one normal save. Refresh the panel immediately and
reject further confirmation when ingredients are exhausted. The potion uses one
32×32 frame from the great health potion sheet and appears under Tiêu hao.

The existing quick item slot retains the `consumable` save key. Successful use at
partial HP restores full HP, spends one potion and shows the potion icon at the top
right for about one second. At full HP, neither the count nor the indicator changes.
Q and 2 are requested aliases. At the audited HEAD, 2 selects `active_skill_2`.
Lam directed Brew to proceed independently if this conflict exists, so Q remains the
available quick item binding while the alias awaits an input ownership decision.

Integration is limited to Lam's brewing and the existing potion interfaces in the
merchant, catalog, GameManager and HUD. Retain the SaveSystem contract and version,
old potion IDs and quick assignments. This slice does not need edits to Player,
skill input, combat or authored stages. Record isolated Garden and main-route
verification separately. Independent teammate review has not been recorded.


## Milestone 2 — Garden protection and strength potions (2026-11-25)

Lam reports testing Milestone 1 and authorizes this scope. Bao confirmed and authorized
the two combat integrations as reported by the user.

- At Garden, exchange one harvested broccoli and spinach for Bình hộ mệnh, or one
  harvested broccoli and pineapple for Bình cường lực. Both use a 32×32 frame of the
  specified sheet. The three recipes share the existing recheck and combined save.
- B assigns the consumable quick slot. Q spends one potion on successful use. The
  baseline routes 2 to active skill slot 2 and lacks a weapon-switch action. The user
  chose to retain 2 for active skill slot 2. The older G12 potion-alias proposal and
  the initial Milestone 2 weapon-switch request are superseded.
- Hộ mệnh gives a separate shield of ceil(current HP / 2), including at full HP.
  It lasts eight gameplay seconds or until depleted. Existing Ice Shield resolves
  first. After invulnerability and successful parry resolve, the potion shield
  absorbs eligible damage. Only the remainder reaches HP.
- Cường lực doubles ordinary uncharged melee damage once after its existing damage
  calculation, at hit contact. Charged attacks, skills, projectiles and DoT retain
  their existing damage.
- The two effects can coexist with independent icon timers and a separate shield
  gauge. Pause freezes them. Duplicate use returns a reason and keeps the item.
  Death clears effects before respawn. Observe scene change and Continue for Mốc 4.


## Milestone 3 — Garden venom potion (2026-11-25)

Lam approves the Brew, throw, poison damage and HUD scope. The final key decision
keeps 2 for active skill slot 2. Q uses the assigned consumable.

- Brew one Bình độc lan for one harvested cucumber and one spinach. Use the requested
  venom sheet's first 32×32 frame and the existing combined farm/inventory update.
- Sample the active camera's horizontal forward on Q. Use Foxy's facing near
  vertical. Search up to 4 m along continuous reachable support, stay in front of
  a solid obstruction, and reject with no stock change when no landing is valid.
  Each valid launch consumes one. In-flight bottles and active zones can coexist.
- Resolve merging at impact. Refresh a containing accessible same-floor zone to
  eight seconds with its original center, one-meter radius and tick schedule.
  Otherwise create an independent zone. Living enemies in an eligible zone take
  one hit per second through their existing HurtArea3D, including normal defeat,
  EXP and EnemyZone progression. The zone loops the first four strict packed
  rune-trap frames at manifest timing, tinted pale green.
- Foxy gets a single infection with the longest remaining exposure and a stable
  two-second cadence. Persistent exposure does not restart the cadence. A tick
  due exactly at expiration is applied. The effect follows Foxy outside the zone.
  The periodic cost is one HP and uses existing Player.die() if lethal.
- The upper-right badge represents only Foxy's infection. Pause freezes flight,
  zone life, exposure and ticks. Death clears the infection while the old Stage
  lives. Stage-owned zones are removed on reload, so replacement waves do not
  inherit old zones. Checkpoint and wave code remain the existing implementation.

## N116 design — Stage-scoped Arcana blessings
User's 2026-11-30 improvement request confirms all permissions. Six nonstacking blessings reward melee statuses/cooldown recovery/rage and successful parries. Each cleared wave room offers three deterministic unowned choices; one selection per room. Existing flags store choices under the stage path; effects apply only in that stage and survive reload/death. Existing New Game flags reset clears choices. Modal waits for combat/dialogue/menus and supports deferral; a badge reopens it. Shared review boundary: Stage lifecycle, room registration, Player melee/parry hooks, UI pause and world-flag persistence; owners Bao, Lam/Quan and Duy. No independent acceptance claimed.

## N117 design — Linked progression and Gold (2026-12-01)
Supersedes earlier EXP/skill-price/commerce rules in this historical specification. Start with 3 SP and 50 Gold. Each EXP reward point supplies 10 EXP and 5 Gold; level thresholds are 120 + 60*(level-1), with 2 SP per level and overflow retained. Character ranks cost 1 SP. Active skills follow their own element sequentially, earned-SP gates 1/3/5/7 and costs 1/1/2/2. Ultimates require active 2/4, gates 7/11, costs 3/4. Preserve old learned skills and exact recorded respec costs.
Projectile hits prime a same-owner/same-element four-second mark. Melee and damaging area/beam hits consume once for +50% damage rounded up (minimum one), integrated into the existing damage event. Wind restores 16 stamina; Fire burns and restores 8; Ice freezes 0.6s and restores 8; Lightning restores 8 and reduces active cooldowns 0.5s. Per-player resource payout has a 0.3s lock; damage still applies to each marked area target. Wind2/Ice3/Lightning3 also prime the next melee within five seconds. Fire evolution extends its mark to five seconds; Ma Hoa windup becomes 1.2s and pauses with gameplay; Hoa No requires more than one HP and costs one HP. Colored Vietnamese marks, enlarged pixelfx sparks and a combo notice explain activation. Existing slash/ice-shield assets remain unchanged.
Gold pays for inventory trade, seeds (10) and enchantment (20 per target rank). Prices: healing40, protection35, strength35, venom30, sword/axe/spear/dagger80; unequipped nonstarter inventory items sell at one-quarter reference price (unlisted items use reference40). Sell one item from stacks; no equipped/starter sale or sale during thrown-main-weapon state. Economy version2 refunds legacy enchant/seed SP once, including checkpoint state, preserving items and learned skills. Death restores Gold, farm stock and inventory together. Existing saves start with 50 Gold, with no retroactive Gold for previously claimed EXP sources. Trade is an inventory tab, available under its existing modal restrictions, not a new NPC placement.
Shared review boundaries: Bao progression/Player/HitArea/UI, Lam/Quan farm/trade and checkpoint inventory, Duy existing status receivers. User authorization carries forward; independent reviewer acceptance and full campaign balance remain pending.

## N118 design — Arcana inscriptions in the skill book (2026-12-01)
Supersedes N116 unlimited nonstacking blessings and standalone reward modal. Enter through the seal tab in the existing skill book; a pending indicator appears on that tab. Arcana opening includes two repeated page turns and uses violet book art/cards, while normal skill pages retain their own palette. Left folio shows three numbered inscribed lines; right folio offers three currently unowned effects from each cleared room. Select an effect, select a destination line, then explicitly confirm inscription or overwrite. Only the three active inscriptions contribute effects. Room claim history is retained independently, so replacement never regrants a consumed room reward. A replaced effect can be offered again by a later room. No currency cost.
Store active slots in the stage-scoped :slots flag alongside the original room-claim dictionary. Legacy saves without slots retain the first three unique valid effects as active and preserve all previous room claims. Slots persist through death/load under the existing stage-scoped blessing policy. The book can be reopened to inspect existing lines even with no pending rewards. Leaving without confirmation keeps the room reward pending. Combat/dialogue/transition restrictions apply to inscription; modal pause belongs to the book. Remove the floating Arcana button and large combo damage toast, retain compact room/proc notices. Lift combo mark and slow-clock icon above the sprite-relative health bar anchor, with horizontal separation. Existing body-status FX and slash/ice-shield assets remain.

## N124–N128 — Mentor review/mobile reference design (2026-12-01)
User asks to improve fighting enemies using sources, then specifically requests mouse/automatic melee targeting, applying mentor feedback, reusing current assets for Soul Knight-like mobile play, and a reusable SKILL.md. Supplied99.53s gameplay video sampled at12 timestamps supports left-stick/right-attack, hold-to-repeat and room cover direction. It does not define new campaign rules or authorize importing outside art.
Normal attacks commit pointer aim with25-degree nearby assistance on PC; mobile/controller automatically choose a living visible nearby same-floor enemy, scoring distance/alignment and excluding world-obstructed targets, including behind if needed. One target/contact per swing; local damage-confirmed45ms light/65ms heavy/final weapon hold, cancellable by dash; no global time scale. Existing charge damage/stamina and half-second final attack cooldown retained. Touch ATK holds repeat short normal pulses, separate CHARGE retains charge; PC unchanged.
Farm has3 deterministic2s rounds instead of90s growth: any completion grants1 produce;3 successes grant2. Each attempt saves with existing garden_farm_v1 data; leaving resumes unfinished rounds without paying again; old planted entries immediately yield their original1 produce. Seed price10Gold, recipes, checkpoint rollback remain.
B1 retains introductory enemies and gains2 crate covers in its first combat room. Each B2 room gains2 covers; B2 introduces existing projectile Wizard1 and close-range Wizard2 while wave totals and boss identities/room flags remain. Existing floor name prefix configuration corrected for pathfinding; Skeleton/Arcane approach follows the graph around line-of-sight blockers. No map/library generator or new bitmap assets.
These are implemented tuning choices under user authorization. Natural campaign balance, actual phone export and independent owner review are separate from controlled fixture evidence.

### N128 Web delivery refinement
Phone-only controls also apply to Web: native mobile or web_android/web_ios flags show the panel; desktop browsers and touchscreen laptops keep keyboard/mouse. Import existing joystick Texture2D resources through Godot rather than raw PNG reads. Layout places movement left, dominant attack/dash/jump/parry right, skills in two rows and context buttons above the desktop status bar. Current Blox Fruits Modern Controls public search/showcase metadata supplied a grouping reference; exact current screen was not independently reproduced. Actual device ergonomics remain user/playtester acceptance.


## N130 — Held melee and combat feedback (2026-12-01)
Latest explicit user request supersedes earlier hold-to-charge/independent touch charge rules: press starts an ordinary swing immediately; hold chains ordinary attacks on PC and touch, with existing weapon tempo, swing contact filtering, movement/dash cancellation and combo-end cooldown retained. No attack charge or attack stamina spend remains in the melee state. Mobile keeps center auto targeting and drag direction, and removes the CHARGE button (17 actions).
Combat presentation reuses bundled pixelfx: one short contact spark per damage-confirmed swing, larger on a finisher; enemy zero-health transition produces one fast poof while preserving authored death/loot/wave lifecycle. Camera receives small translation-only impulses, capped at0.18 world units/0.3s with exported0..1 intensity; pause/dialogue/menu/snap clears them. Gameplay melee/skill/throw aim uses the unshaken ray origin. Scope/review: Bao combat/input/camera/FX and Duy common enemy health callback under existing user-reported N116/N117 authorization; no new independent reviewer agreement. No balance/progression/encounter/map/save schema changes.


## N131 — Visible slash tied to melee range (2026-12-01)
User explicitly requests slash feedback that communicates the hitbox range. Add a purely cosmetic per-Player range helper under the existing melee CollisionShape3D: its X/Z dimensions, equipment width/reach, reach enchant, facing and movement inherit the real box. Reuse existing pixelfx melee/sword-slash art on a depth-tested plane near the top of the hit volume, with a subtle matching footprint at the box bottom; the upper plane keeps north-facing cuts readable above the Player billboard. Low wind-up/fade preview, full brightness only in the existing active window, freeze with the attack timeline and immediate exit/dash cleanup. Keep existing authored slash, contact damage/timing/dedup, hold-repeat and saves unchanged. Bao-owned presentation; no new shared-owner change or independent acceptance claimed.


## N132 — Corrected horizontal sword-sweep design (2026-12-01)
Latest user clarification supersedes N131 ground footprint/rectangle/two-plane design. Use one animated sword crescent lying flat in local X/Z, its one mesh sized/transformed by the actual melee BoxShape3D and placed near the top of that hit volume for top-down readability. Remove the ground rim/fill and duplicate old camera-facing normal attack slash dispatch. Reuse unchanged bundled sword-slash art; crop its transparent frame padding only in UVs so the moving blade fills more of the real attack range. Preserve direction per strike, width/reach/enchant inheritance, actual active timing, hold repeat, damage/contacts and non-melee effects. Bao-owned presentation, no new cross-owner changes/sign-off.


## N133 — Arcana exits use matching page-turn direction (2026-12-01)
Explicit user request: leaving Ấn/Arcana for personal skills (character tab) must use the same turn animation as leaving Ấn for elemental skills (weapon tab). Both use the existing RIGHT sheet and five-leaf cadence; preserve every other tab route, pause ownership, final page content and normal book tint. Bao-owned one-branch presentation fix; no new reviewer acceptance claimed.


## N134 — Low, full-width elemental sword sweep (2026-12-01)
Latest user request supersedes N132 elevated placement: single horizontal sweep now follows the actual box bottom+0.025 (authored Player ~0.075 world units above foot level). Keep the mesh X/Z extents inherited exactly from actual hitbox/equipment/reach enchant. UV crop follows measured visible-blade rows per source frame to remove transparent width padding; no extra world-space oversizing or collision change. Recolor the source body by equipped weapon resonance: Wind mint62eacb, Fire orange/redff6b32, Ice blue75cfff, Lightning yellowffe04a, neutral palec7e7ff, retaining a white core. Source bitmap/JSON unchanged, no footprint/fill/border/second slash. Preserve normal depth/actor/terrain occlusion, animation timing/hold/cancel and gameplay. Bao-owned reversible presentation; no new reviewer sign-off.


## N135 — Garden merchant owns buying and selling (2026-12-01)
Latest user request removes item trade from the backpack. Reuse the existing Garden mushroom/seed NPC with a Garden-only item-trade dialogue choice; preserve seed and brew choices and their order. Merchant panel reuses GameManager prices and atomic buy/sell/checkpoint/save guards, protects equipped/starter items and shows a fixed merchant/Gold header above scrolling rows. Close/back returns control or NPC dialogue safely. Backpack retains equipment/consumables/farm pages and rejects its obsolete trade entry. No economy price or save-schema change. Bao UI and Lam Garden integration under prior recorded N116/N117 user authorization; no new independent sign-off.

## N136 — Tâm Bão Lightning DOT for2 seconds (2026-12-01)
User explicitly changes ultimate_lightning_1 to sustained nearby Lightning damage. Preserve7m radius,2.5m height band,20s cooldown/rage requirement and total scaled4x-attack damage budget, split over8 fractional hits at0,.25,...1.75s with active lifetime2s. Re-evaluate current Player position and living visible targets each tick; entering/leaving range changes eligibility. First contact consumes any existing combo/freeze/heal only once per target; DOT cannot refill its own rage. Pause freezes game-time duration, death/dialogue/removal stop further damage and overlapping casts are rejected. Narrow Enemy periodic-hit API uses actual HurtArea/death/EXP callbacks through existing DOT hurt-frame bypass. Existing Lightning effects/status/presentation reused; presentation and skill description now2s. Bao combat plus Duy shared delivery boundary under recorded prior authorization; no independent acceptance.

## N137 — Chosen-element ordinary attack traits (2026-12-01)
Normal attacks inherit the element chosen in the skill tree (GameManager.weapon_form), distinct from fixed weapon resonance. Fire: existing0.5HP burn over1s, refresh without stacking. Ice:50% slow1s. Lightning: true0.2s stun pausing enemy physics AI/current animation, then restore previous processing/playback. Wind:1.25x normal swing tempo and attack recovery rate (0.5s combo-end recovery ->0.4s). Neutral selection has no passive. Snapshot selection per strike; selected palette overrides normal slash tint after choosing, with equipment tint only as unchosen visual fallback. Apply once per actually damaged living target per swing; misses, rejected/duplicate contacts and skill/ultimate callers do not gain normal-hit traits. No hitbox/base-damage/stamina/range change. Existing status art reused and skill-book text explains traits. Slow lifetime is one refreshed game-time state restoring base speed once, fixing the observed old coroutine expiry/restoration defect; pause freezes it. Bao combat/UI and Duy shared status boundary under existing authorization; tuning is reversible and natural campaign/device balance remains unaccepted.

## N140–N145 requested gameplay revision (2026-12-01)
This revision supersedes earlier immediate-tending and EXP-to-Gold rules.
- Planting consumes one seed, closes interaction and grows over90s using saved planted_at. Growth art follows age. Only mature harvest opens three timing rounds; misses/timeouts still yield1 produce, all successes yield2. Cancellation/reload retain completed rounds. Previous active-tending version1 records retain progress and are ready to finish harvesting; unversioned timestamp crops retain normal age rules.
- Necromancer receiving-damage capsule radius0.75/height3.0/centerY1.5; movement capsule remains radius0.35/height1.2.
- Garden item trade has fixed Mua and Bán subtabs with one list visible, starting on Mua. Hidden-tab or closed callbacks cannot transact. Existing authoritative costs, equipment protection, checkpoint guards and atomic Gold/inventory persistence apply.
- Gold income comes from sales. Enemy/chest EXP no longer awards Gold. Existing starting50 Gold and saved balances remain; chest items/EXP, unique claims, levels/SP remain.
- Enemy launch speed multiplier1.4 composes with current Stage projectile scaling; player magic/offhand outgoing14->19.6, return18->25.2 and explicit offhand throw18->25.2. Pelican bombs start descent at3.0*enemy scale, replacing drop-from-rest. Ranges/damage unchanged.
- Active ordinary melee can destroy Skeleton, Barrel and Pelican hostile projectile bodies. Destruction is idempotent and immediately disarms their damage area. Reflected projectiles are preserved; inactive/cancelled ordinary swings and other skill hitboxes do not gain this behavior.


## N160 — Live five-minute cycle and integrated layouts (2026-12-02)
User confirms all required authority; user-reported coordination, not independently obtained named-peer acceptance. User rejects per-floor filters and requests live gameplay transitions with one full5minute day/night cycle. This supersedes proposed two-room scheduling.
-300active-game seconds:150Day+150Night, default Day on old/new saves. Menus, dialogue, loading and death suspend clock. No offline or room-clear advancement. Existing world flags save elapsed every15active seconds/on boundaries/native saves and retain it across checkpoint inventory rollback.
-Shared natural illumination/sky blends over6seconds on all floors. Original materials retained; local cloth/relic colors are object details. No global floor shader/tint or N158 HUD reskin in main gameplay.
-Room entry snapshots combat profile including later waves while world clock/light continue. Chest eligibility records first entry separately so waiting/re-entering cannot reroll herb. Room clear only tracks unique progress.
-Night Knight speed/dash1.20x, recovery1.15x; Mage interval1.25x; existing wizard_2 heavy speed1.25x/interval.90x/maxHP.75x. Cache base once, preserve slows, never heal phase changes; bosses retain native patterns. There is no Tank scene.
-One Moon herb from first-entry-night chest via existing claim/pickup/checkpoint rules. Sell10Gold or atomically brew1herb+1harvested pineapple into2existing healing potions. Garden bed waits next phase without healing, loot reset or crop timestamp advancement.
-Fixed B1crypt/B2archive/B3ritual layouts integrate through normal menu entry. Preserve geometry/gameplay anchors/story/finite waves; native uppercaseFloor_ compatibility/derived cover footprints. No map/library generator/random routes/reward branches.
Controlled native verification is scoped in validation.md; natural fullcampaign balance/physical devices/Web/performance/independent acceptance remain unverified.


## N162 — Open B2 floor and generated status glyphs (2026-12-02)
User requests removing B2 benches and integrating generated icon set. Bench-like long ShelfWest/East islands removed from shared archivechamber in all3B2rooms, with colliders/derivedblockers; other archiveprops/campaignanchors unchanged. All11N161images bind to native4combo marks/3skillbuffs/2potionbuffs/healingfeedback/poisondebuff. Keep existing timers/labels/ownership/consume/reward/expiry mechanics and slash/ice-shieldworldVFX. OriginalPNG retained; importedtexture128px cap. No neweffect,save or day/night rules. Current user authorization and controlled verification recorded in tasks/validation; no independent acceptance assumed.


## N163 — Armor and original-derived weapon evolution (2026-12-02)
User requests generated armor plus two upgrades of existing active weapons, excluding Kiếm cũ; then explicitly requires original-art references. User selects reversible character-derived0/1/2tiers and+1/+2damage; requests armor art and secondary stats, e.g.+1/+3HP.
- Current chosen-element learned ultimate count is the tier, independent of selected ultimate. Apply to sword/axe/spear/dagger, existing stored/equipped and future acquisitions. No change to tempo, hitbox/reach/width/crit; tier damage is total+1/+2 versus base, never cumulative+3. Respec follows current unlocks; buying ultimate slot2 first counts as one learned ultimate.
- Base canonical item IDs/UIDs/enchant/count remain unchanged; derive inventory tier from skill state, not a saved mutation or duplicate grant. Existing save/checkpoint pipeline restores skills and matching derived equipment. Floor-weapon art updates with tier changes while existing flight damage snapshot remains native. Kiếm cũ art/stats/unlimited-enchant semantics retained. Retired offhands remain retired.
- Light armor+1maxHP/.5m/s, existing guardian armor ID+2maxHP/.25s skill cooldown reduction, heavyarmor+3maxHP. Garden prices60/80/100Gold; native chestpool eligible. No heal-on-equip/bonus stacking. Generated inventory/shop/drop armor art; Foxy body animation sheets unchanged.
- Three armor images generated; eight weapon images generated using exact original atlas cells for first evolution and original+first evolution for second. Generic earlier weapon drafts superseded. SourceRGBA images retained; imported cap128px and normalized held/floor weapon world scale. Short tile names and full detail names, visible armor shop stats and ultimate evolution explanation.
Controlled runtime evidence/legacy fixture failures and unverified natural balance/device/Web/independent-review limits in tasks/validation. Prior user coordination authority applies; no independent named-peer approval assumed.

## N164 — Trade NPCs in regular basement gameplay (2026-12-02)
Preserve integrated N163 armor and original-derived evolution. One trade-only mushroom NPC near entry/checkpoint in each actual B1/B2/B3; F opens existing Buy/Sell directly, Escape closes once. Native stock/prices/current-tier art, Gold/inventory save and protected equipment rules. No crop/crafting/brewing service, new loot/economy rules or solid NPC collider. Refuse/close during active combat/death/pause/other conversation/loading/outofrange, including stale transaction callbacks. Existing clock pauses while shopping and resumes afterward. Final authored positions B1(18,1,10), B2(-5,1,13), B3(23,1,-7); geometry/anchors unchanged. Native scoped validation in evidence README, no full campaign/device/Web acceptance inferred.

## N165 — Mushroom frontal view and mini-boss dialogue portraits (2026-12-02)
Shared merchant uses original frontal mushroom frame0 and frontal dialogue atlas cell(8,8,32,36); preserve moving mushroom enemy animations. Add default normal portraits to Undead Executioner/Necromancer from native original sprite crops; Executioner-only inherited portrait scene lifts dark shadow details for black textbox. Original source PNGs, dialogue text/timeline/AI/combat/spawn/control and global layout retained. This uses existing sprite art; no new generated busts. User's previous allrequired coordination authority applies; no independent teammate aesthetic approval. Native actual Garden conversation and actual final-wave intros plus trade/boss regressions verified within documented limits.

## N166 — Remove pictured bench-like objects in every basement (2026-12-02)
User screenshot and follow-up require the same long brown shelf/bench assemblies removed across all basements. Production B2 already cleaned inN162; old independent preview archive still instantiated6assemblies across3rooms. Replace preview archive with inherited production archive so visuals/collisions stay synchronized. Audit actualB1/B2/B3, legacybasement_b3 and allpreviewfloorlayouts for target shelves.gltf model; retain unrelated beds/stools/desk/chairs and Castle outsidebasementscope. No production gameplay/geometry/anchor/equipment/day-night/NPC or mesh-library change. Nativebefore/after physical traversal plus unchangedlayoutAI/respawn regression; detailedscope/limits in validation.

## N167 — B1 merchant removed by user instruction (2026-12-02)
Supersedes N164/N165 merchant placement only for B1: actualbasement_1 has no FloorMerchant. B2/B3/Garden merchants and normal trade/equipment/day-night behavior remain. Remove only B1instance/unusedresource, keep other NPCs/geometry/anchors unchanged. Existingfixtures assert normalNewGame B1absence and full B2/B3 native trade regression.

## N168 — Eight generated sun/moon keyframes replace day/night textboard (2026-12-02)
User explicitly requests multipleassets, eight separate transparent PNGs delivered. Replace persistentDayNightBadgePanel/Label with smallDayNightIndicator besideHP/rage, responsive fallback on narrowviews. Eightoriginalframeimages interpolateinbothdirections over6active seconds atphasechanges; repeat/reversefromcurrentblend, pausewithsameworldclockgate, immediatecorrectphaseendpoint onload. Keep300active-second cycle150day+150night/lightpalette/encounterentrylock/save/reward rules. Phase/countdown/help stayhovertooltiponly; no permanentoldboard. Imagesretainedraw1254RGBA, engineimport128, properalpha blending/no sourceimagepostprocessing. Priorallrequiredcoordinationauthority applies; no independentaestheticacceptance. AcurrentB3resave duringwork droppedFloor_ override; preserveallnewB3scene bytes andaddFloor_ tosharedGridPathfinderdefault alongsidefloor_/stair_ torestore intendednativeMVPnavigation. Nativeevidence/limits in validation.


## N210–N214 current mentor follow-up — session 2026-12-04–05 ICT

User explicitly authorizes implementation through fog of war and chooses two usable equipped active spells plus one selected ultimate on Z/X/C. This supersedes four simultaneously accessible active slots and voluntary Player jumping. The owned spell catalog and SP/unlock/evolution rules remain; an unlocked spell can be equipped into either slot through the book. Equipping an already-equipped spell swaps slots. Exact prior R ultimate default migrates to C; customized active bindings remain supported. Jump/action3/action4 have no default events or touch/settings controls; Player cast selection has only two slots.

Keep the numeric JUMP tutorial ID reserved for old saves and skip it to MELEE on advance/restore; later lesson IDs and DONE bypass keep their meanings. Seven basic lessons precede the same finite sample wave/checkpoint/gate flow. Loadout uses existing flags keyed by weapon form, sanitizing unavailable/duplicate IDs on read without deleting learned spells or awarding SP.

Main-route HUD reads native room clears and current wave/remaining actors. A compact collapsible portrait assistant reuses that context and provides conservative telegraph/dodge/recovery hints before nearby visible bosses; it never adds elemental weaknesses, a companion AI, pause ownership, or new quest completion conditions.

Basement1–3 use persistent exploration shroud: native floor-cell overlays plus render-layer suppression for undiscovered content, with a15m local reveal and collision-layer1 line of sight. Room entry/approach through a clear sightline reveals its encounter before combat. Native processing/collision/spawn/gate/reward logic stays active. Existing authored hidden-parent visibility remains authoritative. Explored cells use existing flags per scene, reattach after a live flags reload, and persist via normal saves/periodic dirty saves. Boss presentation synchronously reveals its actor region before pausing to avoid invisible showcases. This is persistent exploration, not a dynamic enemy-visibility/stealth system.

Basement1–3 Wall GridMaps use opaque1.05m-high visual copies while retaining original tall collision; other stages retain existing wall behavior. B1 pilot explicitly moves southern wall cells x20–23,z22 toz23 and adds four supporting floor cells; widths/physics verified locally. No generator or MeshLibrary edits. General map/corridor redesign outside this pilot is not included.

B1 Room2 actual room_1_waves.tres final wave retains six actors and gains an existing Solar caster role by replacing one of two Skeleton Mages:4Warriors+1Mage+1Solar. Earlier waves unchanged. Magical Skeleton Mage/arcane paths use the inspected MIT pixelfx soul-rise; other deaths retain poof. New art is the selectively generated assistant portrait; no global art replacement or enemy animation overwrite.

Owners/review boundaries: Bao input/loadout/HUD/book/camera; Lam/Quan map-local tutorial/progress/fog and Stage mounting; Duy boss presentation reveal and existing-role encounter/death presentation. User directly authorized scope; independent named owner/mentor agreement is not recorded. See tasks/validation and docs/validation/mentor-improvements for actual results and limitations.

## N215–N220 current follow-up — 2026-12-05 (supersedes prior presentation choices)

User clarification supersedes opaque1.05m wall copies: Basement1–3 visual walls are now capped at3m while original collision remains unchanged. Structural walls bordering discovered floor remain visible through fog even when their own collider blocks an origin ray. Those wall copies reuse the original camera occlusion fade/restore predicate and alpha. Distant unknown props/enemies remain hidden; no extra walkable floor, generated maps or collision edits in this follow-up.

The manual Inscription/Ấn book tab is removed. Only completion of the authored main final-floor boss/required rooms queues a new inscription reward (B1/B2/B3, CastleF1 and CastleF2). CastleB2 contains elite rooms but no authored final boss: no invented reward there; optional annex bosses do not grant a main-floor choice. Legacy saved claims/effects remain. Safe completion plays existing awakening VFX, then opens and turns the book automatically into a three-card selector. User accepted the card-selection direction before new generated art; no later aesthetic acceptance inferred. Selected large icon cards, explicit confirmation, next free slot assignment, explicit replacement when three occupied slots, Escape defer and T resume. Deterministic offers, stage-local maximum3, perk effects, SP/save/claim IDs remain.

Generated original art: six-emblem transparent2x3 atlas and opaque nine-slice card frame in assets/ui/inscriptions, unchanged originals with full built-in imagegen prompts/provenance. No Soul Knight artwork copied. Horizontal three cards on landscape/square, stacked cards on portrait. Text/icons/focus/confirm remain real controls. Ordinary weapon/character pages restore their original parents and functionality after closing rewards.

Archivist is an animated world-space flying book using existing Craftpix open/page-turn sheets, with no combat collision, target or companion AI. Tutorial uses existing BasementStory.play_event and the existing boss/NPC Dialogic style, start_talk, Stage/camera disable, manual advance and restoration. Each distinct lesson speaks once; F can repeat outside the checkpoint interaction lesson. Dynamic instructions keep remapped inputs and result-based progress. Intro practice dialogue now speaks as the book. The temporary separate ambient Dialogic layout was removed after user clarification; no addon/global style/input changes remain. Real conversations await input. Brief non-tutorial tactical hints retain a three-second display; distance/hit-count changes do not restart a lesson. Boss showcases synchronously hide guide and reveal actors.

Ownership: Bao UI/camera/tutorial book; Lam/Quan scene-local fog/story flags; Duy existing boss completion/presentation interface. Direct user scope authorization only; independent owner/mentor/art acceptance remains unrecorded.

## N222–N223 follow-up — 2026-12-05
Room initialization/entry/completion ignores null or freed optional RoomGate slots and updates every valid gate with unchanged animation/collision/save semantics. Remove actual stray-character parse fault and B2Room2empty NodePath; keep its removed Branch node absent.
Show authored floor beneath actual shown structural walls, including when wall fades over Player. Derived footprint only removes floor shroud: never discovers occupied cell, reveals props/enemies there or propagates exploration. Respect actual wall parent visibility. Mask rebuilds from current visible walls, not saved. No source GridMap/floor geometry, collision, wall-height/fade or save-schema change.

## N224–N227 current visual/encounter follow-up — 2026-12-05
User supersedes high fading Basement walls: Basement1–3 use1.2m persistent visual walls with camera opacity fade disabled; original solid collision and source geometry retained. Floor support fog mask remains. Other-stage camera defaults unchanged.
Fog traverses internal child nodes so imported DecorProp art is actually concealed before discovery. Wall torch bracket art/light/flame reads a visibility point on the walkable side of its wall; hidden-parent state remains authoritative.
Thirty-three authored mounted torches (15/12/6) are placed flush on nearest exposed actual wall faces facing supporting room floor. Model fits1.2m height; flame/light at model front; collision/path geometry/resources unchanged. Castle uses different existing torch setup, not edited.
User confirms Grand Solar/Lunar as affected. Basement B2 native regular config now uses ordinary EvilWizard1/2 instead, same wave counts, roles and timings. All Grand variants remain in Castle. Only confirmed two Grand libraries change:24attack/cast Rect2 and offset keys, no image edits, impact/method/time changes or idle/hurt/death changes. Source sheets have overlapping silhouettes at even-grid boundaries; crop excludes neighboring major pose pixels at native alpha-scissor threshold, retains at least98.23%own pose and original foot Y. X is centered for both Sprite3D flip directions. Preserve pre-existing dirty GrandWarrior/Mage libraries.

### N229 — Current-area visibility direction (2026-12-05)
Supersedes N214 persistent15m visibility: Basement1–3 show only the player's current authored room/corridor component, split at walls and doorway thresholds (including opened gates and breakable secret walls). Leaving a region conceals it again, revisiting reveals it again. History stays backward-compatible metadata, not authority to render. Include actual internal decoration, torches/light cull, moving enemies/projectiles and offscreen indicators; keep low opaque boundary walls and their supporting footprint but do not expose neighboring walkable floor. Keep local route direction triangle; goal ring follows region. Existing boss showcase may temporarily focus its own region, must release on finish/abort. Preserve all map/collision/nav/room/save IDs and authored hidden-parent behavior. No generator or global renderer change. Dedicated current-region native validation supersedes old radial/permanent-reveal expectations.

### N230 — Entered-region vision is permanent (2026-12-05; user clarification)
Supersede N229 re-conceal-on-exit: Player entering a room/corridor permanently reveals that whole area, stored by stage-local stable floor-cell seeds; leaving/reloading retains revealed areas. Unentered regions stay hidden and cannot be unlocked by legacy radial history or cinematic focus. Render structural walls only on exact authored cell ownership of revealed floor faces (cardinal first; pure outer corners may use diagonal ownership); no nearest-region fallback or broad bounds grow. Support floor reveal limited to exact wall tile, preserving low opaque border without unknown corridor wall arms. Existing unrelated map/physics/nav/save IDs remain unchanged; additive room_vision_v1 flag does not reinterpret legacy radial cells as proof of entering a region.

## Current elemental tree and readable skill stats — 2026-12-10
Direct user instructions supersede previous six-spell, slot-swapping and ultimate-count evolution rules (including N163/N211). Each element exposes only active slots1/2 plus final ultimate slot2: Wind Phi Dao Gió/Phong Bộc/Trăng Tối; Fire Hỏa Cầu/Ma Hỏa/Hỏa Thần Giáng Lâm; Ice Băng Cầu/Hầm Mộ Băng Giá/Kỷ Băng Hà; Lightning Lôi Cầu/Xích Lôi/Thiên Lôi. Keep original retained purchase costs: form1SP, Z1SP, X1SP, C4SP. Sequential form→Z→X→C, no character-level gate. Learning auto-equips fixed Z/X/C; no slot picker, swap or separate ultimate selection step. No side evolution purchase nodes. Character tree remains, with wording clarified for actual Z/X scaling.
Choosing an element immediately gives appearance tier2/internal weapon tier1; learning its final ultimate gives appearance tier3/internal weapon tier2. Existing weapon-tier +1/+2 damage/art rules follow those new milestones. Respec returns neutral and exact recorded SP. Legacy normal saves and checkpoint snapshots refund removed active3/4, ultimate1 and side-evolution spending once per restored state, preserve retained skills/stat ranks/other save fields, and normalize fixed loadout/selected ultimate. No save-schema change. Exact display name: The Unknown, including menu, revive, minimap, loading, item text and dialogue; legacy internal resource paths and foxy speaker IDs remain dependency-compatible. Historical records are superseded without rewriting their prior evidence.
Descriptions use simple Vietnamese action/stat lines, showing current pre-combo damage plus exact scaling formula, range, status duration, current cooldown, HP/rage costs and short combo note. Projectile Z includes ATK + character elemental rank + character thrown-skill rank + flat elemental bonus; damaging X doubles ATK + character elemental rank + flat bonus. Wind X buffs ATK+1/speed+2m/s for5s. Wind ultimate pulses use ATK + flat bonus, Fire ultimate4×ATK + flat bonus, Ice/Lightning ultimates2×ATK + flat bonus; ultimates do not include character elemental/thrown-skill ranks. Reuse Player damage/cooldown/status APIs for current values; do not change combat balance. Describe global Ice/Lightning hit scope as same-floor targets, not an invented18m damage radius. Stats remain in existing scroll with action pinned; current numbers reflect book build/open, not an independent live damage simulator.

### Skill-only copy refinement — 2026-12-10
Latest user clarification supersedes the short combo note requirement above. Skill descriptions contain direct skill effects and the previously requested scaling/stats only. Omit combo/mark explanations and auto-equip/tier instructions from skill detail prose; retain numeric damage/formula, range/status/duration/cooldown and HP/rage costs. Combat mechanics and progression rules remain unchanged.


## Combat stat scale — 2026-12-10
User confirms fresh Player100HP, other health/damage/recovery quantities x10; show actual damage over enemy/Player on dealt/received hits. Use normalized existing combat/save units with a shared x10 display converter and native Player base10. No scaling of time, movement, ranges, percentages, rage or stamina. Preserve existing saves and emit no damage number for blocked hits.
