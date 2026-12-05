# Implementation Plan: Continuous B1/B2 Basement Stage Integration

## Current applicability — audit 2026-11-13

The plan above/below is the preserved Nov 4 sprint snapshot, not current implementation
status. An installed Godot 4.7.2 build was found and executed; many formerly proposed
APIs and tests now exist. T071/T075 record the later gated separate-B3 route. The current
map uses nested Floor/Wall/Ceiling GridMaps and replacement asset libraries; the current
Player has orbit/aim controls and shared settings. See [system map](../../docs/project-current-state.md)
and [executed audit](../../docs/project-audit-validation.md) for exact baseline and results.

No implementation plan is executed by this audit. Proposed first repair group is
BUG-005/006 in `levels/level_1/basement_full.tscn` and
`levels/level_1/basement_floor_visibility.gd`, with GridPathfinder contract review only
if scene wiring/library naming cannot resolve zero navigation points. Lam/Quan and Duy
integration reviews remain required; no authorization or teammate approval is inferred.


**Branch**: `basement-split-floors` | **Date**: 2026-11-04 | **Spec**: [spec.md](spec.md)

**Input**: Approved specification and constitution v1.0.0.
**Status**: Documentation complete; implementation/runtime checks not run. Old B3-save recovery is blocked.

## Summary

Adapt the existing integrated `basement_full.tscn`, retaining B1/B2/parkour/Hidden in one
active stage and removing integrated B3/GroundExit. Preserve separate B3 unchanged and
inaccessible. Then establish B1/B2 spawns and nearby-F checkpoints. Ceiling clearance,
parkour completion, and the B2-clear gate are subsequent map work, not a reason to expand
this foundation into a player, enemy, or save-system rewrite.

Nov 4-7 sequencing below is conditional on reviews/interfaces; final build deadline is
2026-12-15. Q1-Q4 remain approved. See research for static evidence and contracts for proposed interfaces.

## Technical Context

**Language/Version**: GDScript; project declares Godot 4.7/GL Compatibility. Installed build
not verified; `Get-Command godot*` found no executable. README version is not runtime evidence.
**Primary Dependencies**: Existing Stage, GameManager, SaveSystem, GridPathfinder,
InteractiveArea3D, player/CameraRig, optional Dialogic, current mesh libraries.
**Storage**: Existing version-1 `user://save.json` dictionary: stage/checkpoint/flags.
**Testing**: Focused structural/fixture checks plus mandatory Godot playtests. Existing full/split
scripts assume old layouts. No Godot tests ran here.
**Target Platform**: Existing Windows development project; no new shipping-platform decision.
**Project Type**: Integrated Godot Prototype 1, not a new project.
**Performance Goals**: Preserve current responsiveness and one active stage/player/camera/HUD;
no invented FPS target or new streaming/performance system.
**Constraints**: Documentation only now. Preserve modifications/caches; no generators,
asset-library edits, branch change, commits, tasks generation, or implementation.
**Scale/Scope**: Two playable floors; preserved Hidden wall/room; separate inaccessible B3.

## Constitution Check

*GATE: Evaluated before research and re-evaluated after design.*

| Principle | Before research | After design |
| --- | --- | --- |
| Ownership | Lam/Quan map; Bao player; Duy enemies | Boundaries retained; shared-file reviewers and Duy contract agreement required before edits |
| Evidence | Reuse audit and inspect relevant current files | Static findings/inferences/playtest gaps separated; no bug-fix claim |
| Scope | Small incremental integration | Three phases; local variants rather than shared-system rewrite |
| Map safety | Git changes reviewed | No generators/libraries/caches changed; B3/Hidden preservation explicit |
| Validation | Spec acceptance read | Structural checks separated from gameplay; blocked checks cannot pass |
| Planning | Q1-Q4 approved | Concrete old-B3-save conflict held; no invented reset, waves, or wall multiplier |

Documentation gates pass. Implementation gates are conditional on ownership review and
interfaces. Old B3-save recovery fails readiness for that exception until an explicit decision
exists; independent work remains designable. This is an ERROR/hold for dependent recovery work,
not an exception granting a guessed migration. Re-evaluation does not claim implementation approval.

## Project Structure

### Documentation (this feature)

```text
specs/001-integrate-basement-stage/
  spec.md, checklists/requirements.md   existing, unchanged
  plan.md
  research.md
  data-model.md
  contracts/stage-progress.md
  quickstart.md
```

No tasks.md is created. The resolved plan workflow does not require an agent-guidance update;
existing instructions stay unchanged.

### Source Code (repository root)

Candidate paths below are not changed by this plan:

- `levels/level_1/basement_full.tscn`: composition, root/floor nodes, map geometry, local resources.
- `levels/level_1/basement_floor_visibility.gd`: existing Stage subclass and visibility rules.
- `levels/objects/checkpoint/basement_checkpoint.tscn` and `basement_checkpoint.gd`: proposed
  local inherited visual variant and InteractiveArea3D-based activation behavior.
- `levels/level_1/basement_progress_bridge.gd`: proposed stage-child adapter to agreed Duy interfaces.
- `levels/level_1/basement_progress_gate.gd`: proposed local gate controller, never a stage loader.
- `scripts/autoload/game_manager.gd`: narrow starting-stage/routing/checkpoint/flags/payload changes.
- `project.godot`: main scene and missing interact-to-F binding only; preserve existing plugin change.
- `levels/stage.gd`, `scripts/autoload/save_system.gd`, `scripts/interactive_area_3d.gd`:
  reuse unchanged unless a separately reviewed necessity emerges.
- `ui/hud.tscn`, `ui/health_bar.gd`: reuse unchanged; use local feedback, not a second HUD.
- `scripts/grid_pathfinder.gd`: inspect/verify, prefer scene-reference fixes over shared rewrite.
- `levels/level_1/basement_b1.tscn`, `basement_b2.tscn`: legacy identity/placement references only.
- `levels/level_1/basement_b3.tscn`: preserved future scene, no edits/playable acceptance.
- `scenes/player/`, `scripts/base_character.gd`, `levels/objects/enemy_zone/`: evidence only,
  owned by Bao/Duy. `assets/meshes/`: reuse resources unchanged.
- `tests/basement_integration_check.gd`: proposed focused structural/fixture runner, not present yet.

**Structure Decision**: One Stage subtree, not nested standalone Stage roots. Retain direct
Player/CameraRig/Bullets/Hud/Spawn and floor containers. Keep floor-local Pathfinder ancestry.
Basement-local checkpoint/gate/bridge behavior bounds shared impact.

## Implementation Phases

### A. Foundation — Nov 4 candidate

**Candidates and smallest changes**: In `basement_full.tscn`, rename root Basement to Stage
for Node3DFactory ancestry; retain B1, B1_5, B2, Player, CameraRig, Hud, Bullets, Spawn,
WorldEnvironment. Remove only integrated B3/GroundExit and unused dependencies. Remove null
B1/B1_5 Pathfinder obstacle entries; resolve each retained NodePath, preserving valid Hidden
links. Audit B1 nested World/Floor/Wall/B2-Parkour coverage before broader navigation changes.
Keep `basement_floor_visibility.gd` inheritance and once-only `super._ready()` registration.
Add scene-local `B2/SprintBoundary` StaticBody3D/CollisionShape3D using existing geometry
if removing B3 exposes the edge. No loading Door and no ceiling/parkour tuning in this slice.

**Separate startup safety slice**: Update only project main-scene reference and manager
FIRST_STAGE to continuous scene (`uid://mjb8sv4t2f20` / canonical path). In GameManager,
a narrow sprint destination guard must reject B3 path/UID before stage-change state mutates,
covering startup, respawn, and interaction callers. Retain deferred loading/health/dialogue flow.
Do not alter separate B3 return doors. Guarding a load is not approval to reset/redirect B3 saves.

**Ownership/review**: Lam/Quan map and containment; identify shared maintainer/reviewer for
GameManager and project settings before edits. No Duy/Bao work transfers to Lam.
**Structural checks**: one player/camera/Hud, Stage naming, no B3/GroundExit/loading Door,
valid resources/obstacle references, Hidden geometry/links preserved, separate B3 hash unchanged,
canonical path/UID destination guard coverage.
**Godot playtests**: isolated no-save F6 then F5, camera/visibility, projectile factory,
spawn support/navigation smoke, physical traversal without re-registration, terminal containment.
Death may reload the stage; B1-to-B2 physical traversal may not.
**Can proceed later**: reviewed scene preparation and isolated no-save testing.
**Held**: full startup/recovery acceptance for old B3 saves pending explicit handling decision.

### B. B1/B2 spawns, nearby-F checkpoints, and state integration — Nov 5 candidate

**Scene candidates**: `B1/Checkpoint_b1`, `B2/Checkpoint_b2`, IDs b1_start/b2_start,
child Spawn markers, spawn_points group, owner equal to active Stage. Reuse supported entry
surfaces; do not blindly copy split-scene coordinates. Root Player and Spawn transforms
currently differ; align default B1 placement in the scene rather than rewriting Stage.

**Local checkpoint variant**: Proposed basement_checkpoint.tscn inherits existing checkpoint
visuals/shape/Spawn but replaces root script only for basement. Its proposed .gd extends
InteractiveArea3D, validates Stage/Player eligibility, registers id, and requests manager
activation. Reuse generated Prompt (F); local AnimatedSprite3D tint plus ActivationFeedback
Label3D displays exactly "Checkpoint activated." only after accepted activation. Do not run
stock body_entered auto-activation alongside it. No stock checkpoint/HUD/player rewrite.

**Small shared changes**: Add `interact` physical F mapping in project.godot preserving all
other bindings/modifications. Add manager-side B1/B2 identity/rank validation and forward-only
activation; reject lower/foreign requests without success feedback. Explicitly classify legacy
B1/B2 paths/UIDs and reset only their checkpoint pair to continuous B1/default spawn, preserving
flags/clears/unlocks. Valid new checkpoints remain. Preserve unknown loaded top-level data by
merging manager-owned fields into the loaded dictionary; existing save_game drops such fields.
Reuse version-1 SaveSystem serialization/save_path; no schema-version or save-framework rewrite.

**Proposed ProgressBridge**: A child of Stage, scripted by basement_progress_bridge.gd,
adapts agreed Duy clear/query/restart capabilities to manager persistent flags. Restore
clears/unlocks before any wave start; never treat alive_count()==0 as floor completion.
Duy implements the wave behavior. Names and mappings in contracts are proposals, not current APIs.

**Ownership/review**: Lam/Quan local placement/interaction; identified shared manager/input/save
reviewer; Duy contract and wave initialization review; Bao input/interaction impact review.
InteractiveArea3D's comment assumes Player.can_interact, but that API is absent. Locally guard
alive/dialogue eligibility and test overlapping areas; any new Player API needs Bao approval.
Prefer spatially nonoverlapping interaction zones over a new interaction-priority system.

**Structural checks**: IDs/ownership/rank table, no auto-activation, one F mapping, narrow legacy
classifier, unknown data preservation, no enemy-health/partial-wave fields, one HUD.
**Godot playtests**: prompt/F/color/exact message, arrival without activation, B1 rejection
after B2, default/B1/B2 respawn, restart fixtures, camera snap, dialogue/overlap/F conflicts.
Use the contract's three death cases and persistent-clear state matrix.
**Can proceed later**: reviewed placement/local variant/rank guard/isolated save fixtures.
**Requires coordination**: real clear/unlock/reset/persistence and wave initialization order.
Mock callbacks prove adapters only. Old B3 recovery remains held, not covered by legacy B1/B2 reset.

### C. Subsequent map work — Nov 6-7 candidates

| Candidate files/nodes | Smallest change | Owner/dependency | Structural acceptance | Godot acceptance |
| --- | --- | --- | --- | --- |
| basement_full.tscn B1/World/Floor, Wall, B2-Parkour; B2/World | Measure obstructing cell/item/transform and collider underside; move/replace only evidenced cells using existing assets | Lam/Quan; Bao if player-state issue; no movement edits | Per-cell diff, shared libraries unchanged, Hidden preserved, navigation coverage | Current jump/second-jump timing, head contact, camera, landing/floor transitions |
| B1/World/B2-Parkour; proposed B1/ParkourAccessGate + basement_progress_gate.gd | Complete route and safe retry landings; gate closed until B1 clear and restored unlocked thereafter | Lam/Quan; Duy clear/snapshot contract | Gate collision/visibility coherent; route-only cells; no damage/hazard hooks | Real B1 clear, death/restart unlock, missed jumps at every gap, unchanged fall health, safe landing/retry |
| B2/LadderSpot_B2_B3 vicinity; proposed B2/CompletionGate and separate B2/SprintBoundary | Placeholder opens on B2 clear while boundary remains solid; no Door loading script | Lam/Quan; Duy B2 completion/snapshot | Separate visual gate/boundary colliders; no B3 destinations | Closed/open containment, repeated F/contacts, push/jump attempts, restart state, zero B3 loads |

Body capsule is about 1.698 high/radius .800. Jump speed 12/gravity 24 implies ideal first
root rise 3 and apex .5 seconds, not a verified clearance target. Second-jump state timing
matters. Measure actual takeoff/landing/collider sweep before moving geometry; no wall-height
multiplier or arbitrary platform-spacing rule is approved. See research R6.

Measured map geometry work can proceed after foundation review; real parkour unlock/B2 gate
and reset proof require Duy's interfaces. Safe terminal containment is required even without
completion events. No final art, unrelated asset-library edits, lethal falls, or new hazards.

### Smallest first implementation slice

One scene-focused change: Stage root name; remove integrated B3/GroundExit; remove null
obstacle entries while preserving valid Hidden links; retain all other content/runtime nodes;
secure the exposed B2 edge if necessary. Add only a focused scene-structure check in proposed
tests/basement_integration_check.gd. Validate structure and isolated no-save F6 load,
factory/navigation/camera/containment. No input/checkpoint/wave/save/ceiling changes in that slice.
It does not switch the production startup scene or constitute full feature acceptance.

## Complexity Tracking

### Current third-implementation replan — planning only, 2026-11-05

The ceiling/parkour sequencing in Phase C is refined by
[third-implementation-plan.md](third-implementation-plan.md), based on actual
[clearance/softlock measurements](clearance-measurements.md) and the
[candidate opening map](clearance-candidates.svg). Pass 1 is scene-local ceilings,
solid underside and containment with ceiling-contact/fall/landing/movement recovery;
pass 2 is a separate deliberate opening/parkour/landing/retry route chosen by Lam
and Quan before construction. Keep floor spacing/checkpoints for the smallest fix.
No scene/script edits or route choice are authorized by this planning record.
T038 no longer depends on route construction T036; T036 instead waits for pass-1
acceptance and a recorded route decision. No whole-plan regeneration or fixed claim.

No governance exception requested. Local variants/bridge/gates bound impact. No global event
bus, second loader, new save framework, player controller, wave manager, or asset pipeline.
Old B3 recovery is a blocker, not a complexity waiver.

## Planning Completion and Remaining Gates

Design supports independent work; old B3 saves still require an explicit recovery destination
and user-facing handling decision. Preserve their file/data, forbid loading B3, and do not
guess reset-to-B1 or any migration. Other unknown save exceptions need case decisions.
Record shared reviewer and Duy interface agreement before edits. All runtime acceptance is
unverified. No tasks/implement command, gameplay edit, or agent-guidance update occurred.


## T087 applicability update — 2026-11-13

Current user decision adds explicit B3 checkpoint/recovery, disabled targetless exit and
return to the combined B2 door Spawn. See T087 in spec/data-model/contract/tasks/validation;
this append does not regenerate the historical sprint plan. Old blanket B3 checkpoint
ban and legacy-reset policy are superseded by discriminated new B3 support + preservation
of exact legacy B1/B2 IDs. Old unmarked B3 remains held. T086, B2-clear gate and ownership
boundaries remain; no layout/library generation or independent reviewer agreement.

## N116 integration plan/result
Use a Stage-owned CanvasLayer controller and existing world flags; observe only wave-enabled BasementRooms through a group. Invoke bounded effects from existing Player melee-hit and successful-parry hooks; reuse Enemy status APIs and BattleVFX pixelfx loader. No map generator, save-schema migration or replacement of existing combat states. User has confirmed all permissions across Bao/Lam/Quan/Duy boundaries. Six blessings and reward UI implemented; 32/32 integration checks in headless/rendered Godot and 371 wave regression checks pass in disposable data. Full campaign balance and independent acceptance remain pending.

## N117 integration plan/result (2026-12-01)
Implement progression definitions first, then versioned economy migration and atomic inventory/Gold transactions; extend checkpoint stock boundary to farm state. Keep SaveSystem serializer version1 and add economy_version2 in payload. Share quoted enchant costs across persistence and application. Add optional target-aware HitArea modifier, leaving other hitboxes unchanged; reuse Player area/beam and Enemy status APIs for combo finishers. Add visible timed markers and existing pixelfx impacts, then synchronize graph prerequisites, descriptions, store/enchant/seed labels and level-up notice. Preserve previous N116 work and unrelated B1/NPC/weapon/cache changes.
Validation uses a disposable Godot copy/user directory, actual save roundtrips, old-save migration, direct real Player/HitArea/Enemy callbacks, actual farm choices, actual inventory and skill-tree modals; headless plus rendered checks and N116 regression. Check source diff and inspect captured screenshots. The fixture is controlled integration evidence, not a natural campaign playthrough. User authorization spans the documented ownership boundaries; no teammate sign-off inferred. Detailed final results are recorded in validation.md and the cumulative project change log.

## N118 integration plan/result (2026-12-01)
Keep Stage-owned Arcana controller as reward/slot/proc state; move selection/review to SkillTreeLayout using its existing pause and page-sheet animation. Add inscriptions_changed refresh signal and a validated maximum-three replacement API. Preserve original reward-claim flags for backward compatibility, add a stage-scoped slots list, and use slots for offers/proc ownership. The skill tree retains its normal pages and opens a violet seal folio with repeated page turns; confirmation precedes each inscription/overwrite. Reuse book art and pixelfx status assets; no new bitmap export required. Player combo damage calculation remains unchanged while its large toast is removed; status anchors use each enemy sprite top. Tests cover actual books, controller save/slots, projected status locations, responsive bounds and regressions for slotted combat effects and progression. User authorization spans Bao/Duy/Lam/Quan interfaces; reviewer acceptance/full campaign playtest remain pending.

## N124–N128 integration plan/result (2026-12-01)
Use a persistent Player melee-only HitArea filter and per-strike contact ledger; existing skill direct-hit callers remain unchanged. Reuse CameraRig aim screen point and existing enemy/HurtArea interfaces; keep pointer cone directional while widening mobile/controller target acquisition. Implement hold-repeat at touch input adapter with paired press/release pulses, preserving desktop charge and a separate touch charge control.
Reuse FarmController's modal, saved farm dictionaries, crop sprites and inventory/recipe paths; a small timing Control emits scored attempts but never grants rewards itself. Save round progress then use existing harvest transaction, making final/repeated callbacks harmless. No save-schema migration outside farm records.
Add authored DecorProp crate instances only; retain level GridMap data. Configure existing pathfinder to accept actual MVP Floor_ names, then share combat approach/line-of-sight helpers for affected enemies. Review boundary Bao player/mobile, Lam/Quan scene/farm, Duy Enemy/Skeleton/Arcane: prior user authorization retained, independent review not inferred.
Verification uses disposable ArcanaMeleeN124 copy/custom user directory, focused actual Player/farm/physics fixtures, rendered mouse/touch simulation, real enemy routing, existing wave/gate/chest and progression regression. Video decoding/skill validation libraries reside only in a temporary tool directory. Skill is project-local and creates no blanket future permissions. Full task/evidence state is in tasks.md/validation.md and cumulative log.

### N128 Web verification refinement
Use phone platform feature tags, resource imports and an independent HUD CanvasLayer. Validate real combat natively and exported touch-component behavior separately with clearly disclosed actor stubs, four browser device profiles and simultaneous touch/release. Leave production export preset, input bindings and desktop HUD unchanged. Preserve earlier evidence and mark superseded failures; final records in validation.md.


## N130 integration plan/result (2026-12-01)
Unify repeat in the real PlayerState/WeaponAttack path rather than mobile input pulses: start ordinary attack on entry and consume held input or one buffered tap at each link; preserve combo-end cooldown and dash priority. Remove melee charge entry, movement branches and mobile charge control; normal slash rendering is preserved. Add CameraRig bounded cosmetic translation and unshaken aim origin, used by existing Player melee/throw and rig skill-plane targeting. Add narrow BattleVFX contact/camera/death helpers; observe actual enemy positive-to-zero health once after ready, without replacing death/loot/AI/wave behavior. Export only existing pixelfx spawn/poof art and metadata; reuse existing impacts/hit-spark. Existing cross-owner user authorization persists. Validate current actual-scene combat/camera/death, mobile and wave fixtures in the disposable ArcanaMeleeN124 project/custom user directory; validate exported touch component separately using stub actors. See N130 validation for final results, diagnostics and acceptance limits.


## N131 integration plan/result (2026-12-01)
Read the real melee BoxShape3D once on attack entry and parent one reusable cosmetic helper beneath its CollisionShape3D. Two PlaneMesh instances share geometry: lower faint footprint and upper textured cut, both constrained to the same X/Z box and depth-tested. Reuse cached stock sword-slash atlas/timing/palette; a local shader samples each atlas region with nearest filtering and blends the footprint. Advance from existing combo progress/active flag so local impact holds and pause retain exact visual phase; cancel on new strike, state exit and attack completion. No hit-area, enemy, camera, inventory definition or asset mutation. Controlled rendered validation covers actual Player five weapons/four directions, reach enchant, pause, dash, sustained repeats and existing76-case melee contact/OS-pointer regression. Natural campaign, cold-start performance and real phones remain separate.


## N132 / N133 integration result (2026-12-01)
N132: simplify melee_range helper to one horizontal PlaneMesh child of the actual collision shape, with its dimensions inherited from BoxShape3D and current equipment scale. Shader samples only existing cropped atlas RGBA: no rim, fill, ground preview or second mesh. Animate source crescent frames through actual swing progress with alternating mirror, pause/impact freeze and existing cancellation. Remove old normal WeaponAttack billboard spawn and its now-unused tip/FX placement helpers; preserve all gameplay timing/contact/input logic and skill VFX helpers/resources. Update the existing range fixture for upper in-box height, single horizontal mesh and changing atlas frame.
N133: the existing tab selector chooses RIGHT when the source tab is Arcana or target tab is weapon; all other direction rules remain. Extend existing real Arcana book fixture to observe the animated atlas resource at both exit transitions and compare them, then verify character page completion/pause/tint. Validate both objectives sequentially in disposable ArcanaMeleeN124/custom user directory, with actual Player/CameraRig and actual B1/SkillTree/Arcana UI. No production saves/settings or tracked cache edits.


## N134 integration result (2026-12-01)
Move existing one-mesh helper to lower face of the real melee box; keep dimensions and inherited transform. Read-only measurement of the existing sword-slash sheet yields per-frame source Y bounds (texture Y maps to world width); crop only UVs with2px margin so visible bright blade fills>=90% of width at observed active frames. Keep source X crop/reach geometry. Local helper maps existing equipped resonance to a stronger color; spatial shader converts source blue intensity to that palette while keeping white highlights, instead of weak multiply tint. Only WeaponAttack configure color input changes; hit logic, catalog elements, other FX and prior page-turn correction untouched. Extend existing actual-scene fixture for low geometry, source-pixel width coverage and all four real weapon palettes plus neutral. Rendered147/147 and melee76/76 pass in isolated ArcanaMeleeN124/custom user directory.


## N135 integration plan/result (2026-12-01)
Delete backpack trade builder/tab/count/route and reject old public trade entry. Extend existing Garden Farm NPC signal/menu rather than creating a parallel store/global service: item_trade is Garden-only, GameManager remains authoritative for prices/stock/Gold/save/checkpoint safety. Reuse Farm scroll/buttons/catalog icons, move title outside scroll so Gold stays visible, preserve seed/brew dialogue order and back/close ownership. Update stale90s seed conversation hint to current three-round tending. Validate actual Garden dialogue via interact/choice, real UI buy/sell buttons, save/rejection/stale callbacks, non-Garden refusal, header scrolling and ordinary bag UI; adapt previous economy fixture's obsolete trade-in-bag expectation.

## N136 integration plan/result (2026-12-01)
Drive finite storm from Player physics game time instead of detached timer loops:8 bounded ticks over2s and per-target first-contact ledger, current actor-centered targeting, finite damage budget. New EnemyCharacter.apply_periodic_skill_hit scopes the existing synchronous DOT guard around HurtArea delivery so ordinary hurt invulnerability does not drop pulses and lethal callbacks remain intact. No AI behavior rewrite for storm. Keep cooldown/rage transaction and prior first-contact status/FX; update presentation/skill text. Real HP callback traces verify cadence/budget/targets, pause/resume, cancellation, Skeleton death/EXP and teardown.

## N137 integration plan/result (2026-12-01)
Read chosen element once per new normal strike; resolve displayed tint independently from fallback equipment resonance, and compute Wind tempo/recovery from that snapshot without mutating global stats. Existing normal-only contact gate reserves/deduplicates physical contacts; deliver passive after actual health drop for every unique target, before the once-per-swing impact-hold guard. Use current burn, slow and status-art interfaces, add a narrow true-stun processing/animation lifecycle for legacy mobs. Replace old slow's multiple wall-clock coroutines with one refreshed game-time duration/base restore, after actual expiry failure. Update skill-book form/default descriptions. Validate actual form SP purchases, real Player/HurtArea contacts/multiple targets, DOT, slow refresh/pause/restore, Skeleton action stun/resume, Wind tempo/recovery and reset/switch; rerun melee/economy/farm/storm with current shared code. All tests use disposable ArcanaMeleeN124/custom user directory and fixture-specific saves; production state untouched.

## N140–N145 implementation boundary (2026-12-01)
Reuse Farm controller/timing UI, existing item transactions and PackedScenes. Separate maturity from completed harvest rounds; version2 planting uses old90s growth, version1 active-tending records keep progress. Last round atomically settles crop removal and produce in one save. Fixed trade selector stays outside ScrollContainer and checks visible action at handler. Remove Gold conversion at common award_experience entry, keeping chest reward schema stable. Split Necromancer hurt shape from locomotion shape. Multiply existing launch sites/default flight speeds; add body contact only while ordinary WeaponAttack owns mask32, restore mask/callback on exit, consume through projectile-specific method. Preserve reflected parry. Validate rendered actual-scene fixtures in existing isolated ArcanaMeleeN124 project/custom-user directory, with real Garden dialogue/trade, mature farm timing, real Hurt/Hit area contact, chest animation/homing, ordinary strike body contact and regressions. No source cache editing/generators or production saves.


## N210–N214 current execution architecture
Use the current mentor follow-up in spec.md. Integrate narrowly through Player two-slot resolution/GameManager flags, existing book/HUD/touch adapters, scene-local exploration fog/guide mounted by Stage, native boss reveal-before-pause hook, camera-local opaque low-wall copies and eight explicit B1 floor/wall cell edits. Native mechanics/AI/save schemas/assets retained except the documented role/death presentation. All seven selected lanes completed; validation.md and docs/validation/mentor-improvements hold results, source/trial hashes and unfinished platform/human checks. No generator, source cache edits, production saves, commit or push.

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
