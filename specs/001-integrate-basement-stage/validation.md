# First Scene-Foundation Validation

**Date**: 2026-11-05 | **Branch**: `basement-split-floors`
**Initial HEAD**: `0c01c67b3fa087fa898a8d5f4e7d8afbe170cd3f`
**Current activity**: authorized commit/push packaging of Implementation 2 and the
Implementation 3 replan; no ceiling/parkour construction or route selection.
Earlier no-commit handoffs below are historical; current packaging scope is recorded at the end.
**Latest verification**: See current checkpoint-phase authorization/results at the end:
T012 and T014-T021 complete; T013/T025/T026 partial; BUG-003 visual/HUD blocker open.
T010/T011 remain partial; Lam's observations recorded without teammate sign-off.
Current ceiling planning evidence reproduces HIGH BUG-004; see the final planning section.
Earlier isolation-blocked results are retained as history.
**Review**: User explicitly authorized this bounded work. Assistant scope/diff review only;
Quan has not reviewed or signed off. No approval from Quan is implied.

## Initial status and preservation baseline (T001)

Initial `git status --short`:

```text
 M .godot/uid_cache.bin
 M assets/meshes/KKD_library.tres
 M project.godot
?? .agents/
?? .specify/
?? docs/
?? specs/
```

SHA-256 baseline captured for 247 existing files: tracked levels/scripts/scenes/UI/tests,
project/settings/mesh resources/tracked caches, and existing visible untracked documentation.
Real user progress was not inspected. Selected preservation hashes follow; all 247 are compared
again at completion. Existing tracked changes were not cleaned up.

| File | Initial SHA-256 |
| --- | --- |
| `levels/level_1/basement_full.tscn` | `EEB5340ADE0BA3BD2DB2EEE23E644AADA07C304A03479BC827A8D189A90DA76C` |
| `levels/level_1/basement_b3.tscn` | `AC02484CFD729C7680AECEE5AEF30401D6100E578726A65E04D5757BA8491F86` |
| `.godot/uid_cache.bin` | `4806865148A74B682DAB28CF0C2951C89B521DAB5248FC92FDD5D98AEF44999D` |
| `assets/meshes/KKD_library.tres` | `39719D8CD1C635F74AA4BF7284A88276CA06AC7F0A60096E9EDB282A250C1733` |
| `project.godot` | `E451F4D90E57E854F60ABF0FD73742B2EC03E2B5B9248CE5238E0B635FFC7D93` |
| `assets/meshes/basement_library.meshlib` | `7F84EB6522FD0B3CBB7BD8B4B2D8814A9AFAE37E4AAD571A9FCA6CA1241CE34D` |
| `assets/meshes/MVP_library.tres` | `F3CE5829BF9DC565F617EDA07065DEB087840F59AA41823F1DFE5A6D417BFD22` |
| `scripts/autoload/game_manager.gd` | `D695B35803FB2198EA020920D16409E33AEAF568FCED5264A64B239BFCB8E17B` |
| `scripts/autoload/save_system.gd` | `E2B609BC561F0F657CD865947AA0EBB5BF2569B3658DC974471824BC4EDA07FA` |
| `scripts/grid_pathfinder.gd` | `0C4CC9F3639FF78BB3F52A932916A78536AB73BDD18DFB933EF3069F0EB45815` |
| `scenes/player/player.tscn` | `FBD1E7BEC3D19CEA8AE73192F4D2BFA75EAE5BCB3FC13927B92A9CCCF113B75D` |
| `levels/level_1/basement_floor_visibility.gd` | `D81446BB522DB060926D5A552F3B91AEFCD0C8C3427A6A397D3C693D9D6192A1` |

Retained-scene golden manifest: 57 serialized node blocks, excluding root, B3/GroundExit,
and only the two allowed obstacle-array lines. Aggregate normalized-text SHA-256:
`6b57013726fc713115e4760415cae5b9a8930cd41a2e935f74537ce776bec9f0`.
Root body SHA-256: `a1e9361c0f1cd3c088f56735707c262e7279f771b899c0e6e112d67ec9d4c6fe`.
These check geometry, resources, transforms, Hidden content, Player/Spawn and all retained
properties without asserting physical correctness.

## Scope and checklist gate (T002)

Read constitution, approved spec/plan/tasks, research, data model, contract, and quickstart.
Prerequisite resolver returned this absolute feature directory and existing required artifacts.
No extension hooks registered (extensions.yml absent). Existing .gitignore covers .godot/;
tracked caches remain tracked/preserved. Ignore-file edits are outside allowed writes.

| Checklist | Total | Checked | Unchecked | Marker status |
| --- | --- | --- | --- | --- |
| requirements.md | 16 | 14 | 2 | FAIL by generic marker gate |

The two unchecked items are documented no-implementation-detail exceptions for explicit
user constraints. Current user authorization expressly permits T001-T011. Proceed under that
bounded authorization; checklist content/markers remain unchanged. This is not Quan sign-off.

Only writes allowed: combined scene, focused test script, this report, task-status markers.
No startup/input/checkpoint/save/player/enemy/wave/ceiling/parkour/gate/library changes.
No generators, branches, commits, pushes or T012+ execution. Reviews remain pending where
external review is required; the assistant does not fabricate agreement.

## Engine and isolation disposition (T003)

Supplied executable exists: `C:/Users/Chung Kiết Lâm/Desktop/Godot_v4.7.2.exe`.
Read-only `--version` returned `4.7.2.stable.official.ed1daf0bf` (exit 0).
Only version/help commands were invoked; no project, editor, scene, import, or script launch.
Help documents --path, --script, --check-only and --log-file; no pre-autoload user-data override
was established. No other engine was downloaded.

**BLOCKED: runtime isolation within the current write allowlist.** Project autoloads include
SaveSystem/GameManager/Dialogic. GameManager._ready immediately calls load_game;
SaveSystem defaults to user://save.json. A test-script override or F6 would not establish
pre-autoload isolation. The allowlist provides no disposable project/user-data configuration
path. Do not read/write real progress or run the original project speculatively. No real
progress contents were read and no save/reset/continuation API was invoked.

The focused GDScript script documents and checks an isolated-copy precondition, but its
own guard runs too late to protect autoload startup; it is not a substitute for isolation.
Independent Node.js read-only structural checks are safe and do not load Godot/autoloads.
GDScript parsing/execution and all scene/physics tests remain blocked, not falsely passed.

## Test-first structural baseline (T004)

Authored tests/basement_integration_check.gd before editing the scene. Independently executed
Node.js serialized-scene checks against the same baseline constants, without a Godot launch.
Initial result: 162 PASSED, 4 FAILED (expected baseline defects): root not Stage, integrated
B3/GroundExit present, null obstacle entries in B1 and B1_5 Pathfinders. These are observed
static test failures, not new regressions or gameplay results.

## Terminal-containment inspection (T008)

Static serialization and read-only builder-source inspection show B2/LadderSpot_B2_B3 at
(51, 7, 5), above an existing B2 floor cell (25, 3, 2); all nine surrounding floor cells
x=24..26/z=1..3 exist. Existing back/right perimeter cells remain, and no B3 loading Door
exists in the combined scene. B3/GroundExit are separate upper branches; removing them does
not remove B2's floor or perimeter cells. No demonstrated newly exposed terminal opening
justifies a speculative wall in this interior area. Therefore no boundary is added.

This is not proof of sufficient physical containment. Existing front perimeter is lower
than back/right; actual collider behavior, jump escape and containment need an isolated
playtest. Record any real failure before selecting the smallest justified terminal boundary.
Do not infer collision from visibility or modify the room/parkour speculatively.

## Results, changes and manual verification

### Changes actually made

| File | Change and purpose |
| --- | --- |
| levels/level_1/basement_full.tscn | Rename root to Stage for existing factory ancestry; remove 17 serialized B3/GroundExit nodes; remove nulls from two obstacle arrays |
| tests/basement_integration_check.gd | New read-only serialized-scene suite and baseline hashes; explicit isolated-copy precondition; no scene instantiation or save APIs |
| specs/001-integrate-basement-stage/validation.md | Baseline, scope, structural evidence, blocked runtime checks and manual instructions |
| specs/001-integrate-basement-stage/tasks.md | Task status only: T001/T002/T004-T008 checked and status summaries updated; no later task text/status changed |

There were no newly orphaned external dependencies: all 14 external file references remain
used and exist. Retained subresource references are declared. Scene now has 58 serialized
nodes: root plus 57 retained nodes. No new boundary, gate, checkpoint, asset, spawn repositioning,
startup change or script-system change was made.

Both original non-null obstacle paths resolve and remain unchanged:

- B1/Pathfinder -> ../HiddenGate_B1_5/B1_5Side.
- B1_5/Pathfinder -> ../../B1/HiddenGate_B1_5/B1_5Side.

The null entries were the documented reference defects; no relative path was guessed broken.
The root body's properties and all retained node properties/resources/transforms are golden-
hash identical after excluding only the two authorized obstacle-array lines. In particular,
Hidden wall/room/collision configuration, B1/B2 geometry, current parkour, Player/Spawn,
CameraRig/Hud/Bullets, and existing enemy-zone configuration are unchanged.

### Check results

| Check/lane | Status | Evidence and limits |
| --- | --- | --- |
| Supplied engine version | PASSED | 4.7.2.stable.official.ed1daf0bf; version command exit 0 |
| Pre-edit serialized baseline | FAILED, expected | 162 passes/4 baseline failures: root, integrated floors, two null arrays; demonstrates targeted structural defects |
| Final independent structural suite | PASSED | Node.js read-only parser, exit 0: 141 passes/0 failures using constants from the GDScript suite; no Godot/autoload launch |
| Root and retained content preservation | PASSED (static) | Root body and 57-block golden hash unchanged except allowed obstacle lines; correct root name |
| Retained NodePaths/resources | PASSED (static) | All serialized NodePaths resolve, 14 external files exist, ExtResource/SubResource IDs declared, no null obstacles |
| Serialized runtime-object composition | PASSED (static) | One direct Player, CameraRig, Hud; no nested Stage scene added; actual runtime counts unverified |
| Separate B3 preservation | PASSED | SHA-256 unchanged: ac02484cfd729c7680aecee5aef30401d6100e578726a65e04d5757ba8491f86 |
| Existing terminal cell/perimeter preservation | PASSED (static) | Terminal floor/adjacent cells and B2 World block unchanged; no newly exposed opening established; no speculative boundary added |
| Godot GDScript parse / structural runner execution | BLOCKED | Pre-autoload user-data isolation unavailable within allowed writes; independent Node checks do not prove GDScript parses |
| Isolated F6 load/registration/camera/physics | BLOCKED | Same isolation blocker; no assertion that static composition equals runtime behavior |
| Factory/navigation gameplay smoke | BLOCKED | Needs isolated scene; source ancestry defect addressed statically, actual behavior unverified |
| Physical containment/push/jump checks | BLOCKED | Needs isolated physics/playtest; no sufficient-containment claim |
| Quan review/sign-off | NOT RUN | No review/sign-off supplied; assistant's diff review is not Quan's approval |
| F5/startup/recovery/checkpoints/waves | NOT RUN, out of scope | T012+ excluded; old-B3 recovery policy not chosen or tested |
| Ceiling/complete parkour/fall-retry/completion gates | NOT RUN, out of scope | Subsequent groups; no gameplay completion claim |

Check counts differ before/after because removing 17 nodes removes their parent/resource
assertions. The intermediate preservation check also caught one surplus blank line at the
removed-branch boundary; it was corrected, then the final 57-block golden hash passed.
No gameplay defect is claimed fixed from these serialized checks.

### Pre-existing issues versus regressions

- **Observed static baseline defects addressed**: Basement root incompatible with
  Node3DFactory's named Stage ancestry, integrated B3/GroundExit outside approved composition,
  null obstacle entries dereferenced by GridPathfinder. Runtime effects remain unverified.
- **Existing and unchanged**: B1 Pathfinder uses World while additional B1 geometry lives
  in nested maps. Serialized reference resolution does not prove navigation coverage.
- **Existing and unchanged**: Player position differs from root Spawn. Current main scene,
  FIRST_STAGE, interact input, checkpoints, save behavior and old-B3 recovery conflict remain
  outside this slice. Do not run F5/death tests to imply those flows are now integrated.
- **Existing and unverified**: lower front B2 perimeter, possible ceiling/route obstructions,
  jump-state/camera/physical escape behavior. Removal preserves every retained B2 cell;
  their real behavior needs isolation. No player/enemy/library adjustment was made.
- **No new structural regression detected** by the final suite and retained-content hashes.
  New runtime regressions cannot be ruled out without the blocked scene checks.

### Task disposition at stop

| Task | Status | Reason |
| --- | --- | --- |
| T001 | Complete | Initial Git status and preservation hashes recorded |
| T002 | Complete | Authorized bounded scope and pending external review boundaries recorded; no invented sign-off |
| T003 | BLOCKED/partial | Exact engine verified, but safe runtime isolation cannot be established within the write allowlist |
| T004 | Complete | Focused serialized GDScript suite authored before edits; expected structural failures independently observed |
| T005 | Complete | Root name changed, root properties and singleton nodes preserved |
| T006 | Complete | Integrated B3/GroundExit removed, separate B3 bytes preserved |
| T007 | Complete | Nulls removed; retained paths verified; no geometry/behavior repair invented |
| T008 | Complete (inspection decision) | No demonstrated new terminal opening; no unnecessary boundary added; physics remains T010 |
| T009 | Partial, unchecked | Independent structural lane passed; the authored GDScript runner's parse/execution is still blocked |
| T010 | BLOCKED, unchecked | No safely isolated Godot scene playtest |
| T011 | Pending, unchecked | Assistant diff/evidence review recorded; runtime blockers and Quan review remain explicit |
| T012-T042 | NOT RUN | Not authorized; all remain unchecked |

### Final preservation review

Compared all 247 baseline files after the bounded work: 245 unchanged; only the authorized
combined scene and task-status document changed. Two new files are the allowed structural
test script and this validation record. No baseline file was removed.

Pre-existing project.godot, KKD_library.tres and uid_cache.bin hashes still match the initial
table. Separate B3, player/enemy/shared scripts, remaining scenes, UI, existing tests, retained
mesh libraries, and earlier feature artifacts remain unchanged. Branch remains
basement-split-floors; no commit/push/branch operation occurred.

No engine-generated project/cache/UID file change was observed: there was no project/editor
launch/import. Version/help commands created no additional repository files. No generated
changes were discarded, and no tracked cache was edited or reset. Scene diff whitespace
check passed. Separate structural passes are independent of all blocked recovery fixtures.

No test suite is marked FAILED merely because isolation is blocked. No blocked runtime
check is marked passed or hidden by structural success. First group and whole-feature
acceptance are incomplete. This run stops before T012.

## Exact manual verification for blocked checks (not executed)

The following requires a disposable copy/user-data setup outside the four allowed write
paths. It is a manual follow-up, not changes performed by this run. Do not launch F6,
F5, --script or --check-only against the original project assuming they isolate saves.

1. Close running copies of the game. Create a new uniquely named disposable folder such as
   `%TEMP%/ArcanaFoundation-<new-GUID>` and copy the current project there, including its
   existing imported .godot resources if needed, excluding .git. Leave the original untouched.
   Do not run basement/mesh generators. Engine-generated files must stay in the copy.
2. Before opening/running that copy in Godot, edit **the copied project.godot only**, in its
   existing `[application]` section, to set:

   ```ini
   config/use_custom_user_dir=true
   config/custom_user_dir_name="ArcanaFoundation-<same-new-GUID>"
   ```

   Use a genuinely new name, not an existing user-data directory. Verify this setup directs
   user:// to that unique test directory with no save.json, before any gameplay launch.
   Never copy real progress into it or inspect the original save. If isolation cannot be
   confirmed, stop and retain BLOCKED status. Changing a script's save_path after autoload
   startup is insufficient. Use a separate disposable Windows account as additional isolation
   if custom-user-data behavior cannot be independently confirmed.
3. Verify the supplied engine again with `--version`. In a PowerShell session set `$copy`
   to the disposable project directory, then run the structural runner **only in that copy**:

   ```powershell
   & 'C:/Users/Chung Kiết Lâm/Desktop/Godot_v4.7.2.exe' --headless --path $copy --script res://tests/basement_integration_check.gd -- --isolated-copy
   ```

   Expect zero serialized-structure failures and unchanged separate-B3/retained-content
   hashes. Record parser/runtime errors honestly; this command is not a physics test.
   Its guard is additional protection, not proof of pre-autoload isolation. Do not run
   the historical split checker, which intentionally loads B3.
4. Open the **copied** project with the verified executable, preferably editor recovery mode
   to avoid editor plugins/tool execution. Do not run EditorScripts/generators. Open
   `levels/level_1/basement_full.tscn`, confirm root Stage and required nodes, then F6 only.
   Do not press F5/F9 or trigger checkpoints/death/recovery in this first-group check.
5. In the Remote scene tree, verify one active Player, CameraRig, Hud, and registered Stage.
   Inspect GameManager.current_stage without changing save data. Confirm camera target,
   visible support surfaces, and absence of B3/GroundExit. Record load/spawn errors.
6. With existing controls, exercise safe B1 movement/camera and an existing projectile/factory
   interaction where available; inspect output for missing Stage/Bullets/pathfinder errors.
   Observe existing navigation without changing enemies/waves. Avoid death; stop if it occurs,
   because recovery/startup remains outside this slice. Record each exercised/unexercised case.
7. For B2-only inspection without requiring unfinished parkour, pause the copied run and use
   the **Remote** inspector to place the existing Player on a supported B2 floor, such as near
   (49, 7.2, 5); this is a diagnostic placement, not verified traversal or a saved scene edit.
   Resume and inspect camera/visibility/floor support near LadderSpot_B2_B3 (51, 7, 5).
   Attempt walking/pushing/jumping toward nearby terminal/perimeter edges using current
   abilities; record whether physical containment holds. Stop rather than adding speculative
   walls or changing player systems. Record any baseline escape/geometry issue separately.
8. Record engine build, copy/user-data identity, steps, actual outcomes, screenshots and
   errors per check. Keep isolated scene, factory/navigation and containment results separate.
   Quan reviews the scoped diff and evidence; until actually supplied, do not claim sign-off.
   Do not write test-generated caches back to the original or delete pre-existing changes.

No startup/checkpoint/save/wave/ceiling/parkour/completion-gate success follows from these
steps. Any newly justified terminal boundary needs its own minimal reviewed scene change
and rerun, still within the first-group boundary. No T012+ continuation is authorized here.

## Follow-up isolated verification — 2026-11-05

This section supersedes the earlier isolation BLOCKED disposition for T003/T009.
The user explicitly authorized disposable project/user-data/log creation for verification,
with original-repository writes limited to this report and task statuses. No additional
scene/gameplay implementation, original runner repair, or T012+ work was authorized or performed.

### Current baseline and retained copy

At follow-up start Git still showed the existing scene/settings/cache/resource changes,
untracked documentation/test script, and an already-present
`tests/basement_integration_check.gd.uid`. The UID was pre-existing to this verification
run and was preserved. Captured a fresh 250-file preservation baseline before launching tools.

- Disposable root: `C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be`
- Copied project: `C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/project`
- Logs: `C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/logs`
- No-autoload isolation probe: `C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/isolation-probe`
- Verified writable user data: `C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/userdata-base/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be`
- Manual launcher: `C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/Open-Isolated-Editor.ps1`

Copy command (not a Git checkout; includes uncommitted files and existing imports):

```powershell
robocopy 'E:/Test/ProjectVNG' 'C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/project' /E /XJ /XD .git /R:1 /W:1 /NFL /NDL /NP /LOG:'C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/logs/copy.log'
```

Robocopy exit 1 denotes successful copying: 17,137 files, 442.53 MB, zero failed/mismatched
files. .git was excluded. Critical scene/test/manager/save/cache hashes matched the originals
before any copied-game launch. The focused GDScript runner was not modified in either location.
The combined and separate B3 scenes also remain byte-identical between original and copy.

### Isolation established before game autoload startup (T003)

Configured ONLY the copied project.godot with these application keys before launching it:

```ini
config/use_custom_user_dir=true
config/custom_user_dir_name="ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be"
```

Removing exactly those inserted keys reproduces the original settings hash. Startup scene,
input, plugins and all other original project settings were not changed.

A separate minimal probe project has those same custom-user-data settings, no autoload section,
and a builtin-only script. It reports OS.get_user_data_dir and globalized user://, rejects
unexpected paths, and checks save existence only after the unique expected path is verified.
Thus the probe cannot invoke GameManager or original progress APIs.

First probe resolved to the new unique Roaming/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be directory, with no save.
The first copied-project structural run passed but Dialogic could not create its directory
there. This did not involve the original game's user-data directory. No old save was copied,
inspected, reset or loaded.

To provide a writable sandbox location, subsequent child processes received a process-local
APPDATA override to `C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/userdata-base`. The no-autoload probe verified the resulting
user:// path exactly before the game autoloads were allowed to start. The isolated directory
was created under the disposable root and save.json was absent. The override was not persisted
to the user's environment or original project.

Probe/runner/scene commands were started with Start-Process -Wait -PassThru, hidden windows,
stdout/stderr files, and explicit --log-file paths. Representative actual arguments:

```powershell
& 'C:/Users/Chung Kiết Lâm/Desktop/Godot_v4.7.2.exe' --version
$env:APPDATA = 'C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/userdata-base'
$env:ARCANA_EXPECTED_USERDATA = 'C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/userdata-base/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be'
& 'C:/Users/Chung Kiết Lâm/Desktop/Godot_v4.7.2.exe' --headless --path 'C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/isolation-probe' --script res://probe.gd --log-file 'C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/logs/isolation-temp.log'
& 'C:/Users/Chung Kiết Lâm/Desktop/Godot_v4.7.2.exe' --headless --path 'C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/project' --script res://tests/basement_integration_check.gd --log-file 'C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/logs/structural-temp.log' -- --isolated-copy
```

Engine version: `4.7.2.stable.official.ed1daf0bf`.
Confirmed probe exit 0: expected temp-backed path, GameManager autoload absent, save_exists=false.
Original progress was never copied or accessed. After verification, isolated save.json still
does not exist; Dialogic's isolated directory creation succeeds under the temp override.

### Focused GDScript structural runner (T009)

The unchanged focused runner parsed and executed successfully in the copied project.
Both the initial and temp-backed runs returned exit 0 with:

```text
STRUCTURAL RESULT: 243 passed, 0 failed
```

This is actual Godot GDScript execution, distinct from the earlier 141 independent Node.js
checks. Its 243 assertions include per-node absence/uniqueness/parent checks, retained golden
hashes, external resources and declared IDs, non-null obstacles, retained NodePaths, separate
B3 hash, and Stage inheritance source. No runner correction is needed or proposed.

There were no runner parser errors or resource-resolution failures. Assertion success does
not erase stderr diagnostics listed below or imply physics/gameplay correctness.

Evidence: logs/structural-temp.stdout.txt, structural-temp.stderr.txt and structural-temp.log.

### Isolated scene-load and runtime composition (T010 partial)

Created an additional diagnostic script ONLY inside the disposable copy:
`tests/verification_scene_probe.gd`. It explicitly loads basement_full.tscn rather than
starting the configured main scene, observes one process frame, records registration/counts,
then frees the scene and quits. It performs no inputs, movement, checkpoint activation,
death/recovery, saved continuation or wave acceptance. The copied focused runner remains unchanged.

Actual launch arguments for the diagnostic rerun:

```powershell
$env:APPDATA = 'C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/userdata-base'
$env:ARCANA_EXPECTED_USERDATA = 'C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/userdata-base/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be'
& 'C:/Users/Chung Kiết Lâm/Desktop/Godot_v4.7.2.exe' --headless --path 'C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/project' --script res://tests/verification_scene_probe.gd --fixed-fps 60 --quit-after 12 --log-file 'C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/logs/scene-load-cleanup.log'
```

Original short run and graceful-cleanup rerun both returned exit 0 and observed:

```text
scene = res://levels/level_1/basement_full.tscn
root = Stage
Player = 1; CameraRig = 1; Hud = 1
GameManager.current_stage == loaded Stage: true
stage_changed registration events observed: 1
CameraRig.target == Player: true
integrated B3 present: false; GroundExit present: false
player position = (-7.833418, 1.0, 15.4608)
isolated save_exists = false
```

These are limited runtime facts at the observed frame. Camera target identity is not visual
tracking validation. This does not establish stable movement/collision, factory execution,
navigation coverage, safe physical containment or complete traversal.

Evidence: scene-load.stdout/stderr.txt and scene-load-cleanup.stdout/stderr.txt, with matching
.log files. A verbose diagnostic rerun used the same cleanup probe with --verbose and logs
scene-load-verbose.stdout/stderr.txt / scene-load-verbose.log.

### Errors and limitations — retained separately from passes

| Check/diagnostic | Status | Observed evidence |
| --- | --- | --- |
| Pre-autoload isolation | PASSED | No-autoload probe confirmed unique temp user path before copied game launch; no save existed |
| Focused GDScript parsing/assertions | PASSED | 243 passes/0 failures, exit 0; runner unchanged |
| Explicit combined-scene load | PASSED, limited | PackedScene load/instantiate entered tree; requested scene only |
| Runtime object counts and registration | PASSED, limited | One Player/CameraRig/Hud, correct manager Stage, one observed registration |
| Camera target identity / absent upper floors | PASSED, limited | Target points to Player; B3/GroundExit absent |
| First Dialogic directory creation | FAILED initially, isolation setup corrected | user://dialogic creation error under initial unique Roaming path; absent on temp-backed rerun |
| Root-certificate store access | FAILED environmental diagnostic | "Failed to read the root certificate store" at os_windows.cpp:2582; also reproduced in minimal no-autoload probe |
| Scene shutdown cleanliness | FAILED diagnostic, cause not proven | 3 ObjectDB instances leaked and 1 resource still in use after graceful cleanup; exit code still 0 |
| Visual camera / visibility behavior | NOT RUN | Headless target-reference observation is insufficient |
| Movement and collision | NOT RUN | No inputs or physical route test |
| Factory/projectile and navigation behavior | NOT RUN | No interaction/pathfinding gameplay smoke |
| Physical B2 containment | NOT RUN | No walking/pushing/jumping/escape attempts |
| Quan review/sign-off | NOT RUN | No supplied review; assistant observations are not Quan approval |

Verbose shutdown output identifies `res://scripts/fsm/fsm.gd` as the resource still in use,
one leaked Node, GDScript and GDScriptNativeClass. It also emits "Cannot get path of node as it
is not in a scene tree" while describing the leaked node. Existing unchanged player.gd:14
creates FSM.new(...), while FSM extends Node. A pre-existing detached-FSM lifetime issue is
a plausible explanation, not proven attribution from these runs. No player/FSM fix was made.
Do not characterize this as a new scene regression or an error-free run without further evidence.

The root-certificate failure is independent of gameplay because the no-autoload probe also
emits it. No network operation, engine download or certificate change was attempted.

### Updated task status and preservation

- T003: complete — compatible engine and safe, writable pre-autoload isolation demonstrated.
- T009: complete — unchanged focused GDScript suite executed; structural assertions passed;
  diagnostics remain explicit rather than being hidden.
- T010: partial, unchecked — headless scene load/count/registration passed; visual/movement/
  factory/navigation/containment checks remain NOT RUN pending manual results.
- T011: pending, unchecked — bounded verification evidence and assistant preservation review
  recorded; no Quan sign-off and manual results remain outstanding.
- T012-T042: NOT RUN and unchanged.

Original-repository writes in this follow-up are limited to validation.md and task statuses.
The fresh 250-file baseline is checked against final state; source scenes/settings/scripts,
the focused runner and its pre-existing UID, assets and tracked caches must remain identical.
Test-generated files stay inside the disposable root; none are copied back. The copy and
logs are intentionally retained for the user's manual checks.

Final comparison completed: of 250 original baseline files, 248 are byte-identical; only
validation.md and tasks.md changed. No original file was added or removed. Reversing only
the two new task markers and status-summary updates reproduces the starting tasks.md hash,
confirming T012+ task text/status is untouched. Branch remains basement-split-floors.

### Open the retained copy for manual visual checks

Run this exact command in PowerShell; the launcher sets the same verified temp APPDATA and
opens only the disposable project. The launcher was created but NOT executed by the assistant:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File 'C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/Open-Isolated-Editor.ps1'
```

Alternatively configure the same APPDATA in that terminal and open:
`C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaFoundation-c534c41288a44f71bf7df8cd2c0eb8be/project/project.godot`
with the supplied executable, --editor --recovery-mode and --log-file in the disposable logs.
Do not import/open the original project accidentally. No F5, F9, death, checkpoint or wave tests.

Manual checklist, currently all NOT RUN:

1. Open levels/level_1/basement_full.tscn in the copied editor and press F6. Record visible
   scene loading and any debugger errors; do not infer clean output from process exit code.
2. Check camera follows existing safe movement, intended floor visibility and support surfaces.
   Do not modify player abilities/physics or scene geometry.
3. Exercise existing factory/projectile interactions only where safe and observe navigation;
   record missing Stage/Bullets/pathfinder or other errors. Avoid death; stop if it occurs.
4. For B2 terminal checks, pause and use the Remote inspector to place the existing Player on
   a supported B2 surface near (49, 7.2, 5), then resume. This is diagnostic remote placement,
   not traversal acceptance or a saved scene edit. Inspect near marker (51, 7, 5).
5. Attempt walking/pushing/jumping toward the terminal/perimeter with current abilities.
   Record physical containment, escape, collision/camera issues and screenshots. Do not add
   a boundary or change original/copy gameplay as part of reporting these checks.
6. Return separate results for scene loading, visual camera/visibility, movement,
   factory/navigation errors and B2 containment. Until results are supplied, those entries
   remain NOT RUN. Quan review is a separate unperformed review.

No first-group completion, whole-sprint completion, or T012+ continuation is implied.

## Bounded checkpoint-slice resume — 2026-11-05

This section supersedes prior scope/status statements only where explicitly stated.
The user authorizes T012-T017, the T013 tests needed for that slice, and applicable
T025 interaction checks, then stop. No later groups, generators, branch changes,
commits or pushes are authorized. Existing work remains preserved.

### Lam's observations and first-group handoff (T010/T011)

Lam reports: reviewed the expected scene changes and tested `basement_b1`,
`basement_b2` and `basement_full`, with no major issues observed.
This is user-reported runtime observation, not assistant-executed verification,
comprehensive acceptance, or Quan's review/sign-off. The supplied report does not
specify engine/copy identity, detailed steps, screenshots, debugger output, or
per-case outcomes. Do not infer that those details or isolation were verified.

- T010 remains partial/unchecked. Retain the prior 243/0 structural result and
  limited headless load/composition observations. Lam's general scene observations
  are now recorded; detailed visual camera/visibility, movement/collision,
  factory/projectile/navigation and physical B2 containment acceptance remain
  unverified. Historical NOT RUN entries describe the assistant's prior runs;
  they do not negate Lam's subsequent general testing.
- T011 is partial/unchecked: Lam's review of expected changes and bounded handoff
  are recorded. Quan sign-off is still NOT RUN/not supplied. No first-group or
  whole-feature acceptance is claimed. Authorization to attempt the next slice
  does not invent the required shared reviewer agreement.

### T012 exact outstanding decision and proposed review boundary

**Attempted/BLOCKED**: the latest tasks and validation records contain no named
shared maintainer/reviewer or actual agreement for this slice. No dependent code,
scene, settings or test edits have begun.

Decision needed: identify the shared manager/input/save maintainer/reviewer and
record actual agreement by that reviewer and Quan, with Bao's input-impact review,
to the following concrete boundary (or supply the agreed narrower boundary):

| File/interface | Proposed slice boundary |
| --- | --- |
| `scripts/autoload/game_manager.gd` | T014 only: continuous-stage identity/declared B1/B2 ID validation, trusted rank table, foreign/lower rejection, same-current idempotence, accepted/unchanged/rejected result for local feedback; retain unrelated-stage behavior |
| `project.godot` | T017 only: add missing interact-to-physical-F binding; preserve existing plugin/input changes and main scene |
| Local checkpoint and active scene | T015/T016: basement-only InteractiveArea3D variant using existing visuals, local alive/dialogue guard, prompt and acceptance-only tint/exact feedback; Stage-owned unique B1/B2 checkpoints, supported child Spawn and aligned B1 default Player/Spawn placement |
| Validation | Only slice-required T013 interaction/rank/ownership/spawn fixtures and applicable T025 isolated interaction playtests |

Excluded: T018+ payload retention/legacy/reset/routing/startup changes, save serializer,
shared interaction helper, stock checkpoints, Player APIs/physics, enemies/waves,
new clear/unlock interfaces, ceiling/parkour/completion-gate work and old-B3 recovery.
No messages were sent to teammates. A request for names/actual agreement was presented
to the user; agreement must not be inferred from silence or implementation authorization.

### Resume check results and remaining work

| Check/task | Status | Evidence or reason |
| --- | --- | --- |
| Feature resolution | PASSED | Prerequisite script resolved this feature and existing artifacts; initial PowerShell execution-policy refusal handled with process-local `-ExecutionPolicy Bypass` |
| Requirements marker scan | 14 checked / 2 unchecked | Intentional documented constraints; user's explicit bounded authorization permits proceeding; reviewer-owned markers unchanged |
| T010/T011 evidence update | Recorded, tasks partial | Lam's general observations recorded above without acceptance/sign-off claims |
| T012 agreement | BLOCKED | Named shared reviewer and actual reviewer/Quan/Bao agreement absent |
| T013 slice tests, T014-T017 implementation | BLOCKED / NOT RUN | Each depends directly or transitively on T012; no new checkpoint test or gameplay implementation |
| T025 interaction playtests | BLOCKED / NOT RUN | T014-T017 not implemented; Lam's earlier scene testing is not checkpoint acceptance |
| Later T013 coverage and later task groups | NOT RUN | Outside authorized slice; no later coverage added |
| Godot execution this resume | NOT RUN | No dependent implementation to verify; no project launch, import, or real-save access |
| Before/after extension hooks | Not applicable | `.specify/extensions.yml` absent; no registered hooks to dispatch |

Remaining manual checks once the slice is agreed and implemented: supported B1/B2
spawn/camera, nearby prompt, no arrival activation, F acceptance/tint/exact message,
B2-to-B1 rejection without save/success feedback, repeated F, overlap, dialogue/dead
eligibility and one HUD. Use the documented fresh disposable project and pre-autoload
user-data probe/override procedure above; never launch against real saves.

Only this report and tasks.md were edited during this resume. The branch remains
`basement-split-floors`; pre-existing scene/settings/resource/cache changes remain
present. No tests were rerun and no new behavior is claimed implemented or verified.

Read-only preservation checks match historical hashes for project.godot,
KKD_library.tres, separate B3, GameManager and SaveSystem. The currently present
tracked uid_cache.bin hash is
`DFB5017D46C6FD8FDA25A3A58BDE1F7EED5DC987C5C81B350028E4C649ED2E80`,
which differs from the initial-session cache hash above. Its current modification
was already present at resume entry; no engine was launched and no cache edit,
cleanup or restoration was performed. The reason for the between-session cache
change is unverified and remains for review.

## Checkpoint phase authorization — 2026-11-05 (current)

Lam explicitly authorizes and will review the narrow shared-file edits for T012-T021
and applicable T025-T026 checks. This supersedes the prior missing-reviewer hold
for this slice, including older task-specific reviewer gates; it is not Quan or
Bao agreement. Lam is the named shared-file reviewer for this slice. Constitution I
requires: "Before changing another owner's systems, contributors MUST coordinate with
and obtain approval from the affected owner." Player movement/combat/skills and enemy
systems remain untouched, so that clause does not block the authorized local
checkpoint and manager/settings work. Any need to edit those systems still requires
the affected owner's approval. Quan/Bao review remains unsupplied, not fabricated.

Boundary: GameManager checkpoint identity/rank/request, payload retention, exact legacy
B1/B2 classification, pre-mutation B3 refusal and combined-stage startup/recovery;
project main scene/missing interact-F binding; local checkpoint visual/interaction
variant and supported B1/B2 placement; independent synthetic tests and isolated runs.
SaveSystem serializer, Stage, shared InteractiveArea3D, Player, enemies, wave interfaces,
geometry/parkour/gates and old-B3 recovery policy remain outside changes. No real saves.
T012 authorization recorded; implementation/results follow below. No commit or push.

## Checkpoint phase results — 2026-11-05 (current)

**Base:** pushed foundation `7c392eb213ecc6ef63db9ed844eecd54ae24be73`;
branch unchanged. T012 Lam authorization above replaces the earlier missing-reviewer
hold for this slice. It does not supply Quan/Bao agreement or completed teammate
code review. No stage/player/enemy/serializer ownership changes were needed.

### Implementation and scope

- T014: trusted b1_start -> b1/1, b2_start -> b2/2 table; canonical continuous path/UID;
  active Stage/declaration/owner/unique-ID checks; accepted/unchanged/rejected outcomes.
  Lower/foreign/undeclared/duplicate/wrong-owner requests do not save. Same-current
  is idempotent. Stock setter routes continuous-stage requests through that boundary,
  while supported unrelated-stage stock behavior remains.
- T015: inherited visual-only basement variant replaces the stock contact script.
  InteractiveArea3D still supplies the F prompt/input dispatch. Local checks require
  the active Stage's living Player, actual physics overlap, no active dialogue or
  load; key echo ignored. Arrival does not activate. Accepted requests alone display
  local tint and exact "Checkpoint activated." for two seconds; current tint restores
  from identity. No Player/helper/HUD changes or second HUD.
- T016: active Stage owns B1/Checkpoint_b1 and B2/Checkpoint_b2, each in spawn_points,
  each with inherited Spawn child. Default Player/Spawn and B1 checkpoint endpoint:
  (-3,1.2,14). B2 endpoint: (49,7.2,5). Positions are verified against actual combined
  scene support rays and body settling, not merely copied from split scenes.
- T017/T021: project main path and FIRST_STAGE both continuous; one interact physical-F
  binding added. Existing plugin removal and all other inputs preserved.
- T018: retain deep-copied loaded envelope and merge only manager fields/flags.
  Serializer/version unchanged; nested sentinels/unrelated fields/flags survive.
- T019: exact four research R4 standalone path/UID + corresponding known-ID pairs
  reset only checkpoint pair to continuous default; this is persisted through the
  retained payload. Valid new path/UID B1/B2 IDs remain valid. Wrong-ID/lookalike/
  missing/unknown/B3 references are not classified as eligible legacy data.
- T020: known B3 path/UID refused at change_stage before loading/dialogue/health/pending
  mutation. Unsupported saved references remain intact; saves/respawns are held for
  case review rather than blanket reset or default fallback. A B3 startup conflict
  can still instantiate the configured main scene, but is not registered as successful
  continuation and does not place/reset/overwrite the saved checkpoint. That is not
  an approved recovery result or chosen user-facing policy.
- No wave interface, producer, clear/unlock behavior, later map task, generator,
  branch/staging/commit/push or real-save access. Existing flag values used by
  fixtures are synthetic preservation sentinels, not implemented wave APIs.

### Isolated environment and commands

- Engine rechecked: `4.7.2.stable.official.ed1daf0bf`.
- Disposable root: `C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaCheckpoint-da11bc20c86749c9a4c091c4df511339`.
- Copied project: `C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaCheckpoint-da11bc20c86749c9a4c091c4df511339/project`.
- Probe: `C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaCheckpoint-da11bc20c86749c9a4c091c4df511339/isolation-probe` (no autoloads).
- Child-process APPDATA: `C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaCheckpoint-da11bc20c86749c9a4c091c4df511339/userdata-base`.
- Verified user://: `C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaCheckpoint-da11bc20c86749c9a4c091c4df511339/userdata-base/ArcanaCheckpoint-da11bc20c86749c9a4c091c4df511339`.
- Copy excluded .git, included existing imports/uncommitted work; only copied
  project.godot has the unique ArcanaCheckpoint custom-user-dir keys. No caches
  copied back. The probe initially lacked config/name and resolved to an isolated
  unnamed-project subdirectory; launch was stopped before game autoloads. Adding
  the same config/name as the real copied project corrected the probe. Verified
  expected path and save_exists=false before the first copied-game launch.
- Harness startup guard checks exact ARCANA_EXPECTED_USERDATA, custom directory
  prefix and --isolated-copy; fixture writes go to unique user://fixtures files.
  Synthetic save.json files for actual main-scene startup were written only under
  the already verified disposable directory. Later probe save_exists=true refers
  to these synthetic files, never production progress.
- All runs use process-local environment overrides, hidden child windows, separate
  stdout/stderr/log files. Main-scene diagnostics use a copied-project-only observer
  autoload in tests/main_scene_probe.gd; it is not a production change.
- Example test arguments in that verified environment:

```powershell
& 'C:/Users/Chung Kiết Lâm/Desktop/Godot_v4.7.2.exe' --headless --path $copy --script res://tests/basement_checkpoint_check.gd --fixed-fps 60 --log-file $log -- --isolated-copy --lane=fixtures
```

Use --lane=interaction or --lane=recovery separately. For rendered captures omit
--headless and append --capture. Do not use these commands against the original
project. Production startup checks used --path $copy --fixed-fps 60 --quit-after 8
without --script, exercising the actual configured main scene and pre-autoload
synthetic fixture load. This is the F5-equivalent startup path, not an editor-key test.

### Verification ledger

| Lane/check | Status | Actual evidence |
| --- | --- | --- |
| T013 pre-implementation red | PASSED as expected red | Once harness compilation was corrected, missing request API gave 0 passes/1 failure, exit 1; red.log |
| Final manager/rank/payload/legacy/refusal fixtures | PASSED | 55 passed/0 failed, exit 0; fixtures-final.stdout/stderr.txt and .log |
| Headless interaction/physics/input | PASSED | 24 passed/0 failed, exit 0; interaction.stdout/stderr.txt and .log |
| Rendered interaction + captures | PASSED for exercised checkpoint behavior | 26 passed/0 failed, exit 0; rendered-interaction.stdout/stderr.txt and .log |
| Final supported recovery | PASSED for exercised physics/location/death behavior | 55 passed/0 failed, exit 0; recovery-final.stdout/stderr.txt and .log; six no-checkpoint/B1/B2/UID/legacy cases |
| Rendered recovery capture | PASSED for location/capture; HUD issue below | 56 passed/0 failed with screenshot assertion; rendered-recovery.stdout/stderr.txt and .log; this earlier diagnostic used direct death-signal emission, superseded for death behavior by recovery-final |
| Normal main-scene process startup | PASSED, limited observation | Five independent no-save/B1/B2/legacy-B1/legacy-B2 launches: exit 0, expected Stage/ID/player/camera and one Hud; main-*.stdout/stderr.txt and .log |
| Known B3 path/UID direct/startup/death refusal | PASSED | Zero B3 loads; pending/health/file/pair preserved; no successful continuation event for B3 fixture |
| Old-B3 recovery | BLOCKED | No policy selected; no recovery acceptance, redirect, migration or reset |
| Real waves/round reset/clear/unlock | NOT RUN | Outside authorized slice; no Duy interface/provider implementation |
| Pushed foundation preservation | PASSED, static | Reversing only checkpoint ext-resource/instances and Player/Spawn transforms reproduces HEAD scene; all other retained content/Hidden unchanged |
| Protected systems | PASSED, static | Stage, SaveSystem, InteractiveArea3D, Player, stock checkpoint, enemy zone and separate B3 match HEAD |
| Working-tree whitespace / branch / index | PASSED | git diff --check clean; branch/HEAD unchanged; nothing staged |
| T025/T026 whole visual/manual acceptance | PARTIAL | BUG-003 and remaining manual checks below; fixture passes do not hide this issue |

Screenshots inspected by the assistant:
`user://fixtures/b1-accepted.png`, `b2-accepted.png`, `b2-recovery.png`.
B1/B2 exact feedback and tinted helm render. B2 restored player/helm/support render.
B1 health bar renders; B2 health bar is absent despite one visible Hud node.
This is an image observation with unproven cause, not Quan/Lam manual acceptance.
BUG-003 is flagged HIGH in docs/implementation-bugs.md and blocks full visual/HUD
acceptance; no speculative shared HUD/renderer fix was made.

Harness corrections before final passes: SceneTree --script must resolve autoload
nodes after startup rather than compile Stage/autoload types prematurely; explicit
Dictionary typing for dynamic ray result; JSON numeric sentinel comparison uses
serializer round-trip types; capture placement at registration before gravity;
wait through node processing before prompt assertions. These initial harness
errors/failures were not declared gameplay fixes. No application failure is hidden.

### Diagnostics and remaining checks

- Headless certificate-store error reproduced in no-autoload probe; environmental
  diagnostic, not a new gameplay attribution. Rendered runs did not emit it.
- Shutdown leaks/resources remain (3 ObjectDB instances/1 resource in interaction,
  4/1 in fixtures, 14/1 after repeated recovery scenes). Earlier fsm.gd lifetime
  hypothesis remains unproven; no Player/FSM changes.
- One rendered recovery run reports GLES3 shader initialization `err != OK` at
  shader_gles3.cpp:802 while producing the screenshot and passing assertions.
  Cause/relationship to BUG-003 is unproven. Exit 0 is not an error-free run.
- Human-controlled approach/leave, real active dialogue, overlap with other actual
  interactables, repeated-F play, B1/B2 camera framing/visibility, and HUD at normal
  B2 startup/death/restart still need manual verification. Fixture teleports and
  synthetic dialogue-state assignment are not physical traversal or complete
  dialogue acceptance. Normal combat-driven enemy damage is not proven by injected
  damage through the real Player/FSM path.
- T010/T011 remain partial. T012 complete as authorization/boundary record.
  T014-T021 implementation complete with the above independent evidence.
  T013 partial for full planned coverage (real-wave tests deferred).
  T025/T026 remain unchecked/partial. T022-T024/T027+ not implemented; old-B3
  recovery and actual waves retain separate dispositions.
- New script UIDs were generated by ResourceUID.create_id in the isolated no-autoload
  probe and written only as the two new .gd.uid metadata files. No original cache edit.
- Existing cache/library/concept/progress files remain untouched. project.godot
  retains the pre-existing plugin edit plus only this phase's declared changes.
  No files deleted, no planning documents regenerated, no commit/push.

## Third implementation replanning — 2026-11-05 (current activity)

User requests planning only: reproduce vertical double-jump softlock inside B1,
inspect underside/headroom/collision, propose two passes and candidate openings;
stop for review before scene or script edits. No new gameplay implementation
authorized. Existing checkpoint-phase results/statuses remain historical and valid
within their exercised scope, not ceiling/route acceptance.

- Read AGENTS, current task/validation/changelog, relevant plan/research/constitution
  and Player/controller/collision sources. Fresh branch/HEAD remains
  basement-split-floors / 7c392eb213ecc6ef63db9ed844eecd54ae24be73.
- New pre-existing change at entry: basement_b1.tscn reorders door/checkpoint
  ext-resource declarations only. Preserve it along with all prior checkpoint
  work, mesh/cache/plugin and concept/progress files.
- Fresh isolated copy/probe: `C:/Users/CHUNGK~1/AppData/Local/Temp/ArcanaClearance-b288225c951141beb50e576774962fbd`;
  custom user-data identity ArcanaClearance-b288225c951141beb50e576774962fbd,
  process-local APPDATA override, exact-path/no-autoload/save_exists=false probe
  before copied-game startup. No real saves, generators or original engine launch.
- Temporary diagnostic scripts exist only inside the disposable copy/probe.
  They inspect collision and inject physical jump/movement input into the existing
  Player. Enemy timers are stopped only in the diagnostic instance to isolate combat.
  No geometry, Player/enemy controller or checkpoint behavior is changed even there.
- **Reproduced:** four B1-under-B2 starts trap at root Y≈6.144 after vertical double
  jump, no ground contact, downward velocity≈-62 and failed movement recovery.
  An independent rendered repeat at (25,1.2,5) confirms the trap and screenshots.
  B1 uncovered and B2 controls fall/land/move normally.
- **Measured:** B1 floor Y=1.01; B2 surface Y=7, thin concave front-face floor,
  backface_collision=false; upward rays have no underside hit. B1 wall top5,
  B2 wall top11, sampled B2 has no roof up to27.1. Upper prototype crate top5.5418
  makes a blind underside6.8 cap unsafe for the 1.6978-high body.
- **Proposal only:** scene-local solid underside/roofs/perimeter, explicit local
  prototype quarantine/hold before route; no spacing change. Pass 1 must demonstrate
  real ceiling contact -> fall -> supported landing -> normal walk/jump, without
  forced unsticking. Pass 2 waits for Lam/Quan route/opening decision and pass-1
  recovery acceptance. Candidate A X16..20/Z0..4 near old stack; B X24..28/Z12..16
  separate central opening. Neither selected or cut.
- **Bao dependency:** existing Fall/Wall_slide response/jump resets require owner
  consultation if correctly oriented solid ceiling still cannot recover; no
  controller edits. B3/waves/Hidden entrance remain outside this plan.
- T034 is partial measurement/reproduction, unchecked; T035-T040 unbuilt/unrun.
  BUG-004 HIGH is recorded open, not fixed. BUG-003 remains separate.
- Detailed data/steps/limitations: clearance-measurements.md; reviewed proposal
  awaiting approval: third-implementation-plan.md; native SVG candidate map:
  clearance-candidates.svg. SVG XML parses; geometry preview rendered in isolated
  probe (Godot SVG rasterizer omits SVG text; native SVG retains text for viewers).
- Existing headless certificate error and 3 ObjectDB/1 resource shutdown leak remain
  diagnostics. Early helper drafts corrected a missing-item null and wrong helper
  method, not production code. Missing B1/World mesh item34 is separately recorded.
  No candidate fix or post-fix acceptance run was performed.

Only planning/evidence documents and candidate SVG changed in this activity.
No deliberate original scene/script/game-resource/settings/cache edit; no file deletion,
staging/commit/push, branch change or invented Lam/Quan route approval.

### Final preservation / generated-metadata observation

207 original scene/script/test/mesh files match the fresh entry copy byte-for-byte,
including current checkpoint files and the pre-existing basement_b1 resource-order
edit. Removing only the copied custom-user-dir keys reproduces original settings.
Branch/HEAD/index unchanged; whitespace check clean; isolated save.json still absent.

Unexpected generated metadata is retained for review, not cleaned or staged:
`clearance-candidates.svg.import` appeared in the original feature directory with
Godot texture-import metadata for the new planning SVG. The original tracked
uid_cache.bin currently hashes to
`37903A7E867DAE2B4F9AEA642693570FFFD4A35BAB4783B498A90F7A9C33061F`,
different from the prior checkpoint-session hash and final disposable cache.
A Godot process remains present; attribution/timing of the original cache change
is unproven, and an active importer is a hypothesis. The assistant launched engines
only against verified disposable paths and did not explicitly write/restore/clean
the original cache or launch/stop an original editor. Do not claim cache hash equality
or silently discard this sidecar/cache work. They are not authored gameplay changes.

## Commit handoff — checkpoint implementation and ceiling replan

Lam now reports successful manual checkpoint activation. This is user-reported
manual observation; no specific floor/steps/build/isolation or recovery/HUD results
were supplied. It does not close T025/T026, BUG-003 or other untested checks, and
does not establish Quan/Bao sign-off. BUG-004 stays reproduced/open; ceiling and
parkour work remain proposals only, awaiting separate instruction and route review.

User authorizes one commit/push from foundation 7c392eb213ecc6ef63db9ed844eecd54ae24be73
with message "Implement basement checkpoints and document ceiling replan" to the
existing origin/basement-split-floors branch. Local HEAD/remote matched at preflight;
no force/amend/rebase/merge/branch change. This supersedes earlier no-commit handoffs
only for packaging the completed work and planning documents.

Exact 16-file manifest and exclusions: docs/implementation-changelog.md, final
commit-handoff section. Index uses only startup/F-binding project.godot hunks,
excluding its pre-existing plugin edit. A newly observed unrelated scene hunk moves
B2-Parkour from B1/World to B1/Pathfinder; that reparent/reordering hunk is excluded,
leaving the committed prototype path as in foundation/planning evidence. Checkpoint
node IDs/default-property serialization are retained as current editor-save form.
No original working file is reverted for partial staging. Asset/cache/basement_b1,
SVG sidecar and earlier concept/progress documents stay local. No new gameplay work.

Exact staged packaging verification passed 294 focused static assertions: 16-path
manifest, retained foundation node blocks, resource/NodePath declarations, supported
checkpoint/default transforms, one F binding and aligned startup, unchanged staged
plugin section and prototype path, UID metadata, obvious-secret patterns, and honest
open T025/T026/T035/T036/BUG-003/BUG-004 state. SVG XML parses; staged whitespace
check returns exit 0. No Godot launch, real-save access or gameplay rerun in packaging.
Prior runtime results remain historical; Lam's manual activation does not expand them.
### T043 — F6 startup continuation regression

- **Reproduced statically and with local save metadata:** `project.godot` selects
  `levels/level_1/basement_full.tscn`, and `GameManager.FIRST_STAGE` is the same scene.
  The existing local `user://save.json` contains `stage=res://levels/level_1/stage_1.tscn`
  and `checkpoint=village`.
- `register_stage()` uses only `stage.scene_file_path == FIRST_STAGE` to decide whether
  to continue a saved checkpoint. Thus F6 on `basement_full.tscn` enters the same branch
  as F5 and calls `change_stage()` to `stage_1.tscn`. Existing comment claiming an F6
  standalone scene is left alone is not satisfied by that branch.
- **Acceptance defined before implementation:** an explicit Godot `--scene` launch skips
  checkpoint continuation and checkpoint spawn placement, without changing/deleting the
  save. F5 still restores the saved stage/checkpoint. Legacy compatibility and unrelated
  save data remain unchanged. See T043 in `tasks.md`.
- **Implementation status:** implemented in `scripts/autoload/game_manager.gd`; saved-game
  conflict handling and checkpoint continuation/spawn placement now run only when the
  process did not receive Godot's explicit `--scene` argument. The save file is not cleared
  or rewritten by the F6 bypass.
- **Verification:** static source review only. No Godot launch or automated test was run for
  this follow-up. Required isolated F6/F5 runs with a synthetic save and scene identity
  assertions remain required before claiming runtime behavior fixed.
- **Review boundary:** GameManager startup/recovery only, within the recorded Lam shared
  review scope for T012-T021. No Quan/Bao reviewer agreement is implied by the prior record.

### T044 — Active-floor camera visibility

- **Baseline:** `basement_floor_visibility.gd` already chose a level from player height and
  hid only floors with a greater `floor_level`, leaving lower floors rendered. It also
  conditionally rendered B1_5 inside its secret-area bounds. `basement_full.tscn` contains
  the B1 room roof as `B1/World/Ceiling`; floor-level nodes are B1, B1_5, B2, B3, and
  GroundExit. These are static source observations.
- **Acceptance defined before implementation:** only the active `floor_level` is rendered;
  B1_5 keeps its secret-area condition; the room roof stops obscuring the view; collision,
  navigation, and movement geometry remain unchanged. See T044 in `tasks.md`.
- **Implementation:** the visibility comparison now selects only the active floor. The
  existing B1 ceiling GridMap is hidden for rendering by the same Stage script. No scene,
  mesh library, collision, or player files were changed.
- **Verification:** static review only. No Godot playtest was performed. Floor transitions,
  camera sightlines on every floor, and unchanged collision/navigation still need runtime
  verification. Static source review cannot establish that the camera obstruction is fixed.
- **Review boundary:** one scene-local visibility script and its task/evidence records;
  Quan review/sign-off has not been supplied. T034-T038 ceiling/route measurements,
  construction and playtests remain open and are not claimed complete by this render-only
  visibility change.

#### T044 implementation update — connector-local floor changes

- **User clarification:** the next floor should appear around halfway through the stair
  climb, while an ordinary jump elsewhere on a floor should not change visibility.
- **Implementation:** the global height thresholds were replaced with per-connector rules
  anchored to the existing `LadderSpot_B1_B2`, `LadderSpot_B2_B3`, and
  `LadderSpot_B3_Ground` markers. Within a 3.5 m horizontal radius, an upward/downward
  crossing of that connector's midpoint changes the active floor, when the player is on a
  floor or wall. Outside the connector areas, the active floor follows the grounded support
  collider and remains stable while airborne. Hysteresis is 0.25 m.
- **Verification:** static source review only. No Godot run was performed; marker alignment,
  radius fit, ascent/descent behavior, and jumps outside connectors require the T044 playtest.
  T044 remains open.
## T045 — HUD and Skill Tree spellbook presentation (2026-11-07)

- Task source: user-requested Bao-owned HUD/Skill Tree presentation slice, added as T045 in `tasks.md`.
- Acceptance criteria recorded before implementation: retain skill-point count without HUD/menu shortcut prose; add T/clickable toolbar book control; animate the Skill Tree as a horizontal open/close spellbook; preserve pause/input/allocation behavior; leave BUG-003 independent.
- Implementation status: implemented in `ui/health_bar.gd`, `ui/skill_tree_layout.gd`, and new vector icon `assets/ui/skill_tree_book.svg`. The HUD SP display no longer includes shortcut prose; the menu's shortcut footer is removed; the six-slot bar keeps the four active skills and ultimate at their prior positions and appends a clickable book icon marked T. T and the existing close controls call the same menu transition. The menu now has a dark leather-like frame, two-page center seam, and horizontal open/close tween; pause begins on opening and ends after closing.
- Asset finding: no spellbook asset was found in the existing project files. Existing pixel spell/skill icons are available; the toolbar book is a small project-authored SVG.
- Verification: changed-file/asset-reference review and whitespace check only; `git diff --check` passes after removing a trailing blank line. No Godot run or playtest was performed. T045 remains open pending runtime interaction/visual verification. BUG-003 remains open; this change is not evidence about its B2 health-bar symptom.
- Review boundary: Bao-owned HUD/Skill Tree presentation. No combat, progression, skill, input-map, health/rage behavior, or BUG-003 diagnosis changes.

#### T045 update — user-added Elysian CrystalWitch UI

- The user added Elysian's free UI pack under `assets/ui/User Interface Packs - Free/`.
  Its free edition contains CrystalWitch UI elements and theme art, but not the book-menu
  layout listed for the full edition. The existing project-authored book glyph remains in use.
- `ui/skill_tree_layout.gd` now references the CrystalWitch atlas for its crystal-orb
  header accent and uses the pack's purple/lavender palette for the open-book pages/frame.
  The user's downloaded atlas and its import metadata are not modified.
- The bundled READ ME allows free and commercial use and requests creator mention for
  commercial projects. Include Elysian Game Studio in game credits if the project is
  distributed commercially.
- Verification: static path/region/source review and `git diff --check`; no Godot run or
  visual inspection was performed. T045 runtime appearance and atlas crop remain open.

#### T045 visual revision — frame both pages with CrystalWitch sprites

- The user reported that the earlier small orb/palette use was visually too subtle.
- The two book pages now use paired nine-patch frames cropped from the CrystalWitch
  atlas, with the supplied violet button styling and darker purple page fills. The atlas
  remains unmodified; no book-menu layout is included in this free edition.
- Verification: static review of source regions (sheet is 351×304; both frame regions are
  within bounds) and `git diff --check`. No Godot run or rendered inspection was performed;
  final appearance and crop quality remain unverified under T045.

#### T045 correction — remove unsupported NinePatchRect property

- User reported runtime error for assigning `flip_h` on `NinePatchRect`.
- Removed that unsupported assignment. Each page keeps its own atlas region and placement;
  no horizontal flip is attempted.
- Verification: static source review and `git diff --check`; Godot was not rerun. T045
  runtime verification remains open.

#### T045 correction — CanvasLayer input handling

- User reported a Godot parse error because `_on_skill_tree_slot_input()` called `accept_event()` from `HealthHUD`, which extends `CanvasLayer` rather than `Control`.
- Replaced that call with `get_viewport().set_input_as_handled()`, which consumes the click after opening the Skill Tree.
- Verification: static source review and `git diff --check` only. Godot parse/runtime was not rerun; T045 remains open pending runtime verification.

#### T045 update — replace UI art and fit the complete tree on one spread

- The user replaced the earlier asset at the same UI location with the CraftPix animated
  magic-book pack under `assets/ui/craftpix-net-809047-free-animated-magic-book-pixel-art-asset-pack/`.
- `ui/skill_tree_layout.gd` now uses the pack's open-book crop for the resting spread,
  its Open/Close sheets for opening and closing, and the left/right page-turn sheets when
  switching Weapon and Character. The old scrolling region was removed; the graph takes
  the remaining spread height, and `ui/skill_tree_graph.gd` scales node size and placement
  from the available height so the full tree can fit without a second page.
- `ui/health_bar.gd` uses the first book frame from `Open_book.png` for the T toolbar icon.
  The user's imported assets are referenced only and remain unmodified.
- Static source review confirms no `ScrollContainer` remains in the Skill Tree builder,
  both tree graphs no longer request oversized fixed heights, and all three animation
  sheets are referenced. Node sizing accounts for vertical and horizontal gaps. `git diff --check` passes. No Godot parse, rendered-layout, input, or animation run was
  performed, so visual fit across resolutions and runtime animation remain unverified.
  T045 remains open for that runtime evidence; BUG-003 remains independently open.

#### T045 correction — confine content to one page and correct the book controls

- Skill Tree content is now placed entirely within the right-hand page safe area. The
  weapon graph is arranged in two columns on the narrower page; node scaling checks
  pairwise two-dimensional spacing and page edges.
- The toolbar book atlas region is cropped to the open-book frame and its TextureRect
  is expanded slightly beyond the icon bounds so the visible book better matches skill
  icon size. Weapon/Character tab transitions now use the opposite left/right sheets,
  reversing the previous direction.
- `git diff --check` passes. Godot rendering/input/animation was not run. The page-face
  fit, icon appearance, and corrected flip direction remain runtime-unverified; T045 stays
  open.

#### T045 correction — align the content to the left page face

- The user reported that the previous single-face content appeared shifted onto the wrong
  page. Moved the content container from the right page to the mirrored safe area on the
  left page; its width and vertical margins remain confined to that page face.
- Static layout coordinates place the container at 7%-47% of the book artwork width,
  leaving space before the center seam. No Godot rendering check was run, so visual
  alignment remains unverified and T045 stays open.

#### T045 visual correction — balance both tabs across the open spread

- The user supplied screenshots of both Weapon and Character tabs and reported that each
  looked shifted. The menu content box is now centered within the open-book artwork and
  uses equal left/right margins; the weapon tree again distributes its nodes across the
  wider spread. Header stats align at the right edge, and footer buttons are centered.
- Long section labels now wrap within the book content area instead of drawing past the
  page edge. The menu remains a single viewport view without scrolling.
- `git diff --check` passes. No Godot display check was run, so the screenshot-level
  alignment and wrapping still need runtime visual confirmation. T045 stays open.

#### T045 visual refinement — larger element choices and hover details

- The four pre-selection element nodes now use larger circles and larger elemental sprites.
  Selecting one still spends the existing skill point and shows its corresponding weapon tree.
- The tree body now has a left-side detail card and a wider graph area on the right. Hovering a
  skill, evolution, character, or element node updates the detail title and description.
  Base node icons and text were enlarged, with per-node graph sizing to keep the larger element
  choices distinct from regular skills.
- The source references the existing pixel element and spell icon assets; no new download is
  needed for this refinement.
- Static source review and `git diff --check` only. Godot rendering, hover input, selection,
  and readability at supported resolutions were not run. T045 remains open pending visual
  confirmation.

#### T045 refinement — fixed detail box, compact copy, and zoom controls

- The left details card has a fixed 176 px width and anchored content container; wrapped label
  text cannot change the box geometry. Detail copy uses a smaller font and clips inside the
  card if it exceeds its available height.
- Removed redundant Weapon-tree instruction/threshold headings and Character-tree prose from
  the graph area. Kept concise unlock/point guidance in the left card.
- Added fixed-size `−`, `+`, percentage, and reset controls; wheel zoom ranges from 65% to
  200%, and holding the middle mouse button pans the clipped graph. Normal and element nodes
  use fixed layout dimensions independent of their text; graph scaling uses those dimensions.
- Static source review and `git diff --check` only. No Godot UI, zoom, pan, hover, or layout
  test was run. T045 remains open pending visual/runtime confirmation.

#### T045 screenshot correction — contain header controls and center/reduce skill bar

- Screenshot review showed the zoom buttons overflowing the book's right edge, the left detail
  card crossing the center seam, and the HUD skill bar centered left of the viewport.
- Narrowed the content safe area symmetrically to 84% of the book artwork, moved zoom controls
  into a right-aligned row above the graph, and reduced the fixed detail-card width to 144 px.
  The page content clips at its safe-area bounds.
- Reduced skill slots from 38×36 to 35×33 px, tightened gaps/padding, and centered the bar
  around the viewport anchor.
- Static source review and `git diff --check` only. No Godot screenshot/run was made, so final
  menu alignment and skill-bar size/position remain runtime-unverified; T045 remains open.

#### T045 follow-up — keep the details card on the left page

- Review of the supplied screenshot showed the 144 px detail card still crossed the book seam.
  Reduced its fixed width to 120 px so it stays within the left leaf with a small inner margin;
  the adjacent graph retains the right leaf.
- Static source review and `git diff --check` only. The final Godot render and viewport alignment
  remain unverified; T045 remains open.

#### T045 screenshot correction — center the skill bar after HUD canvas scaling

- The HUD `CanvasLayer` in `ui/hud.tscn` has an X scale of 1.5. A 0.5 local anchor therefore
  rendered at 0.75 of the viewport width, matching the right-shifted skill bar in the screenshot.
  The bar now inverse-maps the viewport center through the canvas transform and uses exact half-
  width offsets, so the reduced bar's frame and slots share the actual viewport center.
- Renamed the expanded HUD controller and UID sidecar from `health_bar.gd` to `player_hud.gd`,
  updated its global class name, and updated the scene's script path while retaining the UID.
- Static source/reference review and `git diff --check` only. No Godot render or input playtest was
  run; the visual result remains unverified and T045 remains open.

#### T045 parser correction — query viewport size from CanvasLayer

- The user reported a parser error because `get_viewport_rect()` is unavailable on `CanvasLayer`.
  Replaced it with `get_viewport().get_visible_rect().size.x` before inverse-mapping the viewport
  center.
- Static source review and `git diff --check` only. Godot parsing and visual alignment remain
  unverified; T045 remains open.

#### T045 screenshot refinement — nudge the selected weapon tree right

- Added a 4% graph-width horizontal content offset for the selected weapon tree only; node and
  link geometry move together, while the initial element selection and Character tree retain
  their existing positions.
- Static source review and `git diff --check` only. Godot rendering/zoom behavior was not run;
  visual placement remains unverified and T045 remains open.

#### T046 request — Dark Fairy boss HUD top-center placement

- Static inspection found the boss bar and phase label already use horizontal center anchors, but
  both use bottom-edge vertical anchors. The requested top-center adjustment would change only
  `BossHUD/Bar` and `BossHUD/Name` offsets in the Duy-owned `darkfairy.tscn` scene.
- The user-provided runtime screenshot shows `DARK FAIRY / PHASE 1` rendered over the bottom skill
  bar, consistent with the scene's bottom anchors. The boss-specific progress bar is obscured by
  the same lower HUD area in this crop.
- No Dark Fairy scene change has been made. Duy owner approval is pending under the project
  constitution. This is screenshot evidence from the user's game, not a local Godot playtest; the
  proposed top-center placement remains unimplemented and unverified.

## Focused player stair traversal follow-up (T047)

- Implemented a player-only bounded step-up in `scenes/player/player.gd`. It only runs when
  grounded horizontal movement is blocked, and accepts a clear raised path with a walkable
  landing no more than 0.75 world units above the starting floor. It leaves `BaseCharacter`,
  enemies, map/GridMap colliders, stair meshes, navigation, and T044 visibility logic unchanged.
- Godot 4.7.2 F6 launch of `levels/level_1/basement_full.tscn` succeeded and showed the player
  and HUD, which confirms the modified player script parses and the scene starts. The interactive
  traversal attempt was stopped by physical Escape before ascent/descent could be confirmed.
- **Not verified:** climbing/descending the B1/B2 stair, wall blocking, unsupported-edge behavior,
  ordinary movement, or jump/landing regression. No collision-debug traversal or reviewer
  agreement is claimed. T047 remains open until those runtime checks pass.
- `git diff --check` passes; Git reported only CRLF/LF normalization warnings for the
  documentation files.

## Focused player sword and status FX follow-up (T048)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, who requested this player combat/skill visual slice.
- In scope: default visibility for the existing back-mounted `Direction/Blade`; hiding/restoring it for attack and skill lifecycles; status visuals at the existing player-owned burn/slow/freeze application sites; reading the user-added PVFX grid sheets through their manifests; reusing the project Pixelfx library for the slow indicator.
- Out of scope: enemy status/damage/movement logic in Duy-owned `scripts/enemy.gd`; changing skill durations/damage; replacing `effects/slash.tscn`, `effects/slash.gd`, slash sheets, `BattleVFX.shield`, or `BattleVFX.emberline_ring`; unrelated combat or map work.
- Acceptance: sword is visible by default at its current back mount, hidden during attacks/skills and restored when each action ends; burn/slow loops are attached to the affected enemy and end after the existing status duration; freeze plays a one-shot; reapplication refreshes rather than stacking duplicates; gameplay status mechanics remain unchanged.
- Checks: source/path/manifest review and `git diff --check`. Runtime Godot visual, input and skill checks are not requested in this turn and will remain NOT RUN.
- Unresolved questions/cross-owner approvals: none for the bounded player-owned call sites. No Duy-owned enemy implementation file or shared system is in scope.

### Implementation and static evidence (2026-11-09)

- `scenes/player/player.tscn` enables the existing `Direction/Blade`; the pre-existing transform places it behind the character. `scenes/player/states/skillstate.gd` now owns suppression for active casts and restores it in `_exit()`. Thrown skills rely on the existing projectile-owned suppression; the skill state no longer duplicates that suppression or clears it at the end of the throw animation.
- `scenes/player/player.gd` calls the VFX helper after the existing burn, slow and freeze application calls. The enemy damage, movement and status-duration methods remain unchanged.
- `scenes/player/battle_vfx.gd` reads the PVFX grid manifests, creates billboard `AnimatedSprite3D` loops attached to the target, refreshes loop timers by name, and plays the one-shot PVFX freeze encase. The slowed target also gets the exported Pixelfx clock indicator.
- Referenced user-added files, all preserved unchanged: `effects/status/burning-aura/lit/grid/sprite-sheet.png` and `manifest.json`; `effects/status/frozen-chill/lit/grid/sprite-sheet.png` and `manifest.json`; `effects/ice/freeze-encase/lit/grid/sprite-sheet.png` and `manifest.json` under `assets/effects/pvfx-foundry-thirteen-spritesheets/`.
- Kept Pixelfx exports: `assets/effects/pixelfx/status/slowed/slowed.png` and `slowed.json`. Candidate preview images and unused status exports generated during selection were removed.
- Static review confirms the paths and manifest schema match the loader. `git diff --check` passes; Git reports only the existing documentation line-ending normalization warning. No test was added or run.
- **NOT RUN:** Godot import/parse, in-game sword visibility and hide/restore, VFX scale/placement, status refresh/expiry, or enemy combat playtest. T048 remains open pending visual and lifecycle runtime evidence. No teammate/reviewer sign-off is claimed.

## Focused floating player sword follow-up (T049)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, based on the user's clarification that the existing sword should look suspended and move gently rather than remain rigid.
- In scope: add subtle bobbing and angular sway to the existing player-only sword scene, relative to its current mount/rest transform.
- Out of scope: changing the sword asset, its mounting position, player facing, attack/skill visibility suppression, character animation, or shared `BaseCharacter` behavior.
- Acceptance: the visible sword floats and rocks smoothly around its current back-mounted pose; existing hide/restore behavior is unchanged.
- Checks: inspect the script's captured rest transform and animation offsets; `git diff --check`. Godot import/parse/runtime visual tuning will remain NOT RUN unless requested.
- Cross-owner approvals: none; the sword scene is player-owned and is only instanced by the player.

### Implementation and static evidence (2026-11-09)

- `scenes/player/weapon/blade.tscn` now attaches a player-weapon-specific floating script to the existing sword root.
- `scenes/player/weapon/floating_blade.gd` captures the root's instance/rest position and rotation in `_ready()`, then adds a low-amplitude vertical sine bob and two gentle angular sway components in `_process()`. This preserves the mount transform and doesn't edit the visibility state.
- The blade scene is only referenced from `scenes/player/player.tscn`; no enemy or other shared weapon instance is affected.
- Tracked cache `.godot/uid_cache.bin` changed during this workspace update (429,747 to 490,208 bytes). It was not manually edited or reverted, preserving the existing project cache; no Godot process was running during final inspection, so the cache writer/source is unknown.
- `git diff --check` is the static whitespace check. **NOT RUN:** Godot parse/import, playtest, visual tuning, or attack/skill hide/restore regression. T049 remains open until the sword motion is inspected in game; no reviewer agreement is claimed.

## Focused player dash trail follow-up (T050)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for the player dash presentation requested by the user.
- In scope: leave short-lived afterimages made from the player's actual current `Sprite3D` pose during the existing dash state, and reuse the user-added PVFX `smoke/dash-dust` effect to reinforce the ground trail.
- Out of scope: dash movement, duration, cooldown, invincibility, collision, enemy behavior, shared character movement, slash effects, and other player VFX.
- Acceptance: a short tinted trail follows dash motion in the selected direction, then fades cleanly when the dash ends; the actual player sprite and existing animation remain the source of the afterimages.
- Candidate review: PVFX `arcane/blink-dash` and `smoke/dash-dust` sheets/manifests were inspected. Pixelfx `status/haste` was rendered and inspected; its exported afterimages depict a generic humanoid that does not match the game's fox player, so the plan uses snapshots of the real player sprite with the existing PVFX dust instead.
- Checks: inspect the dash-state lifecycle, sprite snapshot properties, referenced PVFX frames/durations, and `git diff --check`. Godot runtime visual, direction and lifecycle review is NOT RUN unless requested.
- Existing working-tree changes to preserve: tracked `.godot/uid_cache.bin` and `levels/level_1/stage_1.tscn`; user-added `assets/effects/pvfx-foundry-thirteen-spritesheets/`, the existing Pixelfx slow exports, and `scenes/player/weapon/floating_blade.gd.uid`. T050 will not modify or clean them.

### Implementation and static evidence (2026-11-09)

- `scenes/player/states/dash.gd` starts one trail burst, emits player-pose snapshots at roughly 45 ms intervals while dash state is active, and emits a final snapshot when the state exits. Dash movement values and state transitions are unchanged.
- `scenes/player/battle_vfx.gd` duplicates the current `Sprite3D` frame into a world-fixed, cool-tinted afterimage and fades it over 0.22 seconds. It also plays the user-added `smoke/dash-dust` PVFX sheet once at dash start and rotates it to the projected dash direction when a camera is available.
- Static asset check: PVFX `smoke/dash-dust` sheet and manifest exist; manifest has 13 non-looping frames, 68×32 canvas, 780 ms total. The `arcane/blink-dash` candidate has 22 frames / 1320 ms and was not selected because the repeated body-vanish/reappear burst is less suitable than a short ground trail during this dash.
- Pixelfx `status/haste` was rendered and inspected; its embedded generic humanoid afterimages do not match the Foxy sprite, so they were not reused. The actual player sprite is the afterimage source.
- No enemy, shared character, slash, skill, or dash gameplay code was changed. **NOT RUN:** Godot parse/import, in-game direction/scale/opacity, movement trail, and afterimage cleanup checks. `git diff --check` remains the static whitespace check. T050 remains open pending runtime observation; no reviewer agreement is claimed.

## Dash trail visibility tuning (T051)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, based on the user's feedback that the T050 trail was too faint.
- In scope: strengthen the existing afterimage trail by raising opacity, sampling poses more frequently, extending its short fade, and slightly enlarging/brightening the existing dash dust.
- Out of scope: trail route/placement, dash movement speed/duration/cooldown, invincibility, collisions, and other effects.
- Acceptance: the trail is clearly readable during dash while still fading shortly after and not hiding the player.
- Checks: inspect the adjusted values and `git diff --check`. Godot visual/occlusion review remains NOT RUN unless requested.
- Existing workspace changes from T050 and earlier remain preserved; this tuning only touches the player dash/VFX source and task records.

### Implementation and static evidence (2026-11-09)

- Reduced afterimage spacing from 45 ms to 32 ms; raised its starting alpha from 0.34 to 0.62 and fade time from 0.22 s to 0.28 s.
- Increased the existing dash-dust scale from 0.22 to 0.30 and alpha from 0.70 to 0.90.
- Dash motion and timing are unchanged. `git diff --check` is the static whitespace check. **NOT RUN:** Godot visual/occlusion tuning; the final strength and overlap with the Foxy sprite remain unverified. T051 remains open pending that observation; no reviewer agreement is claimed.

## Dash afterimage alpha blending fix (T052)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, responding to the user's report that no afterimages were visible.
- Static finding/hypothesis: `scenes/base_character.tscn` sets the source `Sprite3D.alpha_cut = 1`. T050 duplicates this sprite, then sets `modulate.a` below 1. Godot documents mode 1 as `ALPHA_CUT_DISCARD`, which accepts only fully transparent or opaque pixels; this likely removes the partially transparent copies. Standard blending is mode 0 ([Godot `SpriteBase3D` docs](https://docs.godotengine.org/en/stable/classes/class_spritebase3d.html#enum-spritebase3d-alphacutmode)).
- In scope: disable alpha-cut only on temporary dash afterimage copies.
- Out of scope: the original Foxy sprite's alpha-cut mode, dash timing/movement, afterimage tint/density, dust, other VFX.
- Acceptance: temporary trail copies can render their configured partial opacity and fade; source player sprite rendering is unchanged.
- Checks: inspect the alpha mode assignment and `git diff --check`. Godot runtime confirmation is NOT RUN unless requested; this remains a likely static cause until observed in game.
- Existing unrelated workspace modifications remain preserved.

### Implementation and static evidence (2026-11-09)

- `scenes/player/battle_vfx.gd` now sets `SpriteBase3D.ALPHA_CUT_DISABLED` on each duplicated afterimage before applying its partial alpha. The source player's alpha-cut mode remains unchanged.
- This matches the documented mode values: 0 blends translucency; 1 discards partially transparent pixels. `git diff --check` is the static whitespace check.
- **NOT RUN:** Godot runtime confirmation that the copies now appear and fade as intended. T052 remains open until that visual check; no reviewer agreement is claimed.

## Dark Fairy health-bar style follow-up (T053)

### Acceptance and review boundary recorded before implementation

- Owner: Duy. The user reports Duy approved this style synchronization; this is recorded as a relayed approval, not direct reviewer sign-off.
- Static comparison: regular enemies use `TextureProgressBar` with `assets/ui/kenney_ui-pack/PNG/Red/Default/button_rectangle_flat.png` for both under/progress textures, dark `tint_under`, `texture_filter = 1`, and nine-patch stretch margins of 4 px. Dark Fairy currently uses a plain `ProgressBar`.
- In scope: apply those visual settings to the existing boss bar and update only its typed reference in `darkfairy.gd`.
- Out of scope: changing the existing boss bar's current size/placement, the phase label, health values/update logic, other boss visuals/behavior, the shared enemy health-bar scene, or any unrelated modifications already present in `darkfairy.tscn`.
- Acceptance: boss health bar has the same red textured fill, dark backing and nine-patch frame as regular enemies, while its existing boss health tracking remains intact.
- Checks: compare style properties/resource paths and `git diff --check`. Godot visual/runtime check remains NOT RUN unless requested.

### Implementation and static evidence (2026-11-09)

- `scenes/enemies/darkfairy/darkfairy.tscn` now uses `TextureProgressBar` and the same Kenney red texture, dark backing tint, texture filter, z-index, and 4 px nine-patch settings as `scenes/ui/enemy_health_bar.tscn`. The boss-specific width and current anchor/offset values are retained.
- `scenes/enemies/darkfairy/darkfairy.gd` now types `boss_bar` as `TextureProgressBar`; its existing visibility and health value updates are unchanged.
- User-reported Duy approval was received for this style synchronization. No direct teammate review or runtime acceptance is claimed.
- `git diff --check` is the static whitespace check. **NOT RUN:** Godot import/parse or visual comparison in game; T053 remains open until the top-center boss bar is observed with the same appearance as regular enemy bars.

## Player ultimate cinematic follow-up (T054)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for player combat and skill presentation requested by the user.
- In scope: pause the scene tree while a temporary always-processing controller zooms only by changing the current camera FOV, without rotating or translating it; show the Pixelfx black/white `impacts/impact-frame` with an elemental accent and the current ultimate title; restore camera transform/FOV and unpause before invoking the existing ultimate once.
- Out of scope: camera-rig edits, ultimate damage/timing/gameplay changes, input mappings, enemy behavior, slash/ice-shield implementations, and all pre-existing working-tree changes.
- Acceptance: the captured valid skill ID casts once after the cinematic; a missing camera falls back to immediate casting; early exit restores the camera and pause state.
- Checks: inspect cast gating/capture, always-process override, camera and pause cleanup, title/element mapping, Pixelfx pause-aware animation and `git diff --check`. Godot playtest of camera framing, all ultimate labels/elements, cast-once timing and cleanup remains NOT RUN unless requested; no runtime acceptance will be claimed from static review.

### Implementation and static evidence (2026-11-09)

- `scenes/player/player.gd` gates ultimate input on rage/cooldown/unlock state, captures the selected skill ID, prevents duplicate cut-ins, and starts the existing `cast_ultimate()` only after successful completion. A missing camera/current scene falls back to the existing cast without pausing; the captured ID prevents a paused selection change from redirecting the skill.
- `scenes/player/ultimate_cinematic.gd` pauses the tree, runs with `PROCESS_MODE_ALWAYS`, orbits a full turn while moving closer and narrowing FOV, then shows the exported black/white impact-frame with an elemental accent and the existing Vietnamese ultimate title. It zooms back, restores the exact saved camera transform/FOV and previous pause state, then emits one completion signal. Early abort/exit restores pause and camera state.
- `scenes/player/battle_vfx.gd` adds an opt-in paused Pixelfx `impacts/impact-frame` call using a dedicated always-processing CanvasLayer between the cut-in graphics and title. Normal impact calls and other VFX keep their existing overlay/lifecycle.
- Added `assets/effects/pixelfx/impacts/impact-frame/impact-frame.png` and `impact-frame.json` from the local Pixelfx renderer. The catalog lists this as a 0.3 s, 320×180, 10-frame black/white anime impact; its contact sheet was rendered and inspected. The Pixelfx source `LICENSE` and `NOTICE.md` remain in the existing library checkout.
- Static source review covered the eight skill names/four element colors, input gating/captured ID, camera orbit/zoom and exact restore, pause cleanup, and pause-aware impact lifecycle. `git diff --check` completed without whitespace errors; Git reported line-ending normalization warnings for the already modified Markdown files.
- **NOT RUN:** Godot parse/import, playtest, visual framing/readability, all eight title/element combinations, skill cast-once behavior, or forced interruption cleanup. Runtime behavior remains unverified and T054 stays open; no teammate review or agreement is claimed.

## Front-facing ultimate cut-in pose (T055)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for the player-facing presentation follow-up requested by the user.
- Static finding: BaseCharacter.DIRECTION_YAW maps down to yaw 0; the code comments define local +Z as the front and the camera as toward +Z. player_anims.tres contains idle_down (front-facing frames 16 and 20). While the tree is paused, BaseCharacter's physics-driven animation/direction synchronization does not run.
- In scope: temporarily change the player to direction = down plus idle_down at cut-in start, while saving pending direction and current animation playback/frame state; restore them before unpausing on both completion and abort.
- Out of scope: modifying the animation library/spritesheet, ordinary direction selection or state machine behavior, ultimate gameplay/timing, and camera motion.
- Acceptance: the player faces the camera during the cut-in; the prior direction and exact animation state resume when the cut-in finishes or aborts.
- Checks: inspect idle_down mapping, saved/restored state and git diff --check. Godot visual/playback restoration checks from varied directions and animations remain NOT RUN; no runtime acceptance will be claimed from static review.

### Implementation and static evidence (2026-11-09)

- scenes/player/player.gd now captures current/pending direction, AnimationPlayer animation name/position/active/playing state, and Sprite3D frame/flip. It temporarily sets both direction values to down, applies the down-facing Direction transform, and starts idle_down at its first frame. Restore re-applies the saved directions and resumes/seeks the prior animation (or restores the saved sprite frame/flip if no active animation existed).
- scenes/player/ultimate_cinematic.gd requests that temporary pose before pausing and restores it from the same camera/pause cleanup path on completion or abort, before the game unpauses.
- Static review: BaseCharacter maps down to yaw 0/front local +Z; player_anims.tres maps idle_down to front-facing frames 16 and 20; BaseCharacter's direction/animation synchronization is physics-driven and therefore does not update during tree pause. The animation state restore uses AnimationPlayer.current_animation_position and seek(..., true), supported by the [Godot AnimationPlayer docs](https://docs.godotengine.org/en/stable/classes/class_animationplayer.html).
- git diff --check passes. NOT RUN: Godot parse/import or visual checks with the player beginning from varied directions/actions, front visibility during the zoom-only cut-in, and resumed animation behavior. T055 remains open pending runtime verification; no reviewer agreement is claimed.
## Ultimate camera zoom-only refinement (T056)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for the player cinematic refinement requested by the user.
- In scope: remove the orbit and camera translation from the existing paused cut-in; animate only Camera3D FOV in and out, preserving the saved transform/FOV restoration and all impact/title/player-pose behavior.
- Out of scope: camera-rig changes, player facing/animation, impact/title art, pause timing, ultimate casting or gameplay behavior.
- Acceptance: camera position and orientation remain unchanged while FOV zooms toward the player, then returns to the original value before casting; no rotational or positional camera shake occurs.
- Checks: inspect the camera update methods for FOV-only changes and cleanup for exact camera restore, then git diff --check. Godot visual checks for framing and stability remain NOT RUN; no runtime acceptance will be claimed from static review.
- This user refinement supersedes the orbit requested in the original T054 implementation; the earlier T054 and T055 implementation notes describe the prior state, while T056 records the current zoom-only behavior.

### Implementation and static evidence (2026-11-09)

- scenes/player/ultimate_cinematic.gd removes the camera orbit, camera position changes, and look_at calls from the zoom methods. The cut-in now changes only FOV, narrowing it to 68% of the saved value and then easing it back; the originally saved full camera transform/FOV is still restored during completion/abort cleanup.
- T054 and T055's current task acceptance now describes zoom-only behavior. Their earlier implementation notes are historical; this T056 refinement supersedes their prior orbit behavior.
- Static review confirmed the zoom methods only write Camera3D.fov and do not change position, rotation, or basis. git diff --check passes.
- NOT RUN: Godot parse/import or visual playtest for zoom strength, camera framing/stability, exact return, and impact/title readability. T056 remains open pending runtime review; no reviewer agreement is claimed.

## Skill Tree size follow-up (T057)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for the Skill Tree presentation follow-up requested by the user.
- In scope: increase the open-book page and graph footprint, then tune the available graph/node sizing so weapon and character trees read larger and wider. Preserve the existing book controls, detail card, tab and allocation interactions, pan/zoom, and all progression/gameplay behavior.
- Acceptance: both trees occupy substantially more of the available spread and their nodes/icons are more readable without clipping, overlap, or obscuring controls/details across supported resolutions.
- Checks: inspect responsive sizing/layout and existing allocation callback preservation, then `git diff --check`. Godot visual/input checks at representative resolutions remain NOT RUN; no runtime acceptance or reviewer agreement will be claimed.

## Lightning enemy status VFX follow-up (T058)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for player combat/skill presentation requested by the user.
- In scope: give lightning elemental hits, active lightning skills and lightning ultimates an electric status visual through the local Pixelfx `lightning/electrified` effect and shared status presentation code. Keep `apply_skill_freeze` logic and current durations intact, keep ice freeze art, and let repeated status refreshes reuse the existing sprite/timer.
- Acceptance: lightning freeze/stun remains mechanically unchanged but presents as electricity; ice continues to present as ice; no duplicate electric status sprites are stacked.
- Checks: inspect all lightning freeze call sites, shared status refresh behavior, and exported asset/metadata paths, then `git diff --check`. Pixelfx preview review is planned before selection; Godot import/playtest, visual scale and status lifecycle remain NOT RUN. No runtime acceptance or reviewer agreement will be claimed.

### Implementation and static review (2026-11-09)

- `ui/skill_tree_layout.gd` now sizes the book spread to a wider 1.58 aspect ratio within 96% viewport bounds, expands the page content from 84% to 90% of book width and from 80% to 84% of height, adjusts the description-card width responsively, reduces the graph/card gap, and opens the graph at 110% zoom. The existing tabs, graph callbacks, node positions, zoom/pan controls and allocation APIs are unchanged.
- `scenes/player/battle_vfx.gd` adds a refreshable `BattleStatusElectrified` sprite using `lightning/electrified`; it uses the shared duration timer and loop-frame loader so repeat hits refresh the effect rather than add another sprite.
- `scenes/player/player.gd` routes elemental lightning hits, active lightning chain/strike/storm skills and lightning ultimates through the electric visual. The existing freeze durations and calls to `apply_skill_freeze` remain unchanged. Ice skills keep the default `frozen` visual.
- Added `assets/effects/pixelfx/lightning/electrified/electrified.png` and matching JSON metadata from the local Pixelfx catalog. The inspected candidate is a 60-frame, 108×92, 2-second electric silhouette/arcing loop; its contact sheet visibly shows blue-white lightning around a character. The existing Pixelfx source library and its license/notice are unchanged.
- Static source review covered responsive book/page bounds, all lightning freeze-status call sites, the existing refresh timer, and asset paths. `git diff --check` is the whitespace check. Godot import/parse, small/large viewport appearance, allocation interaction, and enemy VFX scale/expiry are NOT RUN. T057/T058 remain open pending runtime visual/lifecycle review; no reviewer agreement is claimed.

## Player HUD combat feedback follow-up (T059)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for Player HUD and combat presentation.
- In scope: expose truthful ultimate readiness, compact dash/parry cooldown feedback, current durations for already-existing attack/speed buffs and ice shield, and a pulsing warning at low health. Do not alter input mappings, gameplay values, cooldown rules, buff/shield rules, or Skill Tree behavior.
- Acceptance: displayed readiness and remaining times follow the existing player state; active-effect chips hide when their effect ends or shield is consumed; the low-health warning appears only for a living player at one-third maximum health or less; the HUD fits supported viewport sizes without obscuring combat.
- Checks: review state-to-HUD wiring, timer countdown/expiry, current key labels and slot placement, then `git diff --check`. Godot parse/import, visual layout, and runtime input/status behavior remain NOT RUN. No runtime acceptance or reviewer agreement will be claimed.

### Implementation and static review (2026-11-09)

- `ui/hud.tscn` now shows the rage text alongside its bar rather than keeping it hidden. The label reports ultimate-ready only when an ultimate is selected, rage is full, and its cooldown is zero.
- `ui/player_hud.gd` expands the bottom bar with compact Shift/Dash and L/Parry slots; each shows readiness or its fractional cooldown. It also adds a pulsing `MÁU THẤP` label at or below one-third health and a compact status strip for current attack/speed buffs and the ice shield.
- `scenes/player/player.gd` tracks display-only remaining times for the current temporary buffs and shield. The HUD reads the existing dash/parry timers, buff values, ultimate cooldown, rage and shield count. Input bindings and all gameplay values/timers remain unchanged.
- Static review matched the displayed actions to the existing `project.godot` bindings (Shift dash, L parry, U skill, I ultimate), verified low-health threshold and status expiry/consumption wiring, and checked that the eight-slot bar uses compact defense slots. `git diff --check` is the whitespace check.
- NOT RUN: Godot parse/import, viewport/layout inspection, input behavior, buff countdown, cooldown readiness, or low-health animation in game. T059 remains open pending runtime review; no teammate/reviewer agreement is claimed.

## Player HUD presentation polish (T060)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for Player HUD and combat presentation.
- Scope: `ui/player_hud.gd` and `ui/hud.tscn`. Keep the rage meter but remove numeric rage percentages from visible labels/tooltips; compact the skillbar and separate Dash/Parry into their own icon-bearing defense group; add a pulsing, soft red vignette confined to the screen edges while the living player is at one-third health or less.
- Acceptance: no rage percentage remains in HUD text/tooltips; elemental skills plus the ultimate/tree remain in the main group while Dash/Parry are boxed separately and their icons remain legible during cooldown; the vignette tracks the existing low-health threshold, disappears after recovery or death, and does not cover the playfield center.
- Preserve: input mappings, cooldowns, skill selection, health rules, and Skill Tree behavior. No cross-owner system is changed.
- Checks: inspect bar grouping/sizing, icon rendering and cooldown overlay order, percentage-free rage text, shader edge falloff and low-health visibility; run `git diff --check`.
- NOT RUN before implementation: Godot parse/import, visual review at supported viewport sizes, and runtime threshold/pulse behavior. No reviewer agreement is implied.

### Implementation and static review (2026-11-09)

- `ui/hud.tscn` now initializes the rage label without a percentage. `ui/player_hud.gd` uses only `NỘ KHÍ` or `TUYỆT KỸ SẴN SÀNG`; the ultimate tooltip reports a text state instead of numeric rage.
- The four active-skill slots, ultimate and Skill Tree remain in the smaller main group. Dash and Parry occupy a separately styled adjacent defense group; their Shift/L badges, generated pixel icons and cooldown timers have dedicated layout. Cooldowns remain sourced from the existing player timers.
- A full-viewport shader vignette uses a soft 12% edge falloff and low-alpha pulse. Its CanvasLayer uses identity transform so the HUD's horizontal scale does not stretch the screen filter. Both the warning and vignette follow the existing living-player one-third-HP threshold and hide while Skill Tree is open.
- Static review confirmed all rage text/tooltips are percentage-free, slot arrays retain index mapping, defense icon IDs match their calls, and the vignette visibility is gated by health and Skill Tree state. `git diff --check` reports no whitespace errors; Git emits only existing Markdown line-ending normalization warnings.
- NOT RUN: Godot parse/import and in-game viewport, icon, cooldown, edge-filter and pulse verification. T060 remains open pending runtime review; no reviewer agreement is claimed.

## Player HUD readability and menu ordering (T061)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for Player HUD and Skill Tree presentation.
- Scope: reduce the active-status chip font/padding and rage-label font; move the existing Skill Tree into a dedicated menu CanvasLayer that ranks above HUD, boss HUD, low-health vignette and cinematic/VFX layers. Define one shared layer value for gameplay menus so later menu scenes can use the same topmost ordering.
- Acceptance: buff/rage text is smaller but readable and uncut; the Skill Tree menu renders above all current gameplay HUD/effect layers, opening hides the gameplay HUD and closing restores it; no Duy-owned boss layer or gameplay behavior is edited.
- Checks: inspect font/padding overrides, the parent CanvasLayer assignment, `set_skill_tree_open` visibility flow, all in-project gameplay CanvasLayer values and `git diff --check`.
- NOT RUN before implementation: Godot parse/import and runtime visual stacking checks. The repository currently contains the Skill Tree as the only player-facing gameplay menu scene; no reviewer agreement is implied.

### Implementation and static review (2026-11-09)

- `ui/player_hud.gd` reduces active-status labels to 7 px with 2 px chip margins and 3 px spacing. The HUD exports `MENU_CANVAS_LAYER = 100` as the shared ordering value and toggles the dedicated menu layer while hiding/restoring gameplay HUD children.
- `ui/hud.tscn` moves `SkillTree` beneath a hidden `SkillTreeLayer` CanvasLayer at layer 100 and reduces the RageLabel font from 10 to 8.
- `ui/skill_tree_layout.gd` assigns its parent menu CanvasLayer to the shared layer value and now walks ancestors to find the HUD visibility callback after reparenting. The existing menu is above HUD 1, vignette 2, Dark Fairy BossHUD 3, Pixelfx 21 and ultimate cinematic layers 20/22. No Duy-owned layer was edited.
- Static source search found Skill Tree is the only player-facing gameplay menu scene; all menu references use the new parent path or ancestor callback. `git diff --check` reports no whitespace errors, with a CRLF normalization warning for this validation file.
- NOT RUN: Godot parse/import or runtime menu/HUD stacking and font readability at supported viewport sizes. T061 remains open pending visual review; no reviewer agreement is claimed.

## Wind ultimate redesign (T062)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for Player combat, skills and Skill Tree.
- Scope: preserve the `ultimate_wind_2` ID and replace only its Wind-form behavior, presentation name and SP threshold. Add a dedicated PlayerState for collision-aware movement, reuse current Wind dash/VFX and enemy slow/damage systems, and clear only unlocked Wind active-skill cooldowns on completion. Other forms and `ultimate_wind_1` remain outside the change.
- Acceptance: the 10-SP “Trăng Tối” ultimate circles the nearest living enemy (or its cast point when none is nearby) for 3.6 seconds, repeatedly damages and slows enemies along its path, blocks both Player hurt-area and state damage routes while active, returns to normal movement, and resets unlocked Wind active-skill cooldowns without resetting the ultimate cooldown.
- Checks: inspect threshold and ID preservation, state registration/entry/exit, normal collision-aware movement, repeat pulse coverage, immunity cleanup, cooldown reset and title/HUD mappings; run `git diff --check`.
- NOT RUN before implementation: Godot parse/import or runtime unlock, movement/collision, immunity, damage/slow and cooldown tests. T062 must remain open until the Godot playtest; no reviewer agreement is implied.

### Implementation and static review (2026-11-09)

- `ultimate_wind_2` keeps its existing ID and 18-second ultimate cooldown. Its Skill Tree threshold is now 10 SP; other forms and Wind ultimate 1 retain their previous thresholds and behavior. Skill Tree, Player HUD, cinematic title and concept record use “Trăng Tối”.
- The dedicated `WindUltimateState` uses Player's existing collision-aware `_update_movement()` path for a 3.6-second, 2.5-rotation dash around the nearest living enemy within 8m, tracking that target while alive; without one, the cast position is the orbit center. Existing afterimage/trail, slash and Wind burst effects are reused.
- Pulses run every 0.32 seconds, hit enemies within 3.2m for current attack damage, and apply the existing 50% slow for 0.55 seconds. Repeated ultimate pulses do not refill the Rage meter they just spent. `is_invulnerable` and `invincible` are set before entering the state and both are cleared on exit; the blade suppression is also paired on entry/exit.
- On completion, only cooldown entries for unlocked `active_wind_1` through `active_wind_4` are cleared. The 18-second ultimate cooldown remains active. The existing FSM idle state restores normal input/movement.
- Static inspection confirmed the registered state name matches the lookup, movement velocities flow through Player's stair-aware collision method, `ultimate_wind_2` references retain the ID, and the title/SP mappings are consistent. `git diff --check` reports no whitespace errors; Git emits Markdown CRLF-to-LF normalization warnings for the implementation changelog and this validation file.
- NOT RUN: Godot parse/import or in-game unlock, trajectory/collision, pulse damage/slow, immunity, cleanup, cooldown and Rage checks. T062 remains open pending the required playtest; no reviewer agreement is claimed.

## Skill Tree alignment and ultimate presentation (T063)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for Skill Tree and Player combat presentation.
- Scope: adjust the existing graph viewport/layout and status-chip presentation; add a temporary element-colored full-screen glow and Player neon shimmer that begin after an ultimate cinematic and end with the corresponding ultimate effect. Preserve ultimate gameplay rules and restore the exact prior Player sprite material. Keep slash and ice-shield VFX untouched; no cross-owner system is in scope.
- Acceptance: the visible Skill Tree nodes/links are centered without clipping across supported aspect ratios; buff chips are compact but legible; each ultimate starts with its matching colored screen/player treatment only after its cut-in, then removes it at the effect end and restores all prior sprite state, including Wind 2 cleanup and scene/player exit.
- Checks: inspect graph transform/viewport bounds, chip font/padding, element palette mapping, presentation duration and cleanup paths for every ultimate; run `git diff --check`.
- NOT RUN before implementation: Godot parse/import, Skill Tree visual review at supported aspect ratios, and in-game ultimate timing/color/material restoration. T063 must remain open pending runtime visual review; no reviewer agreement is implied.

### Implementation and static review (2026-11-09)

- `SkillTreeGraph` now allows graph nodes to render outside its viewport clip, and `SkillTreeLayout` applies a responsive right offset so the node cluster moves toward the center of the open page. Page content still clips at the book-page bounds. Buff chips are reduced from 7 px to 6 px, with 1 px padding and 2 px spacing.
- Every ultimate starts a temporary presentation when `cast_ultimate()` runs, which occurs after the existing cinematic's finished signal. The fullscreen CanvasLayer at 23 uses a pulsing screen shader tinted wind teal, fire coral, ice cyan or lightning yellow; the player's existing Sprite3D receives a time-varying neon shader overlay. Each skill uses a presentation duration aligned to its visible effect (Wind 2 uses its 3.6-second state). Fade-out reaches zero, the previous sprite material overlay is restored, and death, Wind-state completion or Player tree exit cleans up the presentation.
- A Pixelfx catalog candidate (`holy/blessing`) was rendered and inspected; it uses a fixed gold beam and actor preview, so it did not fit the requested per-element screen tint and sprite-following shimmer. No Pixelfx export or shared slash/ice-shield code was changed; the requested color treatment is implemented with local shaders.
- Static source review confirmed the menu remains at CanvasLayer 100, the glow is at layer 23, all eight ultimate IDs reach the existing cast path, and the material restoration checks only replace the shader overlay installed by this effect. `git diff --check` reports no whitespace errors; Git emits Markdown CRLF-to-LF normalization warnings for the implementation changelog and this validation file.
- NOT RUN: Godot parse/import, graph clipping/clickability at supported aspect ratios, and in-game element colors, visual intensity, fade timing and cleanup. T063 remains open pending runtime visual review; no reviewer agreement is claimed.

### User clarification — outline-only player neon (2026-11-09)

- The user clarified that the player treatment must follow the sprite silhouette, not tint a full second copy of the sprite. The accepted appearance is a thin, pulsing elemental contour outside the alpha silhouette; the original sprite fill/colors stay unchanged. The fullscreen elemental glow remains unchanged.
- `ultimate_neon.gdshader` now compares neighboring alpha samples and emits only where a transparent pixel borders the current frame's opaque player silhouette. `player.gd` updates the sampled frame rectangle as the sprite animation changes and continues restoring the saved material overlay on completion/exit.
- Static review checked that the shader discards interior pixels, clamps samples to the active sprite-sheet frame, and applies the elemental color/intensity only to the contour. `git diff --check` remains the whitespace check. NOT RUN: Godot shader import/compile or in-game outline thickness/frame-edge/animation review; T063 remains open, with no reviewer agreement claimed.

## Ultimate cast-impact VFX (T064)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for Player combat and skill presentation.
- Scope: intensify only the actual cast/hit effects for Wind, Fire and Lightning ultimates using the existing PVFX Foundry exports. The user clarified that the cinematic is already good; this task targets the attack effects after it. Ice ultimate art, cinematic/camera, T063 screen glow and Player outline, slash implementation, and all gameplay behavior are outside this change.
- Candidate review: inspected the PVFX Foundry CC0 pack already present in the project. `wind/wind-blade`, `wind/wind-gust`, `wind/whirlwind`, `impacts/shockwave-ring`, `impacts/ground-slam`, `fire/fire-pillar`, `fire/meteor-strike`, `explosions/fire-nova`, `explosions/big-explosion`, `lightning/lightning-strike`, `lightning/chain-lightning`, `lightning/static-burst`, and `shadow/void-implosion` were previewed. The final selection uses the cast/impact effects listed in the implementation section; `wind/whirlwind` was not used because its looping animation would stay at a fixed projected screen point while the Player or camera moves. Pack license/docs confirm rendered sheets and manifests are CC0 1.0.
- Acceptance: each of the six Wind/Fire/Lightning ultimate IDs gets an unmistakably stronger, element-appropriate effect at its existing cast/impact point; no gameplay values change and no visual strike is shown on an unaffected target. Both Ice ultimate paths remain unchanged.
- Checks: review helper resource/camera guards, sheet/manifest parsing, scale/pivot/timing, target filtering and exact ultimate call sites; run `git diff --check`.
- NOT RUN before implementation: Godot parse/import and in-game visual/scale/timing/per-target review. T064 remains open until those visual checks; no reviewer agreement is implied.

### Implementation and static review (2026-11-09)

- `BattleVFX.ultimate_impact()` now reuses the existing PVFX Foundry atlas loader and metadata, projects a world point and world-scale into the shared pixel VFX CanvasLayer, applies the PVFX pivot/tint/direction, and removes one-shot animations on completion. Existing overlay/cache is reused. The new helper returns safely if Player, camera, scene or effect resources are unavailable.
- Wind ultimate 1 now layers an aimed gust and large shockwave ring over its existing radial slashes. Trăng Tối starts with a gust, adds a PVFX wind blade to each existing pulse, and ends with a void implosion and shockwave ring. The projected vortex candidate was not added because it would not track the moving target/camera.
- Fire ultimate 1 now combines a fire pillar and fire nova around its existing buff/cast. Fire ultimate 2 layers the meteor strike and large explosion over its existing charge.
- Lightning ultimate 1 adds a static burst, chain arcs and vertical bolts only for living enemies inside the same horizontal radius and 2.5-unit vertical tolerance used by its damage helper. Lightning ultimate 2 adds a cast burst and chain/strike effects for each living enemy inside the same 2.5-unit vertical tolerance used by its existing global-damage path.
- Both Ice ultimate branches and the cinematic/camera, T063 screen glow/outline, damage, statuses, hit timing, cooldowns and slash implementation remain unchanged. No external asset was downloaded or modified; the referenced PVFX exports were already in the project and the pack's local license says their sheets/manifests are CC0 1.0.
- Static checks confirmed all selected sheets and manifests exist and match expected dimensions, pivots, loop flags and durations (one-shot effects range from 780–1,680 ms); target filters match the existing lightning damage constraints; `git diff --check` passed. Git reports existing Markdown CRLF-to-LF normalization warnings for the changelog and validation file.
- NOT RUN: Godot parse/import or in-game scale, occlusion, timing, target alignment and player/camera movement review. The projected sprite effects keep their screen position for the life of each one-shot, so movement during a long animation may produce some drift. T064 stays open pending visual review; no reviewer agreement is claimed.

## Active Ice skill PVFX trial (T065)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for Player skill presentation.
- The user asked to try PVFX replacements on a few existing Ice skills and judge whether they fit. Existing sheet previews were inspected: `ice/frost-breath` is a directional horizontal frost stream, and `ice/ice-spike` grows from a compact flash into a broad spike burst. Their local grid manifests declare 14 frames/910 ms/loop for frost-breath and 26 frames/1,820 ms/one-shot for ice-spike, with authored pivots suitable for projecting from the Player.
- Scope: change only the VFX call for active Ice 2's forward cone and active Ice 4's circular storm, using the existing PVFX loader. Preserve damage, aim/range, freeze, cooldown/hit timing, shield/ring, slash sheets, status visuals, both Ice ultimates, and all non-Ice skills.
- Acceptance: `ice/frost-breath` visually follows the cast aim across the existing cone, while `ice/ice-spike` fills the existing storm footprint; one-shot/loop FX end cleanly and no gameplay behavior changes.
- Checks: inspect sheet manifests/pivots, helper scale/direction/lifetime handling, exact call sites and unchanged damage/status arguments; run `git diff --check`. The user asks for a trial assessment; in-game visual review should be run if a Godot runtime is available. If unavailable, report it NOT RUN and leave T065 open for hands-on visual review.

### Implementation and static review (2026-11-09)

- `BattleVFX.play_pvfx()` exposes the existing PVFX sheet renderer for ordinary active skills; the existing `ultimate_impact()` now delegates to it, so prior T064 call sites retain the same behavior.
- `active_ice_2` replaces only the old `ice/ice-shatter` claw effect with directional `ice/frost-breath`, anchored at the Player and sized to half the unchanged 5-unit cone reach. Its authored loop is capped at 0.72 seconds. The cone damage and freeze arguments are unchanged.
- `active_ice_4` replaces only the old Pixelfx `ice/frost-nova` with the one-shot PVFX `ice/ice-spike`, using the existing evolution-scaled storm radius. Its damage, radius and freeze arguments are unchanged.
- `active_ice_3` shield/ring, Ice attacks/slash sheets, status effects, both Ice ultimate branches and all non-Ice skills are unchanged.
- Static review confirmed both sheets and manifests exist; `frost-breath` is a 14-frame/910 ms loop with pivot `[4,21]`, and `ice-spike` is a 26-frame/1,820 ms one-shot with pivot `[46,68]`. `git diff --check` is the code/record check.
- NOT RUN: Godot parse/import or in-game effect scale, facing, occlusion and overall style fit. The Godot desktop window could not be accessed by Computer Use (the tool reported that access to the Godot app was not approved); the user will inspect the trial in game. T065 remains open pending that visual feedback; no reviewer agreement is claimed.

## Other-element active skill PVFX trial (T066)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for Player skill presentation.
- The user asked about the other elements after the Ice trial. Existing PVFX Foundry sheet previews/manifests were inspected for Wind (`wind-blade`, `whirlwind`), Fire (`fire-nova`, `lava-burst`, `meteor-strike`) and Lightning (`chain-lightning`, `lightning-strike`, `static-burst`).
- Scope: update only active skill effect call sites for Wind 3/4, Fire 2/3/4, and Lightning 2/3/4. Preserve damage, range, aim, cast/timer/sequence timing, target filters, status effects, slash implementation, all Ice skills and both Ice ultimates.
- Acceptance: the new visuals match each skill's shape/element, use the checked-in PVFX sheet timing/pivot, and do not show target-specific Lightning hits on enemies excluded by the corresponding damage path. No gameplay behavior changes.
- Checks: inspect manifests, helper call arguments and effect cleanup; compare Lightning visual filters to the hit helper; run `git diff --check`. The user will review the actual appearance in game. Runtime visual acceptance remains open until they report back.

### Implementation and static review (2026-11-09)

- Wind 3 now uses the PVFX wind blade beside the unchanged sword slash. Wind 4 uses a PVFX whirlwind loop for the existing two-second tornado period and keeps its existing radius/slow call.
- Fire 2 keeps its five-second delay and charge, then plays `explosions/fire-nova` at the existing blast center. Each Fire 3 rage pulse now uses `fire/lava-burst` at the existing circle. The `BattleVFX.meteor()` helper now keeps its charge and plays the PVFX `fire/meteor-strike`; repository search confirmed its only call is active Fire 4.
- Lightning 2 draws chain arcs and strikes only living enemies inside the existing 38-degree cone, reach and 2.5-unit height tolerance. Lightning 3 layers a vertical bolt/static burst at the existing strike center. Lightning 4 adds a static burst at the Player and vertical strikes only on living enemies with a hurt area inside the existing 5-unit circle and 2.5-unit height tolerance.
- Static review confirmed all eight PVFX sheets and manifests exist; their authored durations range from 780 to 1,610 ms, with only the whirlwind looping. Existing charge, sword slash, damage, range, cooldown, delayed timing, status application, Ice trial and ultimate calls are unchanged. `git diff --check` passed; Git emits Markdown CRLF-to-LF warnings for the changelog and validation record.
- NOT RUN: Godot parse/import or in-game scale, occlusion, facing and full visual-fit review. The 2-second whirlwind is projected to the screen at cast time and may drift if the Player/camera moves during the loop. The user will inspect the visual trial; T066 remains open until they report fit/adjustments. No reviewer agreement is claimed.

## Dark Fairy intro and defeat cut-ins (T067)

### Scope and review boundary recorded before implementation (2026-11-10)

- Static inspection: darkfairy.gd sets engaged on detection-range entry and exposes the existing BossHUD/Bar and BossHUD/Name; health UI visibility currently follows engaged. Phase-2 death currently plays the 2.1-second phase2_death animation, then emits defeated and frees the boss. ultimate_cinematic.gd already provides the project’s pause, FOV-only zoom, black/white impact-frame and title pattern.
- Owner/reviewer: Duy, for Dark Fairy boss behavior and scene integration. The user reports Duy approved this exact T067 scope on 2026-11-10; this is relayed approval, not direct reviewer sign-off. The earlier T053 approval covered only boss-bar texture/style.
- Proposed intro: once per spawned boss instance, pause gameplay on first detection-range entry, zoom only camera FOV (no shake, orbit, or translation), show the Dark Fairy title, reveal the existing BossHUD, then restore and resume.
- Proposed defeat: on the existing phase-2 lethal hit, use a short black-screen beat and one slash, show the Dark Fairy sprite separated into two halves, then emit defeated and free the boss through its existing completion path. Preserve combat and health/phase rules. Skip the cut-in and use the existing death path if the active camera is unavailable.
- Out of scope: level scenes, Player/skill scripts, enemy base/shared systems, boss AI/attacks/damage values, phase transitions, BossHUD styling/layout, and all unrelated working-tree changes.
- Acceptance: intro triggers once on first engagement and does not replay on range re-entry; existing boss name/health UI is visible after the intro; camera and pause state restore exactly. Defeat displays one slash and two clearly separated boss halves before cleanup, and cannot emit/free twice.
- Pre-implementation checks: source review of detection/attack gating, lethal-hit and animation-finished flow, HUD state, frame atlas layout, process-while-paused and restoration paths. After implementation, run git diff --check and a Godot visual check for first approach/re-entry, phase-2 defeat, split readability and missing-camera fallback.

### Implementation and static review (2026-11-10)

- The user reports Duy approved the exact T067 scope; this is relayed approval, not direct reviewer sign-off.
- darkfairy.gd now gates the intro once per spawned Dark Fairy, holds boss actions in a presentation state, updates the existing HUD, and starts the boss-local cinematic. A missing camera skips the intro; a defeated boss with no camera or an unusable sprite frame falls back to the existing phase2_death animation.
- darkfairy_cinematic.gd runs while the tree is paused. The intro uses the existing Pixelfx impact-frame helper, a boss-name title, a temporary FOV-only zoom and the existing BossHUD; the death cut-in darkens the screen, overlays one diagonal slash, draws two screen-space AtlasTexture halves from the current Sprite3D frame, separates them, then hands off to the existing defeated signal and cleanup.
- Static review confirmed the intro flag is set before starting the cut-in, only the idle state can choose an attack, both cut-ins restore the saved camera transform/FOV and previous pause state on completion/abort, and the defeat callback is guarded against duplicate emission. git diff --check passes; Git reports CRLF-normalization warnings for the Markdown files.
- NOT RUN: Godot parse/import and runtime visuals. Boss framing, Sprite3D-to-screen-half alignment, slash readability, pause restoration and fallback behavior remain unverified in game. T067 stays open until the user checks the cut-ins; no direct reviewer sign-off or runtime acceptance is claimed.

## Dark Fairy full-screen cut-in and camera focus (T068, T070)

### Scope and review boundary recorded before implementation (2026-11-10)

- The user reports Duy approved expanding the existing T067 boss-local presentation on 2026-11-10. This is relayed owner approval, not direct reviewer sign-off.
- T068 scope: only `scenes/enemies/darkfairy/darkfairy_cinematic.gd`; add full-viewport hit accents and extend the defeat slash across the viewport. Keep title, split halves, pause/cleanup, BossHUD styling/layout, gameplay and shared/player VFX unchanged.
- T070 scope: only `scenes/enemies/darkfairy/darkfairy_cinematic.gd`; compute a temporary translation in the camera view plane to center the boss, interpolate during existing cut-in beats, retain orientation and restore the exact saved camera global transform and prior pause state on all paths. Do not edit `camera_rig.gd`, stage scenes, Player camera behavior, shake/orbit or gameplay.
- Acceptance: both cut-ins center on the boss and show full-screen impact treatment; the defeat uses one full-viewport slash; overlays cleanly fade; camera orientation and exact transform/pause state restore after completion/abort.
- Static checks: inspect Camera3D projection/depth guards, focus interpolation, layer ordering/anchors/opacity, slash viewport bounds, paused processing and restoration paths; run `git diff --check`.
- NOT RUN before implementation: Godot camera playtests, fullscreen visual review or overlay/input review. Because the constitution requires Godot playtests for camera changes, T070 remains open pending runtime verification; no visual acceptance or direct Duy sign-off is implied.

## Lightning skill SFX differentiation (T069)

### Acceptance and review boundary recorded before implementation (2026-11-10)

- Owner: Bao, for Player skill/audio presentation.
- Static asset inspection found three local generic `Spells/Spell Impact` variants and no local audio filenames labeled thunder, lightning, electric, spark, zap, shock or bolt.
- Scope: only `scenes/player/battle_vfx.gd`; assign explicit different local spell/impact clips and varied pitch/volume profiles to every Lightning skill and hit ID. Preserve all other element routes, calls, and gameplay/VFX behavior. The absence of purpose-made Lightning sounds is a recorded content limitation.
- Acceptance: `active_lightning_1..4`, `ultimate_lightning_1..2` and `lightning_hit` no longer share one identical sound path/profile; each path exists and playback nodes still self-clean after stream completion.
- Checks: inspect all Lightning ID mappings, referenced file existence, sound helper cleanup, and unchanged non-Lightning mappings; run `git diff --check`.
- NOT RUN before implementation: in-game listening. Sound identity, mix balance and contextual fit remain unverified until heard in game; no user acceptance is implied.

### Implementation and static review (2026-11-10)

- T068: `darkfairy_cinematic.gd` now adds a full-viewport tinted flash with matching top/bottom impact bands at the intro title and defeat slash beats. The defeat slash scales to more than the viewport diagonal so it travels across the entire frame. All added UI ignores mouse input; existing impact-frame, title and split halves remain in place.
- T070: the cinematic calculates boss sprite position relative to the active camera's right/up axes and temporarily translates the camera in that view plane. Intro zoom/reveal and defeat blackout/fade interpolate camera position while preserving the saved basis/orientation; existing finish/abort cleanup restores the exact saved global transform, FOV and pause state. No `camera_rig.gd` or stage scene change was made.
- T069: each of the six Lightning skills and `lightning_hit` now has an explicit sample, pitch and volume mapping. The helper still checks file/stream availability and frees audio nodes on stream completion. Non-Lightning routes are unchanged. Referenced `Spell Impact 1/2/3.ogg` files all exist; the project contains no dedicated electricity-labeled SFX.
- Static review checked all Lightning IDs, camera focus/phase/restore paths, CanvasLayer ordering, full-rect anchors, viewport-scaled slash, and exact `git diff --check`; the whitespace check passes. Git emits only existing Markdown CRLF-to-LF normalization warnings for the records.
- NOT RUN: Godot parse/import and visual/camera playtests. The constitution requires Godot playtesting for camera changes, so boss framing, zoom/reveal, abort restoration and full-screen visual composition remain unverified. In-game listening is also NOT RUN, so the sound profiles may need tuning. T068-T070 remain open pending runtime/user review; Duy approval is user-reported, not direct reviewer sign-off.
## B2 respawn and clear-gated B3 access (T071)

### Acceptance and review boundary recorded before implementation

- Owner boundary: Lam / Quan own basement map integration and shared checkpoint routing; Duy owns the EnemyZone producer/wave behavior. The user clarified on 2026-11-11 that B3 access follows clearing the B2 enemies and reports that rule is already agreed. This is user-relayed consensus; no direct reviewer sign-off is claimed.
- In scope: `scripts/autoload/game_manager.gd`, `levels/objects/checkpoint/checkpoint.gd`, both `levels/level_1/basement_b2.tscn` and `basement_full.tscn`, a new B2-local clear bridge, and this task's records. Consume existing `EnemyZone.cleared` / `is_cleared()` without changing Duy's producer. Configure the one B2 zone with an enemy scene to clear after three defeats (its current `max_enemies` capacity); the adjacent zone has no enemy scene and is not part of the wave. Canonicalize new split-B2 checkpoint touches to `FIRST_STAGE` + `b2_start`, persist `b2_cleared` only after all configured B2 zones clear, and permit B3 path/UID transitions only with that flag.
- Preserve legacy-save migration/refusal, unsupported saved B3 checkpoint refusal, the checkpoint serializer, enemy behavior and all unrelated stage routes. The new door rule supersedes the previous no-B3-access rule only for an explicit B2 clear; no fallback/recovery policy for old B3 saves is introduced.
- Acceptance: standalone B2 checkpoint touch no longer creates a conflicting legacy pair; a death reloads the integrated stage at B2. The active B2 group is finite, all active-zone clear signals are required, and the saved flag keeps the B2 door open after reload. B3 loads are refused before clear and accepted after clear through the B2 door, with the player at `b3_down`. Existing old-B3 checkpoint conflicts still block respawn/startup.
- Checks: static route review for `set_checkpoint`, legacy load normalization, `respawn`, B3 allowlist gate, zone clear aggregate and both B2 scene instances; `git diff --check`. Godot playtests for checkpoint/death, kill limit, both door states, destination placement and saved progression are required for runtime acceptance; do not claim them from static review.
- NOT RUN before implementation: Godot parse/import or runtime checks. The task remains open until required behavior is playtested; no direct Duy/Lam/Quan sign-off is implied by the user's relayed agreement.

## Skill Tree scale and learn-confirmation restoration (T072)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for the Skill Tree UI. This is confined to the existing UI scripts and has no shared progression-system change.
- Existing record: T057's changelog says the tree opens at 110% graph zoom; the current source instead initializes `_graph_zoom` to 0.95. Current skill-node clicks invoke purchase callbacks directly.
- Scope: restore the 110% starting view and stretch the weapon graph's level spacing along its vertical axis. Keep hover details. Change node click/Enter to selection only, and put the selected node's action button in the existing left description panel. Route existing callbacks exclusively through that button and leave their eligibility checks, point costs and progression calls unchanged.
- Acceptance: larger/longer tree remains within its area; hover never changes progression; node activation only selects and reveals the appropriate action; the separate confirmation button performs the existing action once and is disabled when unavailable. Existing form choice, learned/evolution/character nodes, ultimate selection, reset, pan/zoom and tab navigation retain their behavior.
- Checks: inspect geometry and responsive bounds, all callback wiring, node hover/selection/description state, and that only the confirmation handler calls purchase callbacks; run `git diff --check`. Godot parse/import and visual/input playtests are NOT RUN unless separately requested. Keep T072 open pending runtime review; no reviewer sign-off is claimed.

### Implementation and static review (2026-11-11)

- `ui/skill_tree_layout.gd` restores the documented 110% initial graph zoom and spreads the weapon tree's root, skill, evolution and ultimate levels further along the vertical axis. The element choice and character trees also use more of the graph height. The open book/page sizing and existing zoom/pan controls remain in place.
- Clicking or pressing Enter on a node now selects it and updates the left details panel; node activation does not invoke purchase callbacks. A focused outline marks the selected node. The left panel's contextual button invokes its existing callback only when pressed, with labels for choosing an element, learning a skill/ultimate, evolving, upgrading, or selecting an unlocked ultimate. Existing `available` state disables actions that cannot currently be taken.
- Hover still shows the full node description and requirement. Hovering another node temporarily hides the selected node's action button, and leaving the hover restores the selected node and its button. The existing point costs, thresholds, skill IDs, selection rules, reset, tab and graph controls are unchanged.
- Static review checked all node activation wiring, callback call sites, button eligibility, hover/selection transitions, and graph positions/zoom. `git diff --check` passes; Markdown files emit only the existing CRLF-to-LF normalization warnings.
- NOT RUN: Godot parse/import or visual/input playtests, including panel layout at supported viewport sizes, click-to-select/confirm behavior, and allocation interaction. T072 remains open pending runtime review; no reviewer sign-off is claimed.

## Player skill speed and gravity tuning (T073)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for Player skill presentation and movement.
- Scope: speed only the Player's skill attack/throw animations and skill battle VFX by 1.2x. Recompute skill-state end time from the accelerated animation and restore the previous AnimationPlayer speed on exit/finish. Override Player gravity from the inherited 24 to 26 in `player.tscn`; leave BaseCharacter defaults, enemies and all other movement values unchanged.
- Acceptance: casts and spawned battle-effect animations play about 20% faster, skill-state timing follows the clip, timer-based loop VFX lifetimes and gameplay values remain unchanged, and only Player gravity increases by 2.
- Checks: inspect skill-state speed lifecycle/duration math, both VFX spawn paths, Player-only gravity override and unchanged cooldown/damage/status timers; run `git diff --check`. Godot parse/playback and jump/fall/stair/dash verification are NOT RUN unless explicitly requested; because gravity affects movement, T073 remains open until runtime checked. No reviewer sign-off is implied.

### Implementation and static review (2026-11-11)

- `scenes/player/states/skillstate.gd` applies a 1.2x AnimationPlayer speed only while an active skill attack/throw animation is running. Cast-state duration uses the accelerated clip length, and both state exit and finish restore the previous speed scale.
- `scenes/player/battle_vfx.gd` applies 1.2x playback to PixelFX and PVFX `AnimatedSprite2D` sprites created by its spawn helpers. Timer-based loop lifetimes, skill cooldowns, damage and status durations are unchanged.
- `scenes/player/player.tscn` overrides only the Player instance gravity from inherited 24 to 26; `scripts/base_character.gd` and enemy scenes are unchanged.
- Static review confirmed the temporary AnimationPlayer scale restoration, cast duration calculation, both intended sprite spawn paths, and Player-only gravity override. `git diff --check` passes; Git reports only the existing Markdown CRLF-to-LF normalization warnings.
- NOT RUN: Godot parse/import or skill playback and jump/fall/stair/dash playtests. Gravity changes movement, so T073 remains open until runtime verification; no reviewer sign-off is claimed.

## Locked-door dialogue crash (T074)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for the Player-facing dialogue integration. Scope is limited to `scripts/conversation.gd` and `scenes/player/player.gd`; no Door, Dialogic, BaseCharacter, or shared input implementation change.
- Acceptance: the locked-door timeline starts without missing-property/method access; the Player is not movable/actionable or able to start another interaction while talking; F remains available for Dialogic advancement; movement-enabled state is restored when the timeline ends; optional partner methods are called only when present.
- Checks: inspect all `Conversation.play` call sites, talk start/end and movement restoration, Player input pass-through, the `InteractiveArea3D` `can_interact()` contract, and optional partner guards; run `git diff --check`.
- NOT RUN before implementation: Godot parse or runtime reproduction. Keep T074 open until the reported locked-door interaction is verified in game; no reviewer sign-off is implied.

### Implementation and static review (2026-11-11)

- `scenes/player/player.gd` now exposes `is_talking`, `start_talk()`, `finish_talk()`, and `can_interact()`. It saves/restores the prior `movement_enabled` value, stops horizontal movement while starting dialogue, blocks Player input and FSM physics updates during the timeline, and returns to the idle animation.
- `scripts/conversation.gd` guards invalid Players and the globally active Dialogic timeline, then calls the Player talk lifecycle. Optional partner talk methods are invoked only when that BaseCharacter implements them.
- Static review confirmed the only current `Conversation.play()` call is `door_locked`, the Player API now matches the call contract, and `InteractiveArea3D` will leave input unhandled while `can_interact()` is false so Dialogic can advance. `git diff --check` passes; Git reports only Markdown line-ending normalization warnings.
- NOT RUN: Godot parse/import or reproduction of the locked-door interaction. T074 remains open until in-game dialogue start, advancement, and restoration are verified; no reviewer sign-off is claimed.

## Integrated B2-to-B3 direct transition (T075)

### Request and review boundary recorded before implementation

- The user clarified that the clear-to-open rule still applies: after all B2 enemies are defeated, the door should stop showing the locked dialogue and transition to B3. The request to bypass clear gating is withdrawn.
- Static finding: `enemy_zone.tscn` assigns `zone_crab.tscn` by default. The unused `EnemyZone_B` instances in both B2 scenes had no explicit `enemy_scene = null`, so they inherited the crab scene. `basement_b2_progress.gd` treated the inherited scene as configured, then rejected its `clear_kills = 0` and cleared all signal listeners. This also left the unused zone spawning indefinitely.
- Owner/reviewer: Lam / Quan for the basement scene configuration; this is a correction to T071's existing clear-gated scope, not a route-rule change.
- Planned change: set `enemy_scene = null` on the unused B2 zone in both `basement_b2.tscn` and `basement_full.tscn`, preserving the active zone and all `b2_cleared` checks.
- Acceptance: only the configured finite B2 zone participates; defeating its three enemies sets `b2_cleared`, opens the door, and allows the B3 transition.
- Checks: inspect the packed-scene default and both overrides, bridge's configured-zone selection, and unchanged door/route checks; run `git diff --check` after implementation.
- NOT RUN before implementation: Godot parse or kill/door transition playtests. T075 remains open pending runtime verification; no reviewer agreement or runtime result is claimed.

### Implementation and static review (2026-11-11)

- Set `enemy_scene = null` explicitly on `EnemyZone_B` in both `basement_b2.tscn` and `basement_full.tscn`. The shared packed EnemyZone scene's default crab assignment remains unchanged for configured zones elsewhere.
- Static review confirmed the progress bridge now excludes the empty second zone and retains the active zone with `clear_kills = 3`; the `b2_cleared` flag, door lock, and GameManager B3 guard are unchanged. `git diff --check` passes; Git reports Markdown line-ending normalization warnings only.
- NOT RUN: Godot parse or runtime kill/clear/door/B3 transition checks. T075 remains open until the user-reported flow is verified in game; no reviewer sign-off is claimed.

## Ultimate cut-in impact frame and Skill Tree readability (T076)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for Player ultimate presentation and Skill Tree UI. Do not change the shared `BattleVFX` helper or Duy's boss cinematic.
- Static findings: `ultimate_cinematic.gd` currently spawns the PixelFX impact frame through `BattleVFX.ultimate_impact_frame()` at the Player's world position, while its existing fullscreen flash and bands are separate CanvasLayer elements. The checked-in `impacts/impact-frame` asset is a 10-frame, 320×180, 30 FPS animation. Skill Tree initial graph zoom is 110%; node circles/icons/text are drawn at the current small sizes in `skill_tree_node.gd`.
- Scope: replace only the Player ultimate's world-positioned frame with a viewport-space animation using the existing atlas/manifest, fitted to cover the viewport and cleaned up with its cinematic. Raise the Skill Tree initial zoom to 115% and enlarge its node graphics/text. Keep existing camera/cinematic timing, title and bands, skill-tree callbacks, progression rules, and manual pan/zoom unchanged.
- Acceptance: the impact animation covers the full viewport and stays visible above the impact flash/bands without obscuring the title, then cleans up on finish/abort. The Skill Tree opens larger with readable nodes at supported viewport sizes and no changed selection, confirmation, or purchase behavior.
- Checks: inspect manifest-driven frame construction/timing, cover scaling and resize behavior, CanvasLayer draw order and cleanup; inspect node draw bounds and existing graph/callback wiring; run `git diff --check`.
- NOT RUN before implementation: Godot parse/import or runtime visual review. Keep T076 open pending in-game visual review and do not claim runtime acceptance or reviewer sign-off.

### Implementation and static review (2026-11-12)

- `scenes/player/ultimate_cinematic.gd` now reads the existing impact-frame sheet and manifest into a 10-frame `SpriteFrames` animation. It plays in the Player cinematic's CanvasLayer, scales uniformly to cover the viewport, recenters on viewport resize, renders above the flash/bands and below the title layer, then frees on animation finish or cinematic finish/abort. The existing `BattleVFX` helper and boss cinematic are unchanged.
- `ui/skill_tree_layout.gd` now initializes the graph at 115% zoom. `ui/skill_tree_node.gd` increases regular/prominent circle radii from 32/40 to 38/45, textured icons from 48/60 to 58/68, and rank/title fonts from 11/11 or 11/12 to 12/12 or 12/13. Node callbacks and progression data are unchanged.
- Static review checked the manifest frame size (320×180), frame count (10), 30 FPS timing, uniform cover-scale, resize handling, layer order and cleanup paths; it also checked the graph default and node drawing bounds against existing node layout sizes and confirmed selection/confirmation callbacks were untouched. `git diff --check` passes; Git emitted only the existing CRLF-to-LF warnings for Markdown files.
- NOT RUN: Godot parse/import or in-game review of all eight Player ultimate cut-ins and Skill Tree crowding/readability at supported viewport sizes. T076 remains open pending that visual review; no runtime acceptance or reviewer sign-off is claimed.

## Lightning active-skill 2/3 mechanic rework (T077)

### Acceptance and review boundary recorded before implementation

- Owner: Bao, for Player skill behavior and Skill Tree descriptions. The user asked to replace Lightning 2/3 with a line strike/teleport and a timed chasing clone, and selected the baseline cooldown/damage/range/explosion values. The user clarified that the clone chases the nearest enemy.
- Existing values to preserve: Lightning 2 has a 7 s cooldown, 7 m reach (+1 m per `evo_lightning_chain`), 2× skill damage and 0.45 s movement lock (+0.2 s/rank). Lightning 3 has a 9 s cooldown, 3 m blast radius, 3× skill damage (+1× `evo_lightning_storm` rank) and 0.6 s movement lock. The Player already calls the existing `EnemyCharacter.apply_skill_freeze()` API; no new Enemy API is planned.
- Scope: `scenes/player/player.gd`, a new Player-local `scenes/player/lightning_clone.gd`, `ui/skill_tree_layout.gd`, and the task/validation/changelog records. Lightning 2 hits only the first living valid target intersecting a 1.6 m straight line, then attempts a safe landing behind it; if no collision-safe point behind it exists, retain the damage and skip teleport. Lightning 3 summons a Player visual copy at the cast point; it follows the nearest living enemy via existing `PathAgent`/`GridPathfinder`, attacks using normal Player basic damage every 1.2 s for 5 s, then explodes once at its last position using the preserved values above.
- Boundaries: do not alter shared `EnemyCharacter`, `PathAgent`, or `GridPathfinder`; do not change other skill IDs, costs, evolution rules, damage, SFX or FX. T077 supersedes T066's previous Lightning 2/3 attack-shape/effect placements; T066's other selected PVFX visual review remains separate.
- Acceptance: line target order, range/height/width and one-hit behavior are correct; teleport respects world collision and safely skips if all behind-target offsets are blocked. The clone retargets after an enemy dies, moves only along the existing pathfinding graph, attacks no faster than the basic-dagger cadence, survives only for its five-second window, and cleans up on detonation, Player death or scene exit. Its explosion affects only living enemies in the recorded radius and applies the existing 0.6 s movement lock. Skill Tree text matches the two mechanics.
- Checks: inspect the line query and direct-damage/rage path, teleport collision query/fallback, clone target/path/timing/damage/lifetime and single explosion cleanup, VFX call sites, updated descriptions, and unchanged SFX/progression values; run `git diff --check`.
- NOT RUN before implementation: Godot parse/import or gameplay review. The constitution requires runtime playtests for Player teleport/traversal and the new chase/attack timing; keep T077 open until these checks are recorded. No Duy system change or reviewer sign-off is implied.

### Implementation and static review (2026-11-12)

- `scenes/player/player.gd` replaces Lightning 2's cone with a directed 1.6 m beam, chooses the nearest-forward living target within its range, deals the preserved 2× damage and movement lock, and attempts a landing behind the target using a shape-overlap query plus floor ray. It retains damage and skips the teleport if all candidate points are blocked. Lightning 3 now creates the local clone at the cast point using the existing skill cooldown values and Player movement speed.
- `scenes/player/lightning_clone.gd` copies the Player sprite with a lightning tint, selects the nearest reachable living enemy through the stage's existing `GridPathfinder`, follows `PathAgent` waypoints, performs the existing Player basic-damage box query on the 1.2 s cadence, and triggers a single 3 m explosion after 5 s with the preserved storm evolution damage and 0.6 s enemy movement lock. It cleans up on detonation, Player death, and normal stage removal; it adds no timers or shared Enemy/navigation code.
- `ui/skill_tree_layout.gd` now describes the straight Lightning 2 strike/teleport and Lightning 3 chasing clone/final blast. Skill identifiers, unlock/cost/evolution data, cooldown table, other active skills, and existing Lightning FX/SFX calls remain unchanged.
- Static review checked line projection/order, range/height/width filters, damage/rage/impact calls, safe-landing checks, clone targeting/path agent use, basic-damage source/cadence, five-second lifetime, one-shot detonation, cleanup, and descriptions. `git diff --check` passes.
- NOT RUN: Godot parse/import or in-game checks of the beam, failed/successful teleport, clone chase/attack cadence, final blast, Player death, and stage exit. T077 remains open until the required runtime review; no reviewer sign-off is claimed.

### Implementation and static review (2026-11-11)

- `scripts/autoload/game_manager.gd` now canonicalizes a matching checkpoint touch in either standalone B2 scene to `FIRST_STAGE` + `b2_start`. It allows B3 scene path/UID transitions only after `b2_cleared`; the prior conflict handling for saved B3 and unsupported checkpoint references remains in place. Legacy-save migration was not changed.
- `levels/objects/checkpoint/checkpoint.gd` recognizes the canonical integrated checkpoint as current while a standalone basement checkpoint scene is active.
- `levels/level_1/basement_b2.tscn` and `basement_full.tscn` configure the active B2 EnemyZone to clear after three defeats, attach `basement_b2_progress.gd`, and provide a locked B2→B3 door with spawn id `b3_down`. The empty second zone is ignored because it has no enemy scene.
- `levels/level_1/basement_b2_progress.gd` consumes the existing `EnemyZone.cleared` and `is_cleared()` API, validates all configured zones have a finite threshold before connecting, then saves `b2_cleared` after all clear. If already unlocked on entry, it stops active B2 zone timers so waves do not restart.
- Integration effects: the existing `GameManager` save flag now gates the door and direct B3 load route. No EnemyZone producer, door implementation, checkpoint serializer, save migration, player/death logic, or old-B3 recovery policy was edited.
- Static review checked checkpoint route ordering, exact standalone B2 ids, unchanged legacy normalization, both door instances and destination id, finite threshold, empty-zone handling, aggregate clear and persistent flag flow. `git diff --check` passes; Markdown files produce only the existing CRLF-to-LF normalization warnings.
- NOT RUN: Godot parse/import or runtime playtests for standalone checkpoint/death, three defeats, locked/open door states, B3 arrival, integrated scene behavior, or reload persistence. T071 remains open pending those checks. The user-reported agreement to clear B2 before opening B3 is recorded as relayed consensus, not direct reviewer sign-off.

## Antique spellbook Skill Tree (T078) — scope before implementation, 2026-11-12

- Owner: Bao. User requests a unified, classic book presentation for the T menu, including opening/closing animation.
- Baseline: pre-existing dirty layout/node changes include 115% default zoom, enlarged icons and updated Lightning descriptions; preserve these and all unrelated working-tree changes. T072/T076/T077 remain independently open.
- Static diagnosis: the resting book uses a cropped 246×183 image stretched to 1.58, while animation uses a full square 272 frame and a separate scale/position calculation. The graph is shifted 19% and not clipped. Its dark luminous node treatment clashes with parchment. Page turns leave content beneath the moving sheet; HUD restoration occurs before closing finishes.
- Boundary: only Skill Tree UI scripts and these records; no shared progression, save, map, player mechanics, or input mappings. No new gameplay design questions.
- Planned acceptance/checks: T078 in tasks.md; isolated UI preview and transition/selection checks with explicit fixture limitations. No reviewer agreement or runtime acceptance claimed before execution.

### T078 implementation and verification — 2026-11-12

- Implemented a shared 1088×1088 design-space book rig. The resting image uses the complete last opening frame, identical to the animation TextureRect's geometry, pivot, tint and filtering. Each sprite frame's alpha bounds are cached to keep upright leaves in the viewport. The same layout logic handles resize and the settled page.
- Two paper pages: left chapter tabs, point balance, scrollable description and pinned confirmation/footer; right graph, zoom controls, instructions and folio number. Serif heading with system-font fallbacks, warm parchment, engraved corner rules, brown/bronze seals and curved ink connections replace the floating dark/neon treatment. Preserve the existing 58/68 icon sizes and default 115% zoom; adjust node hitbox/label sizing and tier positions to fit. The old 19% graph shift is superseded by page-local placement and clipping.
- Opening/turning/closing fade ink while the leaves settle. A full-viewport mouse shield blocks transition clicks. Rapid T/Escape changes the desired final state, completing the current leaf before reversing. HUD stays hidden and gameplay stays paused through the closed cover; restore the prior pause state on completion/removal. A selected description remains pinned while moving the mouse toward its confirmation.
- Existing form/skill/evolution/ultimate/character callbacks, cost/eligibility expressions, reset API, heal-on-open behavior and T077 Lightning descriptions are retained. Vietnamese short form labels are presentation only. No Player, GameManager, SaveSystem, input-map, map or boss source was modified in T078.

**Runtime fixture and environment.** Godot `4.7.2.stable.official.ed1daf0bf`, OpenGL Compatibility / AMD Radeon 760M. Disposable project: `C:/Users/BaoHo/AppData/Local/Temp/ArcanaBook-T078-20261112`. Copies of the production Skill Tree scripts/assets run in `preview.tscn` with stub GameManager, Player and PlayerHUD. Custom user directory plus process-local APPDATA were set before engine startup; runtime printed `.../ArcanaBook-T078-20261112/userdata-base/ArcanaBook-T078-UI-only`. The actual game's save path, game scenes, autoload execution and editor import were not used by this fixture.

**PASSED — final fixture execution.** `preview.log` contains 103 PASS assertions, `RESULT failures=0`, and no script/runtime error or warning lines. Observed checks:
- Identical static/animation rectangle geometry; opening settles with pause/HUD held; page ink hidden during turning; active chapter settles.
- Selection alone does not spend, confirmation invokes the callback once, and unavailable actions cannot spend (fixture callback spy, not proof of production save/progression).
- Node rectangles stay inside the right page at 115% for element choice, Wind/Fire/Ice/Lightning and character layouts. At 200% zoom the graph clips to the page. Character renders also cover 1024×768, 1920×1080 and 2560×1080; initial render is 1280×720.
- All 56 visible animation-frame bounds fit the viewport used for that assertion (2560×1080).
- Rapid close/open requests, closing during a page turn, pre-existing pause and removal while opening restore the expected pause/HUD fixture state.
- Actual dispatched T key, mouse click on a visible node, and Escape with that node focused operate correctly; transition mouse shield enables/disables with the sequence.
- Visually inspected rendered element selection, selected Wind ultimate, character page, 4:3 layout and an intermediate page-turn frame. The first render exposed undersized labels and a clipped moving leaf; node packing/font sizes and animation bounds were corrected before the final run.

**Static checks.** `git diff --check` passes; only line-ending normalization notices for existing Markdown/GDScript working copies. Reviewed that data IDs/callbacks and unrelated dirty files remain outside this group. No cache cleanup, generators, commit or push.

**Failed attempts and limitations.** Initial fixture runs found two missing explicit types in the new folio drawing; these were corrected and the final run is clean. A direct `--script res://ui/skill_tree.gd --check-only` attempt against the main project reported `Identifier not found: GameManager` in that CLI entry context (despite exit code 0); it is NOT a passing whole-project parse check. Running the UI as a scene with its autoload in the isolated project succeeds. Main-game HUD/player/save integration, actual production purchase persistence, animation feel during a manual gameplay session and cross-platform font rendering remain NOT RUN. No Bao/teammate sign-off or full-game acceptance is claimed. T078 is implemented and fixture-verified, but remains unchecked pending main-game/reviewer acceptance.

Final preview image is copied to `C:/Users/BaoHo/.codex/visualizations/2026/11/12/01a1cdb7-ca7e-7bf2-afc0-e533e65ed2dc/skill-tree-book-preview.png`. Fixture source, import/parse logs and screenshots remain under the disposable path above.

## T079 camera rework — pre-implementation boundary, 2026-11-12

- Request: free orbit third-person camera with wall handling; user selects mouse-look and held Alt for cursor release.
- Baseline: only scenes/enemies/darkfairy/darkfairy.tscn is modified (2 insertions, 1 deletion); preserve it. Existing T078 and prior gameplay checks remain independently pending.
- Diagnosis: rig is fixed at (0,30,30), FOV 30, with no obstruction queries. PlayerState, dash, carry and skill aim consume world-axis input. BaseCharacter direction combines world attack orientation and four-way sprite animation, requiring a Player-local adapter when orbiting.
- Review boundary: Bao-owned camera/Player integration; consume Stage snap API and paused cinematic lifecycle without modifying map, shared BaseCharacter, enemy AI, save, input map or UI code. Current user request authorizes this bounded implementation; no independent reviewer agreement is asserted.
- Acceptance/checks: T079 above. Test in isolated user data; do not run generators or alter tracked caches.

### T079 implemented and rendered gameplay verification — 2026-11-12

**Final behavior and integration.** Mouse-look defaults to continuous capture; held Alt releases it, Escape leaves it released until an unhandled left-click. Wheel zoom is 3–14 m, initial requested boom 9 m, FOV 60, pitch -30..70 degrees. World-layer sphere sweeps include near-plane corners, ignore target/Areas/enemy layers, reject initial overlap, contract immediately and recover exponentially. World XZ pivot follows exactly (cannot lag through a wall), vertical lag is bounded and checked against geometry. Stage's existing snap API and automatic >6 m displacement detection reset camera interpolation on teleport. Paused cinematics retain camera transform/FOV ownership. Input releases for pause, dialogue, death, focus loss and removal.

Player movement/air movement, dash, carry facing, skill aim and attack/weapon orientation now share camera-relative world direction. Four-way billboard animation is selected in view space while preserving world-facing gameplay and attack animation playback position. No shared BaseCharacter/enemy state, input mapping, damage/speed/cooldown rule or map source changed.

Rendered inspection found the back-mounted sword and the non-solid checkpoint helm sprite could fill the view at the obstructed spawn angle. Camera-local SpriteBase3D alpha now fades the Player/sword near the lens and existing spawn-point AnimatedSprite3D markers in the immediate foreground. Their original alpha/cut mode is restored when clear, paused or removed; marker tint and interaction remain owned by existing checkpoint scripts. This additional camera-only presentation scope consumes the existing spawn_points group and does not modify checkpoint/map source. Compatibility renderer ignores GeometryInstance3D.transparency, so the initial property-only fade check was insufficient proof of visible fade; replaced with modulate alpha plus temporary alpha-cut disable and verified in actual images. API reference: https://docs.godotengine.org/en/stable/classes/class_geometryinstance3d.html#class-geometryinstance3d-property-transparency .

**PASSED — final focused rendered fixture:** `tests/camera_rig_check.gd`, Godot `4.7.2.stable.official.ed1daf0bf`, OpenGL Compatibility / Radeon 760M, 104 assertions, zero failures, no script/runtime errors in final log. Includes 72 finite-corner orbit overlap checks; thin wall; collision below user zoom minimum; smooth recovery; floor/ceiling; enemy layer exclusion; initial overlap/valid basis; jump lag; teleport; paused camera ownership; target alpha restore; viewport mouse yaw/pitch; wheel min/max; checkpoint marker fade and exact alpha/cut restoration; Escape, pause, focus and removal cleanup. Minimal project `C:/Users/BaoHo/AppData/Local/Temp/ArcanaCamera-T079-20261112`, logs `rendered-physics.log` / `rendered-console.log`. Run with a renderer, not --headless: put camera_rig.gd and camera_rig_check.gd beside a minimal project.godot and invoke Godot with `--path <fixture> --script camera_rig_check.gd`.

**PASSED — actual gameplay scene fixture:** `tests/camera_gameplay_check.tscn` loads actual `levels/level_1/basement_full.tscn` with production autoloads, Player, camera, HUD and Skill Tree. 20 assertions, zero failures in `gameplay-camera-4.log` / `gameplay-console-4.log`. Covered actual target/current-camera binding; four orbit quadrants; real T/Escape menu lifecycle and mouse release; Player talk gate; teleport to a remote fixture floor; actual W movement at 90-degree yaw; attack forward, sprite-facing and skill/hitbox alignment; dash direction after the real FSM transition; animation phase retention; real Alt down/up; dead-player cursor release. Movement checks use an added remote floor and temporary invincibility; they do not prove full basement traversal or combat balance. No progression purchase/reset or checkpoint save was requested by the harness.

**Isolation and visual evidence.** Full disposable copy `C:/Users/BaoHo/AppData/Local/Temp/ArcanaCamera-T079-full-20261112`. Before engine startup, set custom user directory and process-local APPDATA; runtime printed `.../userdata-base/ArcanaCamera-T079-isolated`. Production save directory was not used. Long initial asset import was stopped only for the verified temporary process; copied existing imported cache/UID cache into the disposable copy, without editing or deleting original caches. Omitted unused nested PixelFX/Emberline source projects and .blend sources from the copy. Examined rendered PNGs of spawn, side and rear obstructed views, remote Player movement and Skill Tree. Final rear view visibly fades sword and foreground helm instead of filling the screen. Images are under the isolated user-data directory and selected previews copied to the current visualization workspace.

**Failed attempts and diagnostics.** Fixed fixture Transform3D type inference and Player preserve_phase bool inference. Corrected an assertion that treated finite walls as infinite; replaced it with real sphere-overlap clearance. Headless OS mouse-capture assertions failed; rendered final checks pass. Dash assertion initially ran before FSM's deferred transition; waiting two physics frames verifies the actual dash and passes. The initial direct import had temporary GameManager autoload resolution errors; production autoloads load successfully in the gameplay runs. Full-copy gameplay still emits imported-resource UID fallback warnings and shutdown diagnostics (5 ObjectDB instances and 1 resource retained); attribution is unresolved, not claimed fixed. Final gameplay has no SCRIPT ERROR lines and all 20 assertions pass despite the exit diagnostics.

**Static/preservation:** `git diff --check` passes (line-ending notices only). Existing Dark Fairy scene diff preserved. Godot's already-open editor generated stable `.gd.uid` files for the two new test scripts; include those alongside the tests. No generator, original project.godot/input-map edit, commit, push or reviewer acceptance.

**Remaining verification:** manual mouse/animation feel, all map routes and tight parkour, actual carry/throw encounter, checkpoint death/respawn and stage transitions, actual ultimate/boss cutscene playback, alternate resolutions/hardware, and enemy directional sprite presentation under arbitrary orbit. These are not established by the fixtures. A direct isolated basement run also launched, but interactive Computer Use inspection could not proceed because app approval timed out; no manual UI playtest is claimed. Uncollidable geometry beyond the handled marker sprites cannot stop a physics-based camera. No valid unobstructed view can be guaranteed for a target embedded in solid geometry. T079 implementation and bounded automated/rendered checks are complete; checklist remains open for manual/reviewer acceptance.

Final cleanup observation: all temporary Godot test processes have exited; the user's original editor was not stopped. The direct basement smoke run logged 6 retained ObjectDB instances / 1 resource at shutdown (the integration harness logged 5 / 1); neither shutdown diagnostic is claimed resolved. The final original-workspace status contains only the listed T079 files plus the pre-existing Dark Fairy scene modification.

### T080 embedded Game mouse-look follow-up — 2026-11-13

- Report/conditions: user could not rotate with mouse in Godot's embedded Game Input view. Native click in the running original basement produced `CAM_DIAG focus=false window=true can=true owns=false mode=0 released=false`; this is runtime evidence that application-focus notifications left the rig's focus flag stale while the Game window itself had focus. Drag before the fix left the view unchanged.
- Implementation: `scenes/camera/camera_rig.gd` now samples its actual Window focus each process frame, recovers when an external owner changes captured mouse mode, and handles captured motion in `_input` so HUD Controls cannot consume it before the camera. Escape/release-click remain `_unhandled_input` for GUI priority. Temporary diagnostic print instrumentation was removed.
- Verification: rendered standalone camera fixture passes 106/106 including two new stale-focus/capture-recovery assertions; actual-basement fixture passes 23/23, including captured mouse motion through the production HUD, with real Player, scene, menu and Alt. Native physical mouse motion in the user's embedded Game after the final source change is NOT confirmed; an editor Game window was observed running and left untouched. T080 stays open for that direct interaction and Bao's feel/reviewer acceptance. Prior native experiments with automation after partial fixes were inconclusive; no false claim of end-to-end native success.

### T081 orbit-aware existing VFX — 2026-11-13

- Static finding: `BattleVFX._spawn_pixelfx` and `_spawn_pvfx` projected a world point to a CanvasLayer pixel only once. After a free orbit/zoom, active effects remained at that old pixel and their directional art kept the old screen angle and size. Status effects and dash dust already use billboarded Sprite3D; slash and ice shield/cast ring are excluded by the PixelFX skill.
- Implementation: `scenes/player/world_vfx_anchor.gd` projects the same fixed world cast/impact point each frame after CameraRig, updates screen position, projected extent and art angle, hides behind the camera and reveals on return. `scenes/player/battle_vfx.gd` instantiates it for existing PixelFX and PVFX overlays. Paused cinematic impact frame, emberline slash/ring, existing slash scene/sheets, shield/cast ring, sheet assets, effect timing/tint and skill damage remain unchanged. This is projection integration, not regenerated art; the existing PixelFX exports continue to supply frames.
- Verification: rendered projection fixture passes 6/6 (initial, yaw/pitch, size, behind/reappear). Actual-basement fixture passes 23/23, including real fire PixelFX charge and PVFX meteor sheets whose pixels shift with orbit and remain within 8 screen pixels of the current world projection during continuous camera/player updates. First VFX fixture failed because the point was at the camera's look-at center, so moving the camera could not change its screen pixel; fixture changed to an off-center point. First integration assertion assumed a >50 px orbit shift; actual constrained spawn geometry produced ~32.6 px with ~2.6 px transient projection residual, so threshold was corrected to >15 px. Final full-copy run has no parse/SCRIPT ERROR; previous UID fallback/shutdown 5 ObjectDB / 1 resource diagnostics remain unresolved. Manual multi-form combat and all-map visual acceptance remain open.
- Preservation: original editor-generated `.godot/uid_cache.bin` is modified and retained without hand editing. Pre-existing Dark Fairy scene diff retained. No original cache/save edits by test commands, generator, commit, push or teammate sign-off. `git diff --check` passes (line-ending notices only).

Late workspace observation (2026-11-13): while the Godot editor remained open, `project.godot` gained input-map changes (attack C replaced by left click; skill E added; ultimate R added), and an editor temporary `levels/level_1/basement_full.tscn~RF481dac7.TMP` appeared. Neither was edited, removed, tested as part of T080/T081, or included in the isolated copy; both are preserved as concurrent user/editor work. A Game view with 6 HP and Fire form was observed running, so no further native UI input was sent to avoid interfering with that session. The `.godot/uid_cache.bin` modified by the editor remains untouched.
## T082 pre-implementation boundary — aimed skills and Player VFX (2026-11-13)

User requests the ultimate sword behind the Player, a center reticle after holding skill for about 0.3 s, precise camera-center direction for relevant skills, and a slightly higher slash. Bao owns the Player combat/skill files. Quick taps will cast on key release so the hold can be distinguished; held release will use the camera sightline hit point. Keep slash and ice-shield implementations, map/enemy/save code, concurrent input-map/editor changes and tracked caches untouched. Acceptance and checks are recorded in T082; no reviewer agreement is asserted. Runtime verification pending.

### T082 implementation and verification

Player skill input now waits for release; a hold of 0.3 s displays a noninteractive viewport-center reticle. While held, a physics ray from the current Camera3D records the nearest solid hit (or a 45 m fallback). On release, the deferred FSM skill entry consumes that point. Directed ground skills use its horizontal bearing; thrown daggers use the full three-dimensional direction from their actual spawn point. Tap retains camera-relative movement/facing aim. Slot change, dialogue, pause, death, unusable skill and ultimate input cancel the reticle; the reticle layer processes during pause so menu opening clears it. The floating blade receives a temporary camera-relative position behind the Player during the cut-in pose and active ultimate glow, then restores its base position. Player-spawned slash visuals move up 0.2 m; slash/ice-shield resources and combat hitboxes are untouched.

Godot 4.7.2 Compatibility, isolated full basement copy with separate user-data path: clean changed-script import (no SCRIPT ERROR) and final rendered `tests/camera_gameplay_check.tscn` run, 36/36 assertions passed. Checks cover existing camera/HUD integration, quick press/release and cooldown, hold threshold/reticle, ray stop at a blocking body, projectile direction including vertical component, reticle cleanup, dialogue/pause cancellation without later cast, and blade camera-behind position plus restoration. Inspected rendered `camera-skill-aim-reticle.png` and `camera-ultimate-blade-behind.png` in the disposable user-data directory; reticle is centered and the visible sword does not cover the Player's face in the tested angle. A first run failed the aimed projectile assertion because FSM enters the state one frame later; the cast snapshot now persists until `PlayerSkillState._enter()` consumes it. A later pause check found the reticle visible after tree pause; the always-processing reticle layer now requests cancellation. The final run passes. `git diff --check` passes with only existing line-ending notices.

Native mouse and E-key feel inside the original embedded Game view, full cinematic motion, all element-specific directed skills, and slash height across camera angles remain NOT RUN. The fixture uses the existing U skill binding in its earlier copied input map, while the current working `project.godot` also binds E; that concurrent input-map edit was preserved and not included in T082. Existing disposable-copy UID fallback warnings and exit diagnostics (5 ObjectDB instances, 1 resource) remain unresolved. No reviewer acceptance or teammate sign-off is claimed; T082 remains open.

## T083 pre-implementation boundary — shoulder aim camera (2026-11-13)

User's image shows the Player on the left and an unobstructed centered crosshair. User requests a smaller reticle and changed camera/character framing during aim. Bao-owned camera/Player/reticle integration only; CameraRig's Stage API and normal orbit/collision behavior remain in scope for regression checks. Intended checks and acceptance are in T083. Preserve concurrent editor/input-map, Dark Fairy, cache and unrelated VFX changes. No reviewer agreement asserted before implementation.

### T083 implementation and rendered validation

The held-skill reticle is reduced from a 22-unit outer tick radius to 8.5 units, retaining its viewport-center position and mouse-ignore behavior. `Player` requests shoulder framing only after the 0.3 s threshold and clears it on release/cancellation. While aiming, it faces the horizontal sightline without changing movement input; the release refreshes the ray from the reframed Camera3D before the deferred skill cast. `CameraRig` interpolates toward a 5.8 m boom and a 2.0 m right-shoulder offset, scaled down at close zoom or obstruction; its existing sphere cast checks the complete offset lens motion. The saved orbit zoom remains unchanged, and framing interpolates back when aim ends. Stage target/Camera3D/snap APIs, input mappings, combat ranges and damage are unchanged.

**Rendered checks.** Godot 4.7.2 Compatibility, isolated minimal rig fixture: 115/115 assertions passed, including normal orbit/collision regressions, shoulder offset, Player-left projection at multiple yaw angles, visibility at minimum zoom, lateral-wall lens clearance and framing restoration. Isolated full-basement/Player fixture: 40/40 assertions passed, including quick tap retaining normal view, held camera shift, Player left of reticle, collision-limited center ray, aimed projectile direction and normal framing after release; earlier dialogue/pause and ult checks also pass. Inspected final `camera-skill-aim-reticle.png`: smaller reticle at screen center, Player visibly left with a clear view through the crosshair. No SCRIPT ERROR in final runs; `git diff --check` passes with existing line-ending notices.

**Corrections and limits.** The first rig run found an untyped fixture projection variable; fixed. The first gameplay run used an overly strict blend threshold immediately after the 0.3 s trigger; the measured shoulder displacement already passed, and the assertion now checks the in-progress transition. Native embedded Game input feel, full-map obstruction situations, the visual composition at all aspect ratios and Bao reviewer acceptance remain NOT RUN. Existing disposable-copy UID fallback and shutdown retained-object/resource diagnostics remain unresolved. T083 stays open; no reviewer sign-off is claimed.
## T084 — visible Skill Tree cursor and implicit camera-center skill targeting (2026-11-13)

User authorizes showing the hidden cursor in the skill menu and using a hidden mouse-look target for every directional skill. T084 scope/acceptance were recorded before implementation; Bao-owned Player/camera/Skill Tree integration only. Existing dirty map, Dark Fairy, input-map, effect assets and tracked caches were preserved; no teammate approval is claimed.

Static diagnosis: Skill Tree paused gameplay without explicitly setting visible mouse mode; CameraRig restored its pre-capture mode, which could be HIDDEN. Quick skill release set the camera-point snapshot only for held aim; `get_skill_aim_direction()` otherwise preferred movement/facing. Skill Tree now explicitly shows the cursor throughout opening/open/closing, restores the prior mode when it finishes/cleans up, and CameraRig forces VISIBLE while paused. A recaptured cursor cannot become its own restore mode. Quick and held release both snapshot the camera-center ray. Without a snapshot the common skill direction helper also uses that implicit center ray, covering directed active skills and ult presentation. Ground directions flatten the target bearing (with camera-forward fallback for a ground hit behind the Player); thrown projectiles aim in 3D from their actual spawn. The visible reticle/shoulder threshold stays 0.3 s, and ordinary gameplay adds no visible reticle. Existing area/self-centered skill mechanics remain intact.

Godot 4.7.2 Compatibility rendered fixtures: isolated camera 115/115 checks pass; actual-basement/Player/HUD/Skill Tree integration 42/42 pass. Tests explicitly start menu opening from HIDDEN mouse mode and require VISIBLE during opening and after animation, verify movement-independent camera bearing and quick projectile direction with the actor facing opposite the view while lateral input is held; held aiming, camera obstruction, menu close, pause/dialogue cleanup and blade pose regressions pass. Final logs contain no SCRIPT ERROR; existing full-copy UID fallback and shutdown retained-object/resource diagnostics remain unresolved. `git diff --check` passes with existing line-ending notices.

Native cursor display inside the original embedded Game window, every individual elemental combat/ult scenario and Bao visual acceptance remain NOT RUN. Fixtures use U from the earlier copied input map; current E binding was preserved. No commit/push or reviewer agreement is claimed. Source files had Windows memory mappings preventing truncation/replacement; scoped edits were written in place and exact content verified, and the temporary replacement file was removed.


## Whole-project audit refresh — 2026-11-13 / HEAD 42471e4c

This cumulative append supersedes earlier present-tense statements only within the tested
scope; prior evidence/history remains. No game source, scenes, input, vendor assets or
tracked caches were changed. No task checkboxes or teammate agreement were added.

The definitive current run matrix, engine/build, pre-autoload isolation probe, raw-log
locations, failures/harness corrections and NOT RUN manual checklist are in
[project-audit-validation.md](../../docs/project-audit-validation.md).
System/dependency and design-divergence map: [project-current-state.md](../../docs/project-current-state.md).

- Godot 4.7.2 official, current renderer Radeon 780M Compatibility. Disposable copy plus
  child APPDATA/custom directory verified with no-autoload probe before startup.
- 100 authored/integration scripts load/instantiate as scripts; full clean import timeout
  is BLOCKED, not passed. Current cached main startup succeeds. Four alternate/test scenes
  emit missing-ext-resource errors even though ResourceLoader may return non-null.
- Rig 115/115, VFX 6/6, actual-basement U 42/42 and E 42/42, settings 53/53 + restart 2/2,
  parry 7 cases. None is full manual gameplay/reviewer acceptance.
- Checkpoint fixtures 54/55 (BUG-010), interaction 25/26 (BUG-008), recovery 45/55
  (six obsolete camera equality expectations; four real B2 support failures).
- BUG-003 health bar visible in new B1/B2 captures; BUG-004 not reproduced at six old
  coordinates. Both retain history and broader retest status; no fix/closure attributed.
- New High findings: B2 continuation/respawn active_level=2 hides all floors (BUG-005),
  B1/B2 zero-point navigation (BUG-006), undamageable Pelican blocks B1 clear/chest (BUG-007).
  Medium: two HUDs (BUG-008), missing legacy scene resources (BUG-009).
- Actual B2 three-defeat→pickup/save/reload→clear gate→B3 arrival→B2 death recovery ran;
  recovered B2 visibility fails. B1 genuine all-zone chest flow blocked by Pelican.
  Unique reward API dedup passes; ordinary SP farm intent remains a design question.
- Direct API smoke for 12 active skill IDs and 8 ultimates runs without SCRIPT ERROR;
  actual per-skill target hits, visuals, native feel, boss fight and full route remain unverified.
  Renderer shader-init, UID fallback and retained objects/resources remain unresolved.

All original requirements and ownership boundaries remain. T071/T075 are recorded later
B3-gating decisions, not permission to rewrite unrelated sprint requirements. T085 source/
request existed before audit but task verification was missing; audit backfills an unchecked
status with actual test results. No game-fix implementation has started.


## T086 checkpoint approach / BUG-005 repair — 2026-11-13

Current user authorizes narrow implementation; prior audit-only stop and T044's integrated
B2→B3 connector assumption are superseded for the three-branch combined scene. Branch/HEAD
unchanged. Prior audit docs and pre-existing checkpoint local Y6 / relocated door scene
bytes preserved. No setup, generator, branch switch, commit/push or broad plan regeneration.

Rendered walking before F proves level1→2 selection in B2/LadderSpot_B2_B3, all floors
hidden while Player remains grounded on B2/World/Floor. At yaw0/zoom9, camera boom remains
8.94 and has no focus/lens/sightline obstruction; blackout is floor selection, not marker,
GameManager or F. Leaving connector restores B2. Startup guess independently selects absent
level2. Fix admits only connectors with existing endpoints and bounds startup fallback to
existing floor metadata. Camera collision, ceilings/colliders, gameplay and scene unchanged.

Spawn support was already corrected at entry: B2 parent5 + checkpoint6 + child0.2 =11.2,
support≈11.01. Historical audit12.2 is not current. Before/after identical updated recovery
fixture63/67→67/67 proves four visibility failures repaired, original support assertions pass
both. Camera assertion now matches rig focus_offset, not pre-orbit rig=Player equality.

Runtime evidence: rendered approach126/126, F/tint/feedback/idempotence/rank/Settings/jump/
B2 death/B3 death/payload32/32, actual connector wall-jump ascent/descent2/2, unchanged camera
suite115/115; five rendered startup/restart/explicit-scene processes each7/7 with synthetic
save bytes unchanged. Final headless trace126/18→126/0 includes marker paths, ceilings,
real supporting collider, connector, camera focus/boom obstruction and actual sightline.

See [audit validation](../../docs/project-audit-validation.md) T086 section for exact paths,
commands, snapshots and limitations. Initial temporary JSON numeric comparison failure is
retained as harness error, corrected via initial loaded sentinel; game save source unchanged.
Known UID fallback/exit retained-resource diagnostics remain. Independent BUG-010 fixture
still54/55; other audit bugs remain out of scope. Native F5/F6/mouse feel and Quan/Bao review
NOT RUN/pending. No full-task checkbox or independent reviewer sign-off is fabricated.

## T087 — B3 explicit checkpoint / door implementation (2026-11-13)

Current requirements supersede blanket B3 recovery prohibition; only marked new explicit-F
saves are supported. Exact old B1/B2 pairs retain their IDs without disk reset. See spec.md
supersession table and contracts/stage-progress.md for authoritative current policy.

| Executed case | Result |
| --- | --- |
| Rendered B2 clear→B3→B2; inert exit; F/Settings/tint/feedback; rank3; death; payload | PASSED 99/99 |
| Legacy/invalid/future B3 hold, supported path/UID cases, spoofed rank | PASSED 47/47 |
| Existing checkpoint save fixtures / B1/B2 recovery | PASSED 59/59 / 67/67 |
| T086 approach visibility regression | PASSED 126/126 |
| Nine fresh rendered main-entry processes, three B3 restart + four held + two legacy | PASSED all; saved bytes unchanged |
| Old unmarked/invalid B3 recovery itself | BLOCKED intentionally; no migration policy |
| Native F5/F6/mouse/focus feel, live boss interference, independent reviews | NOT RUN |

Repeated current F checks save bytes plus filesystem modified timestamp and no replay.
Existing support/visibility assertions retained; optional boss fixture guard matches incoming
combined scene without DarkFairy. First obsolete-fixture failure is retained, not game bug.
Detailed commands, isolated paths, raw logs, support coordinates, warnings and checklist:
[project audit validation T087](../../docs/project-audit-validation.md).
Godot4.7.2 official Compatibility/OpenGL; no clean import or full-project re-audit claimed.
T087 unchecked until remaining manual/review work; no teammate sign-off inferred.
## T085 Successful parry feedback (2026-11-13)

Implemented Bao-owned Player feedback at the successful parry transition, using exported pixelfx impacts/parry and the existing TomMusic Sword Parry 1 sound. White contact flash, expanding gold ring and sparks play at 1.5x speed, with contact in front toward the attacker and camera-projected world anchoring. Source pivot correction keeps the flash at the intended point. SFX uses the existing SFX/Master bus selection. No slash/ice-shield, map, enemy implementation or combat timing changes.

Verified: exported contact sheet inspected; pixelfx check passes without warnings. Godot 4.7.2 headless tests pass all seven existing enemy cases with preserved Player/enemy HP and enemy reactions. Added assertions pass for no feedback on entry or miss, exactly one burst and one audio node per success, duplicate rejection, expected contact point, projection after camera movement, and automatic visual/audio cleanup. Final test has no SCRIPT ERROR. Evidence: docs/validation/parry-feedback/test.log and import.log. Existing resource UID fallbacks and shutdown diagnostics (7 ObjectDB instances, 1 resource in use) remain unresolved.

Not verified: native rendered combat feel, listening to clang in-game, manual all-angle review or Bao acceptance. Facing fallback is implemented and statically inspected but not separately runtime-tested. Existing dirty tracked UID cache preserved; no reviewer sign-off or commit/push claimed.

## T086 Straight elemental orbs (2026-11-13)

Authorized Bao-owned Player change: neutral/fire/ice/lightning first throws now use a separate elemental orb scene, while wind uses the original returning dagger scene/script and return upgrades. Orbs retain initial 3D camera-center aim, 14m/s speed, 7m outbound range, wall query, existing outbound piercing, cooldowns, damage upgrades and per-element hit callback. They never return or hide the equipped blade. Neutral is white; fire orange, ice cyan, lightning yellow; each has animated corona and trail. Existing wind launch slashes remain wind-only. HUD and Skill Tree names/descriptions match the new projectiles; internal IDs remain compatible. Existing parry work preserved.

Verified: inspected all four exported contact sheets and in-engine rendered-orbs.png. Bundled pixelfx plasma-shot check passes without warnings. Godot 4.7.2 headless passes 73/73 checks; final Compatibility renderer fixture passes 77/77 including neutral and all elements, exact initial 3D aim, one-way flight independent of moving thrower, range expiry, wall expiry without return, blade and visual lifecycle, unchanged damage/status signal connections and cooldowns, wind return/catch/upgrade regression, and HUD/Skill Tree naming/icon load. Logs and screenshot are under docs/validation/elemental-orbs/. Final rendered run has no SCRIPT ERROR. git diff --check passes with line-ending notices.

Limitations: native full-basement input/combat feel, collision in all map locations and manually observing actual per-enemy burn/slow/stun remain NOT RUN; inherited hit shape and callbacks are retained. Existing invalid UID fallback warnings and shutdown retained-object/resource diagnostics persist (final rendered run: 3 instances, 1 resource). Early fixture load-order/typed-array setup errors were corrected. Existing tracked UID cache remains dirty and was never manually reset. No reviewer approval, full feature acceptance or commit/push is claimed.

## T087 Raised aim and depth-tested orb presentation (2026-11-13)

The user reports skill art over the Player and requests a slightly higher default aim point. Orb visual helper now creates a depth-tested AnimatedSprite3D using the same pixelfx sheets, frame timing, pivot and nearest filtering. The projectile updates its visual at camera-facing world position/orientation after camera processing, and owns its cleanup. This replaces the orb-only always-foreground CanvasLayer path. Other skills/VFX and wind returning dagger remain unchanged.

One shared normalized point (0.5, 0.42) controls both reticle drawing and Player camera ray, moving hidden/default and held aiming up by 8% of viewport height. Quick/held casts and 3D projectile target convergence retain the same target; camera rig/framing and gameplay/collision values remain intact.

Verified in Godot 4.7.2 Compatibility renderer: 89/89 fixture checks pass. Checks include three viewport sizes, ray/reticle agreement, quick/held target agreement, target above Player center, all four orb depth flags, rendered unobstructed core and foreground-geometry core occlusion, plus previous route/flight/range/wall/callback/cooldown/cleanup and wind catch/upgrade checks. Inspected rendered-orbs.png (raised reticle), depth-open.png and depth-occlusion.png. Final evidence: docs/validation/elemental-orbs/raised-aim.log and raised-aim-errors.log. No SCRIPT ERROR; existing UID warnings and shutdown retained objects/resource remain. git diff --check passes with line-ending notices.

Pending: manual full-stage input/aim feel, all-angle Player overlap review, direct Player-silhouette pixel test and Bao acceptance. The actual geometry occlusion test passes; Player scene already writes depth via alpha cut. Full-basement camera fixture blocker now uses the raised ray but its isolated full run was not repeated. No reviewer agreement or commit/push claimed; existing tracked cache and earlier dirty work preserved.

## T093 F9 New Game input route (2026-11-13)

User reports pressing F9 still leaves B2 progress saved. Read-only inspection of the default `user://save.json` found `flags.b2_cleared = true`, checkpoint `b2_start`, and a save timestamp of 2026-11-13 20:42 local. `project.godot` binds `new_game` to physical F9. `GameManager._unhandled_input()` was the only F9 route; focused GUI can consume input before that callback, and the GameManager autoload uses inherited pause processing. `GameManager.new_game()` itself deletes the save, clears in-memory flags and reloads the first stage. The retained flag establishes that the reported F9 attempt did not complete that reset; the precise input interception was not reproduced in Godot.

Bao-owned `PauseMenu` is an always-processing autoload. Its `_input()` now handles one non-echo F9 press before GUI handling, marks it handled to avoid the GameManager fallback processing the same event, and calls the existing `GameManager.new_game()`. While key rebinding is active, F9 remains available for capture. No GameManager, SaveSystem, enemy, map or scene changes were made. Static event-route/source review and `git diff --check` completed. Godot gameplay/pause/rebinding input tests and native confirmation that a fresh B2 run spawns enemies remain NOT RUN; no reviewer agreement is claimed. The real user save was read only and not modified.

## EXP progression — 2026-11-17

User-authorized Player progression implemented. Detailed scope/results: `docs/exp-progression-2026-11-17.md`. Isolated Godot 4.7.2 headless/rendered each 48/48; actual B2/B3 checkpoint/scene/death/save persistence 20/20. Existing B3 walking fixture passes new three-kill 60 EXP contract but fails to reach B2 door, then times out; causality unknown without baseline, full suite remains incomplete. Vendor UID/shutdown diagnostics retained. No real saves/cache/generator changes, commit/push or independent sign-off.

## Inventory / offhand resonance / enchant — 2026-11-17

User authorized inventory with four named slots, ranged offhand and skill-1 elemental upgrade, matching elemental skill buffs, SP enchanting and P test menu; then confirmed prototype archetypes/enchant pool and temporary tuning. See docs/inventory-enchant-2026-11-17.md for exact rules, review boundary, tests, failed-history diagnosis and remaining manual/review limitations.

Godot 4.7.2 isolated custom user directory: final headless/rendered inventory fixture 120/120 each, actual B2/B3 transition/checkpoint/death/save fixture 19/19, existing orb fixture 87/87, temporary current-SP-name-adapted EXP fixture 48/48. Inventory data/art/stats/SP survive recovery; no real saves/source cache writes. Screenshots inspected. Vendor UID fallbacks and exit resource warnings retained. These passes do not close broader map/traversal/boss/full-campaign acceptance or imply teammate agreement. No commit/push.

Inventory correction C02 (2026-11-17): isolated Godot headless/rendered each 176/176; inspected actual bow/knife cast screenshots. Offhand visible for neutral and every elemental skill-1 route, balanced on interruption/exit; ordinary projectile/upgrade logic retained. C01 fixed pairing/catalog compatibility NOT implemented pending user's type-to-element mapping. Vendor UID and exit warnings remain; incoming .godot/uid_cache.bin remains dirty and untouched. Native full-map review and independent approval not claimed.

Inventory correction C01/C03 (2026-11-17): exact user element map applied, no intrinsic offhand affinity, one catalog entry per type, narrow legacy ID migration and retained inactive offhand elemental ranks/SP ledger. Final isolated headless/rendered 213/213 each and actual stage/death/save flow 19/19; rendered fixed catalog and cast weapon inspected. Source cache and real saves untouched. Initial missing inactive-rank restore initialization corrected; historical failure retained. Vendor/exit warnings, native full-map feel and independent review remain unresolved; no teammate acceptance.

UI polish / reported boss compile error U01-U04 (2026-11-17): final isolated headless and Compatibility-rendered 217/217, final logs no SCRIPT ERROR. Actual Dark Fairy load, one five-unit pickup on repeated defeat, exactly 100 EXP and no duplicate collection verified; only stale reward API call changed. Inventory skin/grid actions/pause and prior 213 checks pass; normal/square/equipment/enchant/cheat images inspected. Initial skin-loop inference error corrected; initial 211 output excluded from acceptance. Existing vendor UID/exit 16 objects/1 resource warnings retained; full fight/native feel and teammate review not claimed. See feature/UI asset guide and cumulative record.

E01-E04 atlas/starter/enchant correction (2026-11-17): final isolated headless and Compatibility-rendered 236/236 (no SCRIPT ERROR); actual B2/B3 checkpoint/death/save fixture 19/19. Correct outlined atlas regions, exact legacy Blade world texture/size, transaction/restore three-type limit, 50 unbounded Blade purchases/high-rank save retention and old overflow/missing-starter compatibility verified. Final equipment/original Blade/enchant screenshots inspected. Source atlases/cache/real saves unchanged by tools; original dirty cache preserved. Vendor UID/exit warnings and native balance/full-map review remain pending; no teammate sign-off or commit/push.

## W01 — weapon-specific attacks (2026-11-17)

Before implementation: read constitution plus inventory feature tasks/evidence and verified baseline. Existing `scenes/player/states/attack.gd` runs the shared `attack_<direction>` animation, hides the actual equipped weapon and opens one hitbox for the state duration. `floating_blade.gd` keeps the weapon in its separate idle float. Existing Player callback applies weapon damage/crit/enchant/rage; sword/axe/etc. catalog identity and element art already exist. Current attack is J or mouse-left; charge is interpreted as hold 0.4s then release, max 1.0s. User-requested combo/charge rules are in feature doc W01-W04.

Implementation started: pending. Static source review only; no new attack result or acceptance claimed. Required runtime work before behavior is verified: combo hit-count/rearm, weapon travel/restoration including interruption, charged input threshold, nearest target and wall/collision-limited spear/dagger dash, launch/return, existing HP/status/projectile regression, rendered weapon visibility. Do not expand into enemy AI, maps, drops, skill tree, slash sheets, ice shield or unrelated suite checkboxes. No teammate sign-off.

W01 implementation update: source and assets have been added. Static inspection confirms scene binding to the new state, expected combo-count/charge code paths, cleanup, no edits to the old slash/ice-shield files, and correct nested asset paths. JSON parse succeeded for four sheets (24/24/30/97 frames; 30fps metadata). Contact sheets were viewed. Scoped `git diff --check` passed on modified scene and docs with line-ending notices. No engine load, runtime fixture, or collision/playtest was run. W05 remains unverified: the actual hand flight/body silhouette, hitbox re-entry/count, charged thresholds, nearest target choice, physical wall stop, knockback/launch, dagger return, status/projectile regression and rendered palette/depth still need Godot review. No acceptance or reviewer sign-off claimed.

W01 parser correction: the reported undefined `_ease_out` helper is now present in `weapon_attack.gd`. Disposable Godot 4.7.2 headless load of `res://scenes/player/player.tscn` for two frames exited0 with no `SCRIPT ERROR`/`Parse Error`; this confirms compilation/resource load after the helper fix, not attack behavior or movement. Pre-existing vendor UID fallbacks and 3 ObjectDB /1 resource shutdown notices remained. No original source cache/real save touched.

W06 verification (2026-11-17): final Godot4.7.2 Compatibility rendered actual Player FSM on floor passes98/98, no script/parse errors. Checks cover all click-stage sequences, no automatic continuation, single early input buffer, finisher wrap/timeout reset, held charge selection, interrupt cleanup, actual HurtArea event counts1→2 with no automatic3, and36 facing/camera/source-tip orientation comparisons. Selected final weapon contact/prepare frames inspected; original baked attack dagger is excluded by empty-hand body pose. Existing UID fallbacks remain. Input fixture/snapshots/logs: tests/weapon_combo_check.gd/.tscn and docs/validation/weapon-combo. Source cache and real saves untouched. Full-map feel/all charge collision-target-return cases and independent owner review not run; no full-task acceptance.

W06 authoritative final result: Compatibility-rendered103/103 after adding explicit loads for all five weapon FX. Earlier98/98 lacked a pre-existing spear-sweep PNG in the disposable copy; import repaired only that copy, preimport logs retained. Final log has no missing-resource/script/parse error; UID fallbacks and16 ObjectDB /1 resource exit diagnostics persist. Evidence docs/validation/weapon-combo; details in inventory feature record.

W07 (2026-11-17): user supersedes carry pose with original Player attack animation, Player-over-active-weapon depth, airborne dagger out/back and axe jump/downward slam. Bao Player combat/presentation; no enemy AI/map changes. Godot4.7.2 Compatibility rendered tests/weapon_combo_check.tscn final129/129 (no script/parse/missing-resource error). Actual Player physics on floor, wall/ceiling blocks, dagger peak/outward/return, axe ground-only damage, stationary actual crab hurt callbacks, attack body frame, downward streak/upright shock, interruption/fall restoration, main/offhand depth both camera projections and pixel silhouette occlusion covered. W06 click/input/hit/direction cases retained. docs/validation/weapon-aerial has logs/screenshots; inspected air/impact/Player-over-weapon frames. Initial126/127 was fixture spawn relocation carrying Player before charge, corrected by placing target before tree entry; short headless runs incomplete; rendered128 predates final assertions. Existing UID fallbacks,24 ObjectDB/1 resource exit diagnostics persist. Native full-map feel/balance/independent review remain unrun, no teammate acceptance or unrelated task closure.

## C01–C05 — F2 camera views (2026-11-19)
Godot4.7.2 Compatibility in disposable ArcanaViews copies: camera139/139 and actual basement/Player/HUD29/29 pass. Startup/cycle, collision regression, mouse ownership, FPS eye/strafe/reticle/body restoration, Top-down pointer/skill snapshot, and pause/dialogue/death gates exercised. Final screenshots reviewed after UI scaling and correct late-frame marker fading. Full-map manual traversal/feel and independent acceptance pending. Vendor UID/case warnings and Player shutdown3 ObjectDB/1 resource diagnostics remain; no source cache/real save modified. Exact scope, checks, initial failed-history and evidence: docs/camera-views-2026-11-19.md and docs/validation/camera-views/. No teammate sign-off or unrelated task closure.

C06 camera freed-instance regression (2026-11-19): isolated Godot4.7.2 Compatibility fixture reproduced reported typed-loop assignment errors before fix (147 checks,5 failures). Fixed147/147 with no script errors/empty stderr; expired FPS visuals tested through pause, view switch and rig removal, plus expired third-person blade and checkpoint marker cleanup. Logs: docs/validation/camera-views/freed-*.log. No new full-basement/manual acceptance or reviewer agreement; source cache and real saves preserved.

C07/C08 (2026-11-20): isolated Godot4.7.2 Compatibility camera154/154 and actual Player/HUD67/67 PASS, no script/parse errors. Fixed angle/distance under obstruction, cursor projection, complete regular weapon combos, live combat grip/tip correspondence, original4 Blade frames including charged attack, and menu/equipment/view cleanup covered. Test-platform Top-down screen-anchor drift0.0px over45 samples. Representative final screenshots inspected. Known vendor/exit diagnostics and manual all-map/charge-contact/reviewer limitations remain explicit in docs/camera-views-2026-11-19.md. Evidence docs/validation/camera-views/c07-c08/. No source engine run/real saves, teammate sign-off or unrelated acceptance.

C09 (2026-11-20): isolated rendered Godot4.7.2 floor + actual Player/weapon pose methods reproduce48/177 failures before fix; after fix177/177 pass. Down axe y0.900→-0.036 before, y0.900 retained after; down dagger0.996→-0.056 before, native height retained after. Source depth correction retains nearest front depth only in Top-down; projected grip, up/back occlusion, terrain depth flags and TPS offset checks pass. Four after images inspected against before. Initial unentered-FSM fixture excluded from acceptance. Evidence docs/validation/camera-views/c09-depth/. Known vendor/exit diagnostics, full-map/later-combo/charged-pose/manual review limits retained; no teammate acceptance.

## M02 menu T / ultimate pause — 2026-11-21
Isolated Godot4.7.2 Compatibility actual Player + its existing HUD SkillTree + camera/floor and real cinematic/ultimate callbacks:65/65 PASS using tests/skill_tree_menu_check.tscn -- --pause-only. Injected skill_tree/ui_cancel actions cover8 ultimates,15 T presses within each cinematic, gameplay completion/rage consumption/cooldown, ordinary reversal, external pause preservation, abort, book/cinematic mutual exclusion, reopening and teardown. Before-incomplete logs reproduce low-HP healing and stranded pause for wind/fire/ice; this old disposable copy lacked some resources and hit frame limit, so NOT a complete baseline pass. Initial-timing run63/65 sampled WindUltimate before3.6s elapsed and queued input after teardown; fixture corrected to wait full duration/drain input. Final65/65, no parse/script/missing-resource/autoload error. Existing vendor/Dialogic UID warnings and shutdown3 ObjectDB/1 resource diagnostics remain. Fresh disposable import stopped during unrelated FBX imports after necessary fixture resources were available; final runtime ran after stopping importer. Source caches and real save untouched. Evidence docs/validation/skill-tree-menu. M01 HP assertions deliberately excluded pending user's char_heal replacement/refund choice; no health fix claimed. Native full-map/manual review not run; no owner acceptance or commit/push.

## M01/M02 final timed regeneration — 2026-11-21
User-approved1HP every60/40/20 gameplay seconds at ranks1/2/3 implemented. Godot4.7.2 Compatibility on actual Player/HUD/cinematic isolated scene:99/99 PASS, full default fixture (no exclusions). Controlled elapsed-delta checks prove all three approved intervals, no early recovery, HP cap, no full-health credit, no-rank/death exclusion, rank-change/removal reset, instant full-heal boundary, external pause/resume and unchanged SP/purchase history. Real physics runs19.5 active seconds at rank3 with no heal, opens T for2s crossing wall-clock20s without heal, then closes and recovers1HP after the remaining active time. Opening/spamming T no longer heals. All8 ultimate cinematics freeze regen and complete without stranded pause, then menu reuse/abort/teardown pass. Evidence: docs/validation/skill-tree-menu/regen-final.log and regen-final-errors.log. No script/parse/resource-load/autoload failure; inherited vendor/Dialogic UID warnings and shutdown3 ObjectDB/1 resource diagnostics persist. Source cache/real saves untouched; existing isolated imports reused. Native full-map/manual feel and independent acceptance not run; no commit/push. Earlier M01 pending/failing descriptions are superseded by this full99/99 result.

## Dash priority / B3 camera — 2026-11-21
Static implementation complete; runtime behavior unverified. `weapon_attack.gd` routes eligible dash before attack phase updates and buffered-click capture, so state exit clears attack through established cleanup. B3 CameraRig overrides only its scene instance to distance10.8/focus1.1, versus shared defaults12/1.3. Required Godot playtest: initiate dash during regular attack, charge, combo/link and hit phase, check immediate dash and hit/weapon cleanup; enter B3, traverse beneath lowest ceiling, inspect framing/occlusion and transitions. Not run. Scope/file-level record in docs/project-changes. No approval or gameplay acceptance inferred.

## Rune charms and flat skill bonuses — 2026-11-21 (before implementation)
User approved six rune charms (no new armor), renamed baseline charm, flat weapon-match skill damage and Ice Shield one-hit behavior. The exact numeric conversion table and owners/acceptance/integration boundary are recorded in tasks.md. Scope covers ItemCatalog/InventoryState, Player skill/status/damage/death hooks, Skill Tree descriptions, and GameManager's existing respawn registration only. No enemy, map, potion crafting/loot, slash, ice-shield FX, or SaveSystem schema work. Planned checks: icon/catalog/equip and old charm restore; all six effect boundaries; single-hit shield; flat matching-weapon damage; approved rank/value conversions; death flow with and without Brimstone; `git diff --check`. No runtime verification or test run at implementation start.

## Rune charms and flat skill bonuses — 2026-11-21 (implementation status)
Implemented: six rune charm definitions in ItemCatalog (existing P grant-all reaches them); Bùa ma pháp retains ID `charm`, uses arcane rune, and gives +1 elemental skill damage. Amber adds +1 damage to each fire burn tick; Binding adds 1 second to slow/freeze durations; Blood attempts a 10% +1 HP heal on weapon/skill hit; Brimstone is consumed on respawn and restores 2 HP; Sky adds 0.5 movement speed; Time and Haste reduce active/ultimate cooldown by fixed seconds. Matching main-hand resonance adds 2 skill damage; resonance enchant adds +1/rank and affliction adds +1 status second/rank. Ice Shield absorbs the entire first incoming hit. Approved percentage conversions for Gale, Shatter, Searing Knife, Parry, Dash, Speed and Fire self-costs are in place and displayed as fixed amounts.
Static checks: seven rune image paths exist; scoped `git diff --check` passed; old listed percentage formulas/descriptions no longer matched the search. No Godot parser, runtime, manual playtest or tests were run. Therefore code integration is implemented but behavior is not runtime-verified; especially Brimstone needs the required death/respawn playtest. User approval was explicit for the recorded numeric mappings; no independent teammate/reviewer acceptance is inferred.
Open: Hồi Phong still lacks behavior call sites; only its text is converted to +1m/+1m/s. Wind ultimate still multiplies movement speed by 1.5. The attempted change to +3m/s was rejected by automatic review as outside the approved conversions and was not retried. Other critical probabilities intentionally remain percentages. No armor, drop, crafting, maps, enemies, save schema, real saves, cache cleanup, generators, commit or push changed.

## Dash key and action cancel — 2026-11-21 (before implementation)
Owner Bao Player/input states, input settings and HUD key help. Project InputMap already has Q for quick item and Shift for dash, but saved user bindings may preserve the formerly reversed default, so migrate only that exact pair. Set Player base dash cooldown to2 seconds, keeping prior rank-based fixed reduction. Use existing DashState to cancel weapon attack and skill cast; keep stamina cost and spent skill cooldown. Inspect project/settings input, PlayerState and state cleanup, HUD hint, then `git diff --check`. No tests/playtest run at implementation start.

## Dash key and cancel — implementation status (2026-11-21)
Implemented the old swapped-default migration in GameSettings while preserving all other slots, set Player base dash cooldown to2.0s, call dash from the active skill cast state, and clear skill aim when a dash begins. Attack-state dash priority was already present and remains. Skill cooldown is initialized at cast entry and is intentionally not refunded on interruption; DashState still handles stamina, invulnerability, movement and cooldown.
Static checks: source review confirms InputMap already defaults Q to quick item and Shift to dash; changed scripts implement exact old-pair migration,2s base and SkillState dash-before-timer. Scoped `git diff --check` passed. No Godot/runtime/input test performed; cleanup and timer acceptance remain unverified. Existing user input settings outside workspace were not edited. No other system or reviewer acceptance claimed.
## EnemyPlacement — fixed encounters and clear portals (2026-11-22)

Godot 4.7.2 Compatibility, rendered on a disposable project copy with a unique custom user directory. Final sweep passed **76/76** checks and exited 0. The scene-tree fixture opened split B1 and exercised the existing enemies' damage handlers and death animations. Injected F input through the viewport used the production InteractiveArea3D and GameManager transition callbacks.

| Check | Result |
| --- | --- |
| Authored roster and placement support | B1 8, B2 5 including Undead Executioner, B3 one Dark Fairy. Physics rays hit world floor at each authored enemy, forward portal, and arrival tested. |
| Clear gate | Hidden and inactive on entry and through partial clear. B3 remained closed during Dark Fairy's phase change. Final death completed before each portal opened. |
| Navigation through exits | F before clear was inert. F after clear reached split B2, B3, and Castle in order. Return door F interactions reached split B2 and B1. |
| Persistence | Cleared in-memory flags, reloaded the isolated save, and verified three split clear flags and the existing B2 prerequisite. Revisited all three floors with the portals open and no authored enemies restored. |

The first probe was excluded because its directory filter omitted the real KayKit vendor dependency, its save directory was unwritable, and it counted dropped pickups as enemies. A corrected rendered forward/re-entry sweep passed 68/68, then the final sweep also covered save reads and return doors. The engine emitted vendor UID fallbacks and retained-resource diagnostics at shutdown (one resource still in use); no final gameplay script/parse error appeared. Manual combat balance and full on-foot traversal were not exercised. Existing checkpoint recovery and independent owner review were outside the tested acceptance boundary.

### B3 exit rollback follow-up (2026-11-22)

Restored the original Door_b3_exit node block verbatim from the branch baseline. No forward portal instance or Castle target remains in B3. Rendered Godot 4.7.2 Compatibility in the disposable copy passed 77/77 checks and exited 0. F at the restored exit stayed in B3 before and after Dark Fairy's defeat. Defeat still saved B3 clear, and the B1/B2 forward portals, saved clear state, and both reverse doors passed. The retained-resource shutdown diagnostic persisted. This result supersedes the previous B3-to-Castle check.

## Garden / basement verification — 2026-11-23

G01–G03 implemented and focused runtime checks pass. G04 focused verification complete;
full manual traversal/combat and independent owner review remain NOT RUN. This does not
close unrelated basement tasks or claim teammate agreement.

Environment: Godot 4.7.2 official, Compatibility renderer (ANGLE / AMD Radeon 780M),
disposable C:/Users/BaoHo/AppData/Local/Temp/ArcanaGarden-20261123,
custom user directory ArcanaPlacement-Garden-20261123. Command:
`Godot_v4.7.2-stable_win64_console.exe --path <copy> --rendering-method gl_compatibility --script res://tests/basement_clear_portal_check.gd -- --isolated-copy`.
Final check5: **127/127 PASS, exit 0**, no gameplay SCRIPT ERROR, parse failure or
Dialogic expression error. Source cache and real save/settings were not used for writes.

### G01 — Garden / basement route
PASSED: real viewport F through split B1 → B2 → B3 → garden, garden → B3 → B2 → B1.
B3 exit refuses travel before boss clear and opens after terminal defeat. Physics rays
confirm authored enemy positions, entrances/exits, garden arrival, merchant and all eight
plot centers have floor support. Existing reverse route and saved clear flags pass.
Player positioning is controlled by the fixture; complete on-foot traversal is NOT RUN.

### G02 — Revisit persistence
PASSED: Executioner terminal signal is saved before death animation cleanup, then actual
scene transition to B1, save reload, and B2 revisit leave exactly four living encounters.
Ordinary-enemy death persists through a second revisit, leaving three living encounters;
partial clear keeps the forward portal closed. Full B1/B2 clears persist. Dark Fairy phase
change does not clear B3; final defeat persists after garden return and save reload.
Only confirmed authored defeat keys persist; ongoing health/AI state is not saved. Runtime
spawned summons and unrelated infinite-spawn zones are outside this adapter's scope.

### G03 — Garden farming and merchant
PASSED: eight existing plots bind to the controller; F opens greeting and locks Player,
Bắt chuyện / Mua bán / Rời đi are present, F activates focused chat, shop buttons buy the
four existing crops for exactly four SP, zero SP rejects further purchases. F at soil
opens planting, consumes one seed and uses a garden-prefixed plot key. Early harvest is
rejected; timestamp advanced by the fixture past 90 seconds survives actual save and
scene reload; F harvest grants one produce and repeated harvest grants nothing. Leaving
releases Player/menu. The legacy sketch scene retains default node path/unprefixed keys
by source inspection; full sketch runtime regression was not run.

### G04 — Dialogue and viewport
PASSED: greeting, chat and shop panel bounds in 480×270, 1280×720, 800×800 and 540×960;
actual Dialogic compact style selected and textbox bounds pass at those four sizes.
1280×720 screenshots of shop and ordinary dialogue were inspected: readable content,
inside viewport. Shop has bounded scrolling and back navigation. Existing Dialogic
choice offset was moved above the textbox; individual choice geometry was not separately
asserted. Full physical-mouse/controller UX and all other timelines remain unverified.

Evidence: docs/validation/garden-basement-2026-11-23/runtime.log,
runtime-diagnostics.log, garden-shop.png, garden-dialogue.png.
Initial test-copy failure: older reusable copy lacked KayKit OBJ dependencies; source
vendor files copied into disposable project and reimported, without source generators.
An interim test launched before import completion still had missing UID/dependency
errors and is not counted. A fixture directly referencing Conversation before autoload
initialization caused a compile failure; changed to runtime load. An interim mushroom
sample timeline exposed its pre-existing escaped-condition parse error; final dialogue
check uses the production door_locked timeline, leaving that unrelated sample unchanged.
Vendor reimport also reports unused Medieval OBJ author-machine texture paths; final
exercised scenes load successfully. Final runtime diagnostics retain vendor UID text-path
fallbacks, 19 ObjectDB instances and one retained resource on shutdown; no claim these
project-wide cleanup issues are repaired. No independent reviewer acceptance/commit/push.

## G05/G06/G07 — Garden cells, Dialogic and speaker portraits (2026-11-24)
Implemented and focused rendered verification passed157/157, exit0. Godot4.7.2 Compatibility
in the previously recorded isolated ArcanaGarden copy/custom save directory. Same invocation
as G01–G04; final output portraits3.log, diagnostics portraits3-errors.log.

### G05 — Expanded marked cells
PASSED:32 actual cells, each with label and physics floor support; closest-cell F planting;
new cell independent of legacy garden/Plot_01 crop; both timestamps survive actual save and
stage reload; early harvest rejected, mature harvest exactly once without clearing neighbor.
Overhead screenshot inspected: four groups around central path, expanded soil cells with
numbered markers. No floor/collision generator used. Full on-foot traversal remains unrun.

### G06 — Real Dialogic conversation
PASSED: F opens actual timeline with no custom greeting panel; actual Bắt chuyện/Mua bán/
Rời đi choice labels; chat returns to greeting; purchase handoff/insufficient SP/shop back/
leave/Escape cleanup; prior split-stage forward/reverse and boss-persistence regressions.
Textbox and all three choice bounds pass480x270,1280x720,800x800,540x960. Dialogic canvas105
renders above HUD. Previous interrupted revision4 had passed153/153; subsequent portrait
work extends that same suite. Full physical mouse/controller UX remains unrun.

### G07 — NPC and Player images
Root cause (static): both .dch portrait image overrides pointed at nonexistent
assets/dialog/characters PNGs. Implemented AtlasTextures from actual existing NPC/Player
sprite sheets. Added Foxy reply to the chat branch. PASSED: actual speaker-mode container
contains each character's expected visible AtlasTexture;1280x720 captures inspected after
portrait fade-in/frame draw: mushroom and Foxy appear inside portrait panel beside their
own dialogue text. NPC and Player swap with the active speaker. No new generated bitmap.
First test incorrectly queried joined-character API for speaker-only containers; fixture
corrected to inspect speaker containers. Initial capture preceded fade completion; final
fixture waits90 physics frames and frame_post_draw. No gameplay fix needed for these
fixture issues. Final run has no SCRIPT ERROR/parse/Dialogue expression failure; inherited
vendor UID text-path warnings,19 ObjectDB instances and1 retained resource remain at exit.
Evidence: docs/validation/garden-portraits-2026-11-24/runtime.log, runtime-diagnostics.log,
npc-portrait.png, player-portrait.png, garden-cells.png. Source caches/real saves unchanged
by the isolated test; incoming editor/cache changes retained. Independent owner acceptance
not supplied; no commit or push. Unrelated basement checkboxes remain unchanged.

### G08 — Remove cell numbers (2026-11-24)
Implemented user-requested label-only correction in garden.tscn:32 numeric Label3D blocks removed;32 soil cells with existing stable names, positions/resources preserved. Existing regression assertion updated to require no Label child. Static count checks and git diff --check pass; runtime NOT RUN for this reversible presentation change. Prior157/157 remains historical, not a new run. No independent review, commit/push; incoming work preserved.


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
## G09–G12 — Milestone 1 Garden potion brewing (2026-11-25)

Tested working tree based on `features/BasementandGarden @ 1e410e4f`, including the
incoming Garden scene. Godot 4.7.2 (ed1daf0bf), Compatibility renderer via ANGLE.
The three final rendered runs exited 0. Runs used a copied project and dedicated
`user://` directories. The source Garden and tracked UID cache match their incoming
SHA-256 hashes.

| Route and case | Status | Observation |
| --- | --- | --- |
| Direct Garden, seed shop | PASSED | F opens the actual merchant. Mua bán buys three cucumber and two pineapple seeds for five SP. Esc returns to dialogue. |
| Direct Garden, plant and harvest | PASSED | F selects and plants individual cells. The fixture ages the timestamps; ripe F harvest gives two of each crop. B → Vật phẩm shows the same quantities. |
| Direct Garden, dialogue to Brew | PASSED | Actual Điều chế Thuốc choice beside Mua bán. Player remains locked across handoff. Up/Down moves focus, F confirms, Esc and Đóng both return to gameplay. |
| Direct Garden, missing ingredients | PASSED | Seeds alone, no produce after exchange and one missing crop each keep the control disabled. Invoking a disabled confirmation leaves inventory unchanged. |
| Direct Garden, recipe/art | PASSED | Panel shows owned / required for both crops and one Bình hồi phục, with the first 32×32 frame of the specified great health potion sheet. Rendered screenshot inspected. |
| Direct Garden, repeat and save | PASSED | Two available pairs produce exactly two potions. A third confirmation made in the same function call spends nothing. Counts and disabled state update immediately. Disk contains both final produce counts and the potion stack. Source inspection shows one existing save call per successful Brew. |
| Direct Garden, next harvest | PASSED | A third cucumber harvested after brewing restores cucumber to one and leaves pineapple at zero, both in the controller and on disk. |
| Direct Garden, B → Tiêu hao and Q | PASSED | The potion is visible and assignable to the existing quick slot. Physical Q heals to full and consumes one. Full HP consumes none and displays no new indicator. The upper-right icon appears and hides after roughly one second. Rendered screenshot inspected. |
| Direct Garden, physical 2 binding | PASSED | Physical 2 selects `active_skill_2` without consuming a potion. |
| Physical 2 as potion shortcut | BLOCKED | Conflicts with the active skill binding. G12 awaits a decision about that binding. |
| Continue from the configured main scene | PASSED | A new process loads the earlier isolated save via GameManager startup. Starting the configured main scene continues at `garden_start`, with one assigned potion and harvested counts 1 cucumber / 0 pineapple. |
| Legacy version-1 saves | PASSED | Synthetic payloads containing a potion without a quick key and with an existing `consumable` UID both load. The assigned potion works via Q. |
| Split B1 → B2 → B3 → Garden regression | PASSED | Existing F route fixture loads Garden through the boss-gated exit, verifies all four choices at 480×270, 1280×720, 800×800 and 540×960, and retests seed trade, chat, back, leave and farming. Both reverse routes also pass. |
| Full on-foot run from a fresh configured main scene | NOT RUN | Split route uses controlled positioning and encounter completion. Continue starts the configured main scene with a saved Garden checkpoint. |
| Manual physical input and legacy sketch playtest | NOT RUN | Test runner injects Godot keys and invokes UI actions. Sketch keeps three options by the Garden-only choice condition. |
| Disk-write failure / recovery | NOT RUN | SaveSystem v1 reports open failures to the log and provides no write result or rollback. Successful Brew uses the standard combined save, with no change to that contract. |

### Reproduction

Use a disposable copy with imported assets, enable `application/config/use_custom_user_dir`
and set `application/config/custom_user_dir_name` to a new name beginning with
`ArcanaPlacement-`. In PowerShell, use a dedicated writable APPDATA directory for the
test processes. Keep the same APPDATA directory for the first two commands. Use a
different one for the split route so it has its own save. Set `$godot` to the Godot 4.7.2
executable and `$copy` to the copied project.

```powershell
& $godot --path $copy --rendering-method gl_compatibility --resolution 1280x720 --script res://tests/basement_clear_portal_check.gd -- --isolated-copy --brew-only
& $godot --path $copy --rendering-method gl_compatibility --resolution 1280x720 --script res://tests/basement_clear_portal_check.gd -- --isolated-copy --brew-continue
& $godot --path $copy --rendering-method gl_compatibility --resolution 1280x720 --script res://tests/basement_clear_portal_check.gd -- --isolated-copy
```

Direct Garden passed **33/33** (`brew-rendered-v4`), Continue and legacy passed **6/6**
(`continue-rendered-v4`), and split route passed **162/162** (`split-rendered-final`).
Local stdout, stderr and engine logs are in the ignored
`.godot/ArcanaBrew-20261125-73d194/` directory. Screenshots `brew-panel.png` and
`brew-used.png` are under `userdata/ArcanaPlacement-Brew-73d194/`. The final runs
have existing vendor UID fallbacks, ObjectDB leakage (3, 4 and 19 instances,
respectively) and one retained resource each on shutdown. No final gameplay script
or Dialogic expression errors were observed.

An early compile probe failed because the SceneTree fixture referenced the Player class
before autoload registration. The fixture now accesses the Player node at runtime.
The first rendered run exposed PauseMenu consuming Esc before the shared farm panel.
The panel now handles cancellation at the input phase. A subsequent rendered run
exposed a fixture timing error after closing Inventory; closing waits for two process
frames. The fixture now waits before sending the next gameplay input. All three
final runs above completed. Independent teammate review remains unrecorded.


## G13–G17 — Milestone 2 combat potions (2026-11-25)

Baseline was `features/BasementandGarden @ 1e410e4f` plus the existing Milestone 1
working tree. Lam reports verifying Milestone 1. The user confirms Bao's permission
for both combat points and chose to keep physical 2 on skill slot 2 for this milestone.

Godot 4.7.2 (ed1daf0bf), Compatibility via ANGLE, isolated save directories.
Final rendered totals are **43/43** direct Garden/combat, **2/2** Milestone 2 Continue,
**33/33** healing regression and **6/6** healing Continue/legacy. All exited 0.

| Case | Status | Evidence |
| --- | --- | --- |
| Garden Hộ mệnh and Cường lực recipes | PASSED | Actual NPC and Brew panel accept broccoli + spinach or broccoli + pineapple, each at one of each crop for one potion. Each row shows live ownership and its requested 32×32 frame. |
| Brew confirm, count refresh and exhaustion | PASSED | Rapid confirmation against shared broccoli stock caps both stacks at four. Shared recipe counts update immediately and disk contains the new produce and both stacks. Keyboard focus skips disabled recipes, follows the enabled recipes and reaches Đóng. |
| B and Q for each new potion | PASSED | Actual B → Tiêu hao buttons assign each item. Q takes exactly one bottle on success, including for Hộ mệnh at full HP. |
| Key 2, HUD and Inventory labels | PASSED | Q labels the consumable slot. Physical 2 selects skill slot 2 per the final user decision, with the weapon and potion counts retained. The earlier weapon-switch request is superseded. |
| Hộ mệnh allocation and ordinary mitigation | PASSED | 5 current HP yields a 3-point shield. Reuse after break at 3 current HP yields two points. A covered hit consumes only shield points. |
| Hộ mệnh with parry, immunity and Ice Shield | PASSED | The actual parry state and both immunity checks preserve potion shield. The existing Ice Shield gate consumes its one hit first. The fixture sets up Ice Shield directly. |
| Hộ mệnh overflow, break and timeout | PASSED | A 5-damage valid hit through a 3-point shield removes 2 HP. Break hides the shield gauge and badge while the strength badge remains. A fresh shield is present late in its eight-second window and expires on gameplay time. |
| Cường lực ordinary melee | PASSED | The same ordinary combo and actual hitbox overlap yield exactly one hit at 1 → 2 → 1 damage before, during and after the effect. A separate unmodified hitbox owned by Foxy still emits 7 damage. |
| Other damage routes | NOT RUN | Full charged attack, skill, projectile and DoT gameplay regressions were not run. Source inspection shows only the ordinary combo enables the modifier, and the separate HitArea default-path probe passed. |
| Two HUD effects and pause | PASSED | Both icons, separate countdown values and shield gauge are visible together. Inventory B and Escape pause both freeze the timers. Captured and visually inspected the combined HUD and three-recipe panel at 1280×720. |
| Duplicate use | PASSED | Both Q rejections display a reason and retain count. Strength keeps its remaining time. B → Sử dụng also reports the active strength effect and preserves the stack. |
| Lethal combat hit and respawn | PASSED | Incoming 5+shield damage uses the real hurt and death flow. Shield and strength vanish before the death delay. Actual Garden checkpoint respawn has full health, no effects, and the post-use counts. |
| District/scene change and Continue observation for Mốc 4 | PASSED | Garden → configured main scene clears transient potion effects. A new process continues at the Garden checkpoint with the paid counts and Q assignment, with neither runtime buff restored. |
| Healing regression | PASSED | Mốc 1 Garden suite covers purchase, planting, harvest, focus, repeated Brew, later harvest, full-heal/exact-one, full-HP no-op and healing HUD. Existing v1 save and Continue cases pass. |
| Wave reset, hardware controls and disk-error recovery | NOT RUN | Wave/encounter code was outside this change. Death used the actual Garden checkpoint. Inputs are injected through Godot. Standard SaveSystem v1 has no write result/rollback. |

### Combat integration and run instructions

Incoming damage flows through `Player._on_hurt_area_3d_hurt()`, which retains the Ice
Shield gate, then `PlayerState.take_damage()`, where the potion absorbs damage after
invincibility and successful parry checks and before HP damage. The ordinary combo in
`weapon_attack.gd` opts its specific hitbox into one contact-time adjustment in
`HitArea3D.hit()` after the current damage calculation. State transitions, timing,
wave reset and scene loading continue to use their original implementations.

Use the disposable-copy setup from Mốc 1 above. Keep one dedicated APPDATA directory
for the first two commands and a separate one for the last two.

```powershell
& $godot --path $copy --rendering-method gl_compatibility --resolution 1280x720 --script res://tests/garden_combat_potions_check.gd -- --isolated-copy
& $godot --path $copy --rendering-method gl_compatibility --resolution 1280x720 --script res://tests/garden_combat_potions_check.gd -- --isolated-copy --continue
& $godot --path $copy --rendering-method gl_compatibility --resolution 1280x720 --script res://tests/basement_clear_portal_check.gd -- --isolated-copy --brew-only
& $godot --path $copy --rendering-method gl_compatibility --resolution 1280x720 --script res://tests/basement_clear_portal_check.gd -- --isolated-copy --brew-continue
```

Local evidence is under the ignored `.godot/ArcanaPotions2-20261125/` directory.
Final log stems are `m2-final`, `m2-continue`, `healing-final` and `healing-continue`.
`potions-brew.png` and `potions-both-active.png` are in the isolated Mốc 2 user
directory. The fixture supplies harvested produce directly for Mốc 2, drives the
actual Garden NPC and B menus, and uses a controlled target position to exercise
weapon contact and incoming damage. It also waits real gameplay seconds for expiry.

Earlier healing regression exposed focus stopping at disabled recipes. The Brew
panel now links its enabled buttons and close button. The first rendered Mốc 2
run compared two physics-frame samples as if a process tick was guaranteed between
them. The repeat-use test now establishes elapsed time before retrying and accepts
equal or decreasing time only, with the rejection message and unchanged count also
required. Final runs retain vendor UID fallbacks and ObjectDB/resource shutdown
diagnostics. No final gameplay script or Dialogic error was observed. Bao's
implementation authorization is recorded. Independent patch review is unrecorded.


## G18–G23 — Milestone 3 venom potion (2026-11-25)

Working-tree baseline is `features/BasementandGarden @ 1e410e4f` with Mốc 1–2 and
the team's existing changes. Lam approved Mốc 3. The final user decision keeps 2
on skill slot 2. Godot 4.7.2 (ed1daf0bf) Compatibility via ANGLE ran in an isolated
copy with independent save directories. The final Garden → Castle run passed
**56/56**. All four existing-potion regression runs also exited 0.

| Case | Status | Observed result |
| --- | --- | --- |
| Garden Brew, icon, combined save | PASSED | Real merchant lists the 32×32 venom frame. Fourteen exchanges each charge one cucumber and spinach. A fifteenth attempt cannot craft. Saved counts contain both produce and potion updates. |
| Assign B → Tiêu hao, real F Garden → Castle, Q and 2 | PASSED | The assigned potion goes through the existing Q slot. Physical 2 selects skill slot 2 and leaves the weapon and bottle count intact. Each accepted Q subtracts one bottle, including on disk. |
| Camera snapshot, horizontal limit and near-vertical fallback | PASSED | Real active Camera3D orientation drives the throw. On Castle F1 the unobstructed launch goes 4 m horizontally. Rotating the camera during flight leaves the first target fixed. A near-vertical camera uses Foxy's facing. |
| Castle wall, stair edge and invalid launch | PASSED | The authored wall shortens the throw to its near side. The stair edge lands on the Castle ramp around Y=7. Unsupported launch is rejected with the bottle retained and a gameplay reason. |
| Simultaneous flights and active zones | PASSED | A second bottle spends one while the first is airborne. Four independently timed regions coexist. Source imposes no active-zone cap. |
| Main throw A, same A at roughly 2 s, new B | PASSED | First impact creates A. Second impact restores A to 8 s with the same center, visual and damage phase. B lands outside A, starts its own clock and leaves A's deadline intact. |
| Atlas loop and visibility | PASSED | First four strict packed frames at 65 ms each loop on the ground and use the light-green palette. Flight alone leaves the infection icon hidden. The visual starts at impact and hides when the zone expires. Inspected Castle captures at 1280×720. |
| Enemy tick, exit, floor and occlusion | PASSED | A living Skeleton loses one HP after one second. Leaving the radius stops subsequent hits. The other floor and a solid test wall each block damage within the horizontal footprint. Existing hurt/invulnerability behavior still applies. |
| Foxy exact 2 s and shorter exposure | PASSED | On entry the icon appears. After leaving, exactly 2 s produces one final HP tick as the icon clears. A 1.5 s exposure displays the icon and expires without a tick. |
| Overlap and pause | PASSED | The two overlapping zones select the longer expiry with one two-second damage cadence. Escape pause holds flights, zone clocks, infection and the next scheduled damage. |
| Lethal infection and Castle checkpoint reset | PASSED | Foxy's health reaches zero and infection/icon clear before respawn. The old encounter continues advancing its zone clock during death. Castle F2 reload removes all old potion nodes and retains paid counts. Fresh enemies spawning in the same footprint receive no stale hit. |
| Defeat, EXP and Castle F2 wave-clear | PASSED | Poison defeats the nine test-positioned enemies spawned by the actual three Castle EnemyZones. All three zones clear, the exit unlocks, and a regular EXP pickup reaches Foxy. |
| Bình hồi phục regression | PASSED | Garden 33/33 and Continue/legacy 6/6. |
| Bình hộ mệnh and Bình cường lực regression | PASSED | Garden/combat 43/43 and Continue 2/2. |
| Manual on-foot combat, hardware input and other maps | NOT RUN | The fixture injects Godot input and controls positioning, local Camera3D orientation, initial harvested stock, drop-target HP, and some exact clock boundaries. Castle uses the authored navigation, walls, stairs, checkpoint and native EnemyZones. |
| Venom Continue in a new process and disk-write failure | NOT RUN | Castle reload and raw saved stock were checked. SaveSystem keeps its existing write-error behavior. |

### Integration boundary and reproduction

Lam's scene-local poison node calls `HurtArea3D.take_damage()` for a valid enemy tick.
Castle then uses the existing `Skeleton._on_hurt_area_3d_hurt()` /
`ArcaneEnemy._on_hurt_area_3d_hurt()`, EXP drop and `EnemyZone._on_enemy_tree_exited()`
paths. Foxy's periodic cost decrements HP directly, and lethal cost uses
`Player.die()` followed by the existing `GameManager.respawn()`. Bao or Duy can
review these call sites separately from patch sign-off. Their implementation files,
checkpoint handling, scene resources and wave reset rules have no Mốc 3 edits.
Range is measured horizontally. The search follows nearby floor and ramp support
in 0.25 m steps and checks world geometry along the actual launch arc.

Use the disposable copy setup above, with imported resources and a unique
`ArcanaPlacement-` custom user directory. Give each suite its own APPDATA path.
Reuse that suite's path for its Continue command.

```powershell
& $godot --path $copy --rendering-method gl_compatibility --resolution 1280x720 --script res://tests/garden_poison_potion_check.gd -- --isolated-copy
& $godot --path $copy --rendering-method gl_compatibility --resolution 1280x720 --script res://tests/basement_clear_portal_check.gd -- --isolated-copy --brew-only
& $godot --path $copy --rendering-method gl_compatibility --resolution 1280x720 --script res://tests/basement_clear_portal_check.gd -- --isolated-copy --brew-continue
& $godot --path $copy --rendering-method gl_compatibility --resolution 1280x720 --script res://tests/garden_combat_potions_check.gd -- --isolated-copy
& $godot --path $copy --rendering-method gl_compatibility --resolution 1280x720 --script res://tests/garden_combat_potions_check.gd -- --isolated-copy --continue
```

Local evidence is under `.godot/ArcanaVenom-20261125/`. Final log stems are
`venom-verified`, `healing-verified`, `healing-continue-verified`,
`m2-verified` and `m2-continue-verified`. Under
`userdata/ArcanaPlacement-Venom-20261125/`, `venom-castle-zones.png`
shows A/B without an infection badge and `venom-infection-hud.png` shows the
active badge when Foxy stands in the overlap.

The initial fixture parse error was fixed with an explicit Boolean type.
The early headless fixture could sample the HUD before its process frame and
looked for EXP after its auto-collection. It now waits for HUD layout and
observes actual EXP drops as well as collection. Rendered evidence prompted
a light-green remap of the selected atlas frames and immediate badge hiding
on lethal health change. Final runs have vendor UID fallbacks and existing
ObjectDB/retained-resource diagnostics at exit. No final gameplay script,
shader or Dialogic compile error was observed.

## N06 — B1 ladder dialogue zoom after TPS default (2026-11-25)
Before implementation: user reports the dialogue camera zoom toward the B1 ladder is not working after TPS became the default. Source review confirms `b1_clear.dtl` sends `story_ladder` before the ladder line and the story adapter applies a fixed pose/FOV. The old shot offset is `(0,7,5)` with FOV42; under the new TPS default that wider overhead pose can read as pulling back. This is a hypothesis; verify rendered actual-scene behavior in all three camera modes and exact restore.

N06 final result: Godot 4.7.2 Compatibility rendered actual basement story run in the disposable isolated copy with fresh `ArcanaStory-Zoom-20261125`. `basement_story_loot_check.gd` passed 61/61; engine exit 0. The B1 ladder focal point is centered with the tighter story shot in TPS, Top-down and FPS, and the prior camera pose/FOV restores when the dialogue ends. See `docs/validation/story-loot-2026-11-25/ladder-zoom-runtime.log` and inspected `ladder-focus.png`. The first rerun had a fixture-order mistake (mode switched after the story captured its saved pose); the fixture was corrected and the final complete rerun passed. Existing vendor UID fallback and ObjectDB/retained-resource exit diagnostics remain; no runtime errors or crash. Manual interaction and independent review remain NOT RUN.

## N07 — B1 clear story gate (2026-11-25, before implementation)
The user requests B1 clear dialogue after all B1 enemies are defeated. Existing implementation already polls all direct EnemyZone children, but the current fixture clears all zones at once and does not demonstrate the last-zone gate. Strengthen source clarity and the rendered regression: dialogue remains absent with one zone short and starts when the last zone reaches its clear quota. Preserve user's changed Player location. Run in an isolated rendered copy; don't infer reviewer agreement.

N07 final: The rendered latest-scene regression confirms that B1 story does not start while one `EnemyZone` remains incomplete, then starts after the final zone's clear signal. Camera FOV/view and Player interaction recover after dialogue. Godot 4.7.2 Compatibility: 63/63 PASS, engine exit 0; see `docs/validation/story-loot-2026-11-25/story-all-b1-runtime.log`. Test fixture drives each real zone counter and emits its existing clear signal; the full nine manual kills were not played. Existing vendor UID fallback and shutdown ObjectDB/resource diagnostics remain. A previous latest-scene run's exact-transform assertion was invalid after the rig resumed following; the final acceptance checks restored FOV/view/controls. Current F5 save resumes Garden and marks possession story seen, so run the current basement scene with F6 to inspect its edited Player transform and use the B1 clear path. Manual combat playtest and independent review NOT RUN.
## N08 — Empty B1 enemy zone blocker (2026-11-25, before implementation)
Static confirmation: basement_full.tscn configures B1 EnemyZone_B with no enemy_scene and clear_kills=3. EnemyZone.is_cleared() requires _defeated >= clear_kills, but the empty zone can never spawn/defeat enemies. Exclude zones without an enemy scene from the narrative clear requirement; test that this inactive zone does not block, while incomplete active zones still do.

N08 final root cause/fix: the latest full scene has B1 `EnemyZone_B` configured without an enemy scene but with `clear_kills=3`. The previous all-zone predicate waited forever for an impossible clear. Story gate now skips zones with `enemy_scene == null` and requires all active zones. Focused rendered run on the latest scene: 33/33 PASS, engine exit 0. The test deliberately leaves the empty zone at zero kills, keeps dialogue blocked until the final active zone completes, then observes the actual `cleared` signal start the timeline. Evidence: `docs/validation/story-loot-2026-11-25/story-b1-gate-runtime.log`. It does not manually defeat six spawned enemies. The full loot/story fixture remains blocked after this point by its unrelated `B1/ChestSpot` child assumption in the combined basement scene. No manual combat playtest or independent review.

## N09 — P menu, one-time enemy camps and checkpoint loss (before implementation)
Static findings: `ui/inventory_menu.gd` currently renders `Cheat · P` as an Inventory tab and routes the `cheat_menu` action into that same paused menu; `project.godot` already binds physical P. `EnemyZone` keeps only in-memory alive/defeated counts and its timer replenishes enemies while the zone has quota remaining; all Stage reloads recreate zone state. `GameManager.save_game()` persists inventory and XP immediately, while `respawn()` reloads the last checkpoint stage. Therefore camp no-respawn across death/Continue and XP/inventory checkpoint rollback need durable shared flag/snapshot state in `GameManager`/the v1 payload, without saving enemy health or resetting unlock flags.

Status before implementation: Bao and Duy approval for their ownership boundaries is reported by the user. The active feature's named shared reviewer is Lam, whose existing authorization covers an older bounded GameManager slice only. New durable snapshot/camp-state edits are BLOCKED pending Lam's approval; the independent separate-menu slice is authorized and may proceed. No implementation or runtime result claimed yet.

Planned checks: separate Inventory/P/Esc handoff; one initial population per camp and no defeated-slot re-spawn across death/process Continue; clear-gate completion; checkpoint XP and inventory restore after death; second checkpoint recaptures new values; world/unlock flags survive. Godot playtest is required for death/respawn behavior. No tests run at this planning point.

N09 P-menu slice implemented: `ui/inventory_menu.gd` no longer lists or builds cheat controls; new `ui/cheat_menu.gd` owns the separate P view and routes to the existing enchant page. Inventory B and cheat P hand off between their pause lifecycles; Esc/P close the cheat view. Existing physical-P action in `project.godot` is reused. Static path/diff inspection is pending; Godot UI interaction/playtest NOT RUN (not requested). Durable camp-kill and checkpoint XP/inventory rollback remain NOT IMPLEMENTED pending Lam's approval of new shared GameManager/save scope.
N09 static check: `git diff --check` passes for the menu and appended documentation; source references show the existing P action remains bound and is handled only by `CheatMenu`, while Inventory handles B/Esc and no longer contains the cheat tab or builder. This is source-level inspection, not parser/runtime proof.

N09 clarification: user supersedes XP rollback; future checkpoint snapshot restores inventory only and retains current XP/level/collected-EXP state and world unlock flags.

## N10 — Attack SFX and recovery input (before implementation)
Static findings: `BattleFX.play_skill_sound()` already loads the project's sword-attack and impact assets on SFX bus; the combo attack state currently has `PHASE_RECOVER` with horizontal movement stopped for the full recovery duration. `control_dash()` is checked before all attack phases, so dash interruption is already an intended path, but it needs acceptance/playtest under the requested recovery behavior. The Player routes ordinary hurt signals into the current state and `PlayerState.take_damage()` filters invulnerability/parry/potion-shield damage before HP handling.

Acceptance/check plan is recorded in `tasks.md` N10. New change is Bao-owned Player/combat scope and explicitly requested by the user. No code has changed for N10. Runtime playtest is required for damage, input and dash behavior; no test has been run at planning time.

N10 implementation result: swing sound is dispatched when each ordinary/charged attack begins; received-hit sound follows invulnerability/parry rejection in PlayerState and plays once for Ice Shield absorption. Combo completion sets a 0.5-second `Player.attack_input_cooldown` and transitions to Idle immediately; control movement/jump/carry/parry return to their regular states, while `control_dash()` remains first in the attack state's update and exits through its existing cleanup. Existing attack/hit audio assets and SFX bus are reused. `git diff --check` passes. Godot playtest for the sound, cooldown boundary, movement/jump/dash, active attack cancellation and hitbox/weapon restoration is NOT RUN, so behavior remains runtime-unverified. N09 inventory rollback and durable enemy camp state remain pending shared GameManager review; XP rollback is superseded by user clarification and is not planned.

N09 latest clarification supersedes the XP-retention note above: user explicitly wants death to lose XP/level back to the latest checkpoint. Keeping post-checkpoint XP is the current defect. No code changed for rollback; new shared save work remains pending Lam approval. Unlock flags must remain.
N09 resource note: Godot has generated `ui/cheat_menu.gd.uid` for the newly added standalone script. It is preserved as the script resource identity; it was not hand-edited.

N09 approval/status update: user confirms Lam approved the new shared GameManager/save scope. Proceed with v1-compatible XP/level/inventory checkpoint snapshots and persistent defeated spawn-slot state in existing world flags; preserve unlock flags and enemy health non-persistence. The latest XP rule is rollback on death.

## N11 — Enemy attack and hit SFX (before implementation)
Static inspection identifies `EnemyCharacter` as the shared class for current enemy families; their animation names cover `attack`, `attack2`, `skill`, `shoot`, `atk`, `phase*_castspell`, `phase*_closeattack` and `phase*_explosion`. `EnemyCharacter.take_damage()` runs after the state/hurt handler accepts damage, making it suitable for one received-hit cue. Planned implementation uses the existing BattleFX audio mapping, without changing enemy behavior. Runtime audio checks remain required and are not run at this point.

## N09–N11 implementation and verification status (2026-11-25)
Static review confirms a dedicated P overlay, finite EnemyZone slots, checkpoint snapshot/restore for player XP/level/collected EXP, inventory and defeated camp slots, and restoration of unrelated world flags. A death after a later checkpoint restores the enemy-slot baseline recorded at that checkpoint; kills after it return on death. Each defeated slot is not replenished during ordinary play. Common enemy animation-start and accepted damage hooks call the existing BattleFX sound helper. Player combo completion applies an attack-only cooldown and transitions to Idle after restoring the attack pose; dash remains the first AttackState control.

Existing OGG files for the four new SFX mappings were confirmed under the project's SFX assets. `git diff --check` completed without whitespace errors; Git emitted line-ending conversion notices for existing documentation files. No Godot parser, game run, audio audition, or required respawn/combat playtest was performed in this turn, so all gameplay behavior remains runtime-unverified. No test was added or run. Known limits: enemy attack sound matching relies on current animation names; audio levels and event timing need runtime review; save/write failure behavior remains the existing SaveSystem limitation. User reports Bao/Duy/Lam approval for their boundaries; no independent code review or reviewer sign-off is claimed. Pre-existing unrelated working-tree changes were preserved. No commit/push.

N10 parser-error follow-up (2026-11-25): fixed the reported inherited-member collision by renaming `PlayerState`'s helper constant from `BattleFX` to `PLAYER_HIT_FX`; child states' existing `BattleFX` declarations remain unchanged. Static diff check passes. No Godot parse/runtime run, so editor confirmation remains pending.

## N12 — B1 clear chest restore and B3 boss chest (before implementation)
Static findings: B1's `basement_floor_visibility.gd` reacts only to future EnemyZone `cleared` signals, so a zone already restored as clear on scene load has no event to trigger chest creation. The current combined scene contains `B1/ChestSpot`. B3 `EncounterProgress` consumes the Dark Fairy terminal defeat through `clear_portal.gd`, whose reusable `clear_reward` feature can create `floor_clear_chest.tscn`; the B3 scene has not configured a reward marker. Planned change: check completed active B1 zones on startup and guard against duplicate chests; add/configure a B3 reward marker and unique chest ID. Acceptance and scope are in tasks.md N12. No implementation yet. Tests/playtests remain NOT RUN unless requested. Preserve existing map working-tree edits.

N12 implementation result: B1 now runs its active-zone clear predicate once during scene startup and on subsequent clear signals; a missing/zero-quota zone does not block the chest; a scene-local guard prevents a duplicate. Thus a persisted clear with no prior chest can recover it on the next load. B3's Dark Fairy `EncounterProgress` now points to a reward marker and an independent chest ID; `clear_portal.gd` keeps the existing default ID for all other portal rewards. Static diff/reference inspection and `git diff --check` pass. Runtime creation, placement, chest interaction, loot save/reload and actual boss defeat were NOT RUN, so runtime acceptance is pending. No test was added or run. The pre-existing `basement_full.tscn` changes were preserved. No independent reviewer sign-off or commit/push.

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

### N30 FINAL — runtime-verified requested slice, 2026-11-27
Final rendered Godot4.7.2 Compatibility results: combat/burn/boss/parry/UI58/58 PASS and actual Garden/Castle fractional-HP/respawn8/8 PASS, both engine exit0. Existing quick-item HUD39/39 PASS, exit0; total105/105 in these three passing suites. Both bosses emitted3 attack animations during14s continuous0.5HP hits at0.2s intervals with burn refreshed every1.2s; each still accepts explicit parry and recovers. Dark Fairy completed transformation, phase2 attacks and defeat; Executioner successfully summoned and completed death. Burn overshoot, one-second expiry, reapplication/no stacking, pause/resume, damage through existing hurt, actual projectile/contact values, shield fractional overflow, fractional regeneration, clone liveness, both fire ultimate ignitions and learned gold pixels including selection/hover passed. Actual map transitions preserve0.5 and1.5HP; transient effects clear; death from0.5HP respawns at Garden checkpoint full-health with no potion effects. No final script/parse/compile/invalid-call failure in these two final new suites. Existing shutdown ObjectDB/resources-in-use warnings remain.
Screenshots inspected: gold/red HP frame is legible and fractionally filled; learned nodes have bright yellow fill/rings, selected+hover learned node stays gold; Dark Fairy boss bar and floating HP frame render with supplied art. These are controlled fixture captures, not a completed manual campaign. All35 selected source/staged implementation/test/asset hashes match. git diff --check and node --check tools/audit_gameplay_cleanup.mjs pass. Player scene and export diff exactly retain the starting user edits. Source uid_cache was already dirty; late observed SHA256A6380B34162FA25AD5A4DC346737A985D7D7A18E1EAE1FDF770462223F71AEAA is an observation only; no start checksum supports attributing external cache changes. No source editor import, hand-edit/reset, generator, commit or push.
Legacy suite limits are retained: potion38/41 failed checkpoint inventory/old UID expectations; EXP fixture incomplete at obsolete exp_points access, not part of105 passing assertions. Their source fixtures were not rewritten in N30; isolated copies only adapted custom-user-dir guards. Follow-up work would update these historical suites against current checkpoint rollback/skill_points contracts. Full manual campaign, all original bug input sequences, exports and independent reviewer/owner acceptance remain unperformed. Fixed burn overrides old burn-only bonuses; no substitute gear/evolution gameplay bonus designed. User-requested implementation is complete with this bounded runtime evidence; no claim of blanket project acceptance.
Evidence files under docs/validation/combat-balance-2026-11-27/:
- baseline.log: early pre-change intermittent-hit investigation and its uninitialized Player FSM / old summon-property errors; not final acceptance.
- combat-headless.log: initial46/47 focused run, preserved failure.
- combat-rendered.log: corrected48/48 rendered run before added pause/parry/pixel tests.
- combat-final.log: final58/58 focused rendered verification and shutdown diagnostics.
- transitions-final.log: actual8/8 Garden/Castle HP/potion/death/respawn verification.
- hud-regression.log: existing39/39 quick-item HUD regression.
- potions-regression.log: failed38/41 historical potion/old inventory UID run, not hidden or counted as pass.
- exp-regression.log: obsolete exp_points failure, terminated isolated fixture.
- import-after.log: isolated Godot import/parse check.
- combat-balance-hp-and-gold-nodes.png: HP art plus unlearned/learned/selected-hover comparison.
- combat-balance-boss-darkfairy.png and combat-balance-boss-arcane.png: supplied HP art on both actual bosses.
- source-hashes.json:35 source/staged SHA256 agreements including retained user scene edit; results.json: exact counts/tuning/limits.

### N31 FINAL — 2026-11-27
Implemented user-requested correction: Player scene base max_health5; existing health upgrades add to5 (rank2 verified7HP). All Skeleton Warrior/Mage damage0.5; Skeleton Mage was already0.5 at this turn start and was preserved, superseding N30's earlier Mage1 interpretation. All other15-scene inventory enemy types retain/default to1 except Executioner3->1; removed its special-attack+1 so both regular and skill hit1. Prior action timing, burn/boss/parry fixes, movement8/dash15/cooldown1.5/parry0.3, export index path and existing dirty work preserved.
Player HP retains supplied gold/red vendor art and adds dark vertical separators at each whole HP, redrawn when range/size/value changes. Full base5HP has4 internal dividers/5 segments;0.5HP hit empties half the last segment,1HP hit empties one segment. Upgraded7HP has6 internal dividers/7 segments. Capacity divisions are Player HUD only; enemy HP amounts/appearance unchanged. Fractional fill, HP signals, stage transfer, potion/shield/respawn policy preserved.
Files in this implementation group and purpose:
- scenes/player/player.tscn: add max_health5; preserve prior user movement/dash/parry overrides.
- ui/segmented_health_bar.gd: small TextureProgressBar drawing overlay, one divider per whole HP, redraw on Range/resizing changes.
- ui/player_hud.gd: instantiate segmented bar while retaining N30 texture/fill/tween behavior.
- scenes/enemies/arcane/undead_executioner.tscn: attack_damage3->1.
- scenes/enemies/arcane/arcane_enemy.gd: special attack uses ordinary attack_damage with no+1 bonus.
- tests/combat_balance_check.gd: correct ranged Skeleton expected damage0.5 and assert base Player starts5HP; prior combat/burn/boss tests retained.
- tests/hp_segments_damage_check.gd and .tscn: rendered HP-divider/pixel/fraction/upgrade checks, inspect all15 enemy scene resources, actual Executioner regular+skill and Dark Fairy melee/phase1+2 spell HP impacts.
- tools/audit_gameplay_cleanup.mjs: retain the new related fixture in future dependency inventory.
- specs/001-integrate-basement-stage/tasks.md and validation.md: N31 scope/status/acceptance and exact evidence; docs/project-changes-2026-11-14.txt: cumulative implementation/file/integration/error/limit record.
Source inputs deliberately preserved: scenes/enemies/skeleton/skeleton_mage.tscn already0.5; skeleton_warrior.tscn0.5; other enemy scenes already1/default1. Existing auto-generated N30 test .gd.uid files/source cache changes present at start were preserved; no source Godot editor/import or manual cache edit/reset by agent. No generators, saves/preferences, commit/push or independent acceptance.
Verification: rendered Godot4.7.2 Compatibility HP/damage29/29 PASS (15 real enemy PackedScene properties inspected; actual boss attack paths exercised), full updated combat/burn/boss/parry/gold59/59 PASS, actual Garden/Castle fractional HP/respawn8/8 PASS =96/96 in these three suites, all engine exit0. Both skeleton contact/projectile paths0.5 and mage1 paths verified by the59-case combat suite; boss melee/special and both Fairy spell phases1 verified in29-case suite. Player5HP and upgrade7HP,4/6 internal divider counts, partial last segment and1HP depletion checked against rendered image pixels. All3 HP captures visually inspected. Source/staged38/38 selected code/scene/resource hashes match; git diff --check and node --check tools/audit_gameplay_cleanup.mjs pass. No SCRIPT ERROR/Parse Error/Compile Error/invalid-call failure in final logs. Existing BattleFX UID fallback, CheatMenu anchor, B2 quota and shutdown ObjectDB/resources-in-use warnings remain; not claimed fixed. Historical N30 Potion/EXP suite drift not rerun/fixed/counting as passing. Full manual campaign/all enemy attack animations/export and independent reviewer-owner acceptance not performed.
Evidence directory docs/validation/hp-segments-damage-2026-11-27/:
- hp-segments.log:29/29 HP/art/enemy/boss assertions and engine diagnostics.
- n31-combat.log:59/59 prior combat/burn/boss/parry/UI regression at new HP/damage values.
- n31-transitions.log:8/8 actual map HP transfer/checkpoint death/respawn regression at5HP base.
- hp-segments-five-full.png: five full one-HP segments.
- hp-segments-four-and-half.png: half last segment empty after0.5HP hit.
- hp-segments-seven-upgraded.png: seven segments after+2HP upgrade.
- source-hashes.json:38 source/staged SHA256 agreements; results.json: exact counts/tuning/limits.

### N32 FINAL — expired summon typed-array failure reproduced and fixed (2026-11-27)
Actual user's Godot log reports filter callback Cannot convert argument1 from Object to Object and secondary Array->Array[Node3D] assignment at arcane_enemy.gd89/_begin_attack. Isolated pre-change reproduction with a real freed Node3D reference produced BOTH identical errors and1/1 failed assertion, engine exit1. Root cause established: typed filter lambda parameter conversion runs before predicate validity guard for an already-freed summon; filter fails and returns untyped empty Array. Prior N30/N31 short boss combat observation did not cover the actual18s summoned-unit expiry; earlier passing combat checks were bounded evidence and did not establish this lifecycle case.
Changed local Arcane _begin_attack pruning from allocating/filtering/reassigning summons to reverse-index checks/removal on the original Array[Node3D]. is_instance_valid(array[index]) runs before any method access; short circuit then checks queued-for-deletion nodes. Valid survivors and their order remain; no typed callback conversion and no new untyped array assignment. Enemy AI/balance/burn/HP, timers/summon limits, Dark Fairy and maps unchanged by this group. User authorizes Duy enemy lifecycle correction; no independent teammate acceptance asserted.
Included files and purpose:
- scenes/enemies/arcane/arcane_enemy.gd: safe reverse removal of expired/null/queued references before attack/summon selection.
- tests/summon_lifecycle_check.gd and .tscn: exact before/fix reproduction; typed-array identity/type/order, mixed invalid states/empty list, real summon18s expiry/death, replacement summon, damage-killed summon/repeated attacks and Necromancer shared-path recovery.
- tools/audit_gameplay_cleanup.mjs: preserve the relevant new lifecycle fixture during future dependency inventory.
- specs/001-integrate-basement-stage/tasks.md and validation.md: scope/cause/status/actual evidence/limits; docs/project-changes-2026-11-14.txt: cumulative per-file and integration record.
- docs/validation/summon-lifecycle-2026-11-27/summon-before.log: failing pre-change reproduction and exact stack/errors; summon-after.log: rendered final15/15 lifecycle assertions and diagnostics; source-hashes.json:3 tested source/scene SHA256 agreements; results.json: exact before/after counts, timing and limits.
Verification: Godot4.7.2 Compatibility rendered15/15 PASS, engine exit0. Actual summoned unit lifetime remains18s; waited20.5 real game seconds including death animation, then confirmed freed entry removal and successful replacement summon. Actual damage killed the replacement, completed death and three later attack requests continued. Mixed freed/queued/null removal preserves two valid Node3D entries/order and same typed array storage. Necromancer also safely recovers after freed summon reference. No final SCRIPT ERROR/filter callback/Array assignment/Parse Error/Compile Error. Existing BattleFX UID fallbacks, CheatMenu anchor and shutdown3 ObjectDB/one resource warnings remain, not declared fixed. git diff --check and node --check tools/audit_gameplay_cleanup.mjs pass;3/3 tested source/scene hashes match source. No additional broad combat rerun required for this local pruning after focused lifecycle coverage; N31 balance tests retain their prior status.
User's newly dirty levels/level_1/castle.tscn (placed Executioner and editor formatting) was inspected/preserved without edits; before/after SHA2565A4EB04D45941D4CA4E4755BC94C9C477D9AE283E441F844C1E82677E24E6982 identical. All prior user/N30/N31/cache/export work preserved. No generator, source editor/import/cache reset, real save/preference change, commit/push. Full manual campaign/export/independent reviewer-owner acceptance not performed; historical Potion/EXP fixture issues remain separately recorded.


### N33 FINAL — straight camera, movable book/HUD, Garden stations, doors/visibility/torches and larger bosses (2026-11-27)
User explicitly authorizes this bounded Bao player/UI/camera, Lam/Quan map/farm and Duy boss slice, including follow-up door obstruction/vanishing-map screenshot and basement torch repair. No independent owner/reviewer agreement or teammate acceptance asserted. Git baseline was clean; existing integrated work preserved.
Implemented: camera yaw -45->0 with matching movement (pitch50/FOV35/distance22 retained); book T and backpack B separately beside Q; drag book by upper handle, keep handle on screen; left/middle drag skill graph; farm tab Nông sản; functional Garden enchant/brewing tables at (27,1,17)/(37,1,17) beside seed merchant (32,1,18), using bundled KayKit table and Ravenmore/potion icons plus existing APIs/recipes; Dark Fairy40->80HP and Executioner90->180HP, sprite pixel size/height1.4x. Body collision, AI, attack damage and save format unchanged.
Door IDs/targets/locks/local Spawn offsets retained; seven doors moved toward north walls (B2, two B3, two Garden, two Castle). Runtime geometry inspection identified exactly three old B3 door surround wall_small cells at world (49,2,5)/(53,2,5)/(51,2,3); removed only these. B3/World/Floor remains intact. GroundExit's old raised platform visually covered the Garden exit; set visible=false, retaining its entire hierarchy/cell/collision data. Automatic approval review rejected an earlier proposed whole-GroundExit deletion; that command made no changes. The narrower geometry-inspected change and render-only alternative succeeded. No approval remains blocked.
Vanishing-map correction: Basementfull no longer hides B1/B2 based on supporting surface/connector height, so ladder/door-block contact cannot hide the whole map. Secret reveal and ceiling-only visual hiding retained. Camera wall-fade helper disabled in basement scenes, avoiding replacement/hiding of source GridMaps there. Other maps keep their existing wall fading. All basement torches now use textured KayKit torch_mounted model; orange cube Flames and per-instance skewed Flame overrides removed; warm light properties retained.
Files and purpose:
- scenes/camera/camera_rig.gd: straight yaw/movement and basement-only wall-fade opt-out.
- ui/player_hud.gd: separate book/backpack shortcuts, book artwork/key badge, compact backpack sizing.
- ui/skill_tree_layout.gd: upper drag handle/hint, event-relative scaled dragging, reachable-handle bounds and updated instructions.
- ui/skill_tree_graph.gd: add left drag to existing middle-drag/zoom graph.
- ui/inventory_menu.gd: Nông sản tab and BÀN ENCHANT title.
- levels/objects/garden_station.gd: model/icon/label/collider/nearby-F interaction; reuse InventoryMenu enchant and Farm brewing entry points.
- levels/level_1/garden.tscn: two station placements and two north-wall door placements.
- levels/level_1/basement_full.tscn: B2 door placement and all B1/B1.5/B2 mounted torches; retain floors, progression, stairs, checkpoints and secret room.
- levels/level_1/basement_b3.tscn: two door placements, exact three surround-cell removal, render-only old platform hiding and B3 mounted torches.
- levels/level_1/basement_floor_visibility.gd: render both normal floor branches through ladder/door contact; retain secret/ceiling policy and compatibility current_level API.
- levels/level_1/castle.tscn: only two door transform updates; placed Executioner and all other map content preserved.
- scenes/map/torches/torch.tscn: textured mounted glTF replaces previous OBJ visual and its separate MTL texture lookup.
- scenes/enemies/darkfairy/darkfairy.tscn and scenes/enemies/arcane/undead_executioner.tscn: each boss HP2x and sprite1.4x/raised visual center; no combat code changes.
- tests/layout_refresh_check.gd and .tscn: isolated rendered actual inputs/stages/menu/visibility/station/door/boss/torch regression and captures.
- tests/fixed_action_camera_check.gd: expected yaw0/straight description; prior full suite not independently rerun in this slice.
- tests/torch_resource_check.gd: find glTF child mesh as well as legacy direct Flame mesh; standalone suite not rerun separately.
- tools/audit_gameplay_cleanup.mjs: retain new related layout fixture in dependency inventory.
- specs/001-integrate-basement-stage/tasks.md and validation.md: scope/AC, clarification, implementation and actual evidence/limits.
- docs/project-changes-2026-11-14.txt: this cumulative per-file/integration/check/error/unfinished-work record.
Evidence files under docs/validation/layout-refresh-2026-11-27/: runtime.log = final rendered66/66 and diagnostics; import.log = isolated import; door-geometry-before.log = measured old wall blocks/platform and earlier helper-level42/42; results.json = counts/isolation/limits; source-hashes.json = 178/178 matching source/staged hashes (including all166 runtime script/scene/resource files plus fixture/current relevant assets). hud.png = B/T/Q layout; book-drag.png = moved window and panned graph; inventory.png = renamed tab; stations.png = two tables beside NPC; brew.png = existing recipe panel; b2-door.png/b3_down.png/b3_exit.png = moved doors and removed surround/cap; ladder-live.png = rendered ladder traversal with environment present. All these captures visually inspected.
Verification: final Godot4.7.2 Compatibility rendered66/66 PASS, exit0, with actual right/jump input, real F ladder start plus45-frame visibility monitoring, five ladder/door-height positions, all12 Basementfull torch instances non-cube, actual book/backpack GUI clicks, actual header/graph mouse drag/release, T close/pause restore, F opens both Garden services, seven door arrivals and floor support (six ray checks plus B2 grounded check), and both boss PackedScene HP/art values. Earlier development fixture failures came from raw window/viewport coordinate mismatch and missing synthetic motion delta; corrected using viewport-local events and explicit pointer delta. Subsequent visual review added reachable drag bounds. Final log has no SCRIPT ERROR/Parse Error/Compile Error; git diff --check and node --check tools/audit_gameplay_cleanup.mjs passed. This is bounded behavior verification, not full-feature acceptance.
Known remaining warnings: B2 EnemyZone_B finite clear_kills, BattleFX/automatic-stairs UID fallbacks, CheatMenu anchors, repeated state requests and shutdown6 ObjectDB/1 resource-in-use diagnostics; these are not claimed fixed. Full campaign/export, complete ladder route/end-point acceptance, full boss fights after HP/art tuning, and independent owner/reviewer acceptance NOT RUN. Nearby opaque walls still locally occlude Player with basement wall fading off; raised GroundExit collision remains though its image is hidden. No generators, source Godot imports/cache edits, real save/preferences changes, commit or push.


### N34/N35 implemented — 2026-11-28; final boundary evidence pending
User supersedes N33 simultaneous-floor rendering: only the occupied basement floor may render. User additionally removes double jump/wall slide to limit escaping maps and clarifies concern about removed cells. This authorizes bounded Lam/Quan floor presentation, Bao Player/movement/tree and narrow shared GameManager load-refund changes; no independent owner/reviewer acceptance claimed. User saved interim work in commit2c3a027c during interruption; agent did not commit/push. Preserve all existing work and user B2+5 root translation, dirty source uid_cache.bin and generated UID/import sidecars.
N34 implementation: basement_floor_visibility.gd selects one normal branch, reads actual GridMap mesh-surface world heights (B1=0, B2=11 in current scene), chooses grounded Floor/FloorSupport rather than door/wall collision, retains floor through normal jumps, switches during connector traversal only at actual landing with hysteresis, and immediately selects the floor on checkpoint/door arrival. Secret reveal remains restricted to its own floor; ceilings remain image-hidden. Basement camera wall-fade opt-out remains. Source levels/level_1/basement_full.tscn SHA256 still exactly matches N34-start baseline: no map cell, mesh, collider or transform changes in N34/N35.
N35 implementation: Player capacity fixed1 independent of old skill rank. Ground-jump-consumed latch and reset only while grounded with non-positive Y velocity prevent old takeoff-tick curjump reset from enabling a second coyote jump. Generic PlayerState requires ground contact; Fall preserves existing0.1s walk-off grace but cannot reuse consumed jump. Removed Wall_slide from Player FSM and Fall transition; old wall_slide.gd becomes inert compatibility fallback to Fall, with no velocity clamp/push-off. Removed char_double_jump from progression catalog and skill-tree UI. GameManager.load_game refunds only that retired allocation's recorded SP (or existing one-SP legacy fallback), erases its rank/spending, preserves other progress/unknown payload; no automatic real-save write or format change.
Included implementation/check files and purposes:
- levels/level_1/basement_floor_visibility.gd: N34 occupied-floor rendering and actual landing height selection; interim code is already included in user's commit, now runtime checked.
- scenes/player/player.gd: one-jump capacity, per-landing latch and takeoff-reset correction in existing step-aware movement; BaseCharacter/enemies untouched.
- scenes/player/states/player_state.gd: grounded jump eligibility.
- scenes/player/states/fall.gd: remove wall transition and air-jump branch; keep short unconsumed walk-off grace.
- scenes/player/player.tscn: remove Wall_slide resource/state and adjust following state indices, preserving all other tuning.
- scenes/player/states/wall_slide.gd: old-reference compatibility redirects to normal Fall.
- scripts/skill_progression.gd and ui/skill_tree_layout.gd: remove retired upgrade purchase and UI only.
- scripts/autoload/game_manager.gd: narrow retired-upgrade refund on load.
- tests/basement_floor_visibility_check.gd/.tscn: exact lower/upper layer, actual F ladder, jump/door/checkpoint, landing transition and secret/ceiling regression. Fixture corrected initial false expected B2height12 to real brick surface11.
- tests/layout_refresh_check.gd: earlier N33 both-visible assertions superseded by exactly-one-floor assertions (already in user's interim commit); whole old layout suite not rerun in this slice.
- tests/single_jump_no_wall_slide_check.gd/.tscn: real Space jump/fall/wall/landing input, removed purchase/UI and synthetic legacy SP/unknown-save round trips.
- tests/basement_boundary_jump_check.gd/.tscn: actual B1/B2/B3 cardinal-wall jump/push and render-hidden GridMap collision rays.
- tools/audit_gameplay_cleanup.mjs: retain all three related regression fixtures.
- specs/001-integrate-basement-stage/tasks.md and validation.md: authorization/scope/AC, actual verification and limitations; docs/project-changes-2026-11-14.txt: cumulative per-file record.
Verification so far: N34 before correction reproduced0/2 layer assertions, exit1. Final rendered Godot4.7.2 floor suite19/19 PASS, exit0; actual F route climbs/lands near(18.9,11.01,1),180 rendered frames maintain exactly one normal floor, no premature upper layer, immediate checkpoint/door selection. Movement20/20 PASS, exit0: real repeated Space during fall cannot add impulse; jump re-enabled after landing; real wall contact retains gravity and cannot wall-jump; old rank ignored, upgrade removed; refund3SP and legacy1SP, other rank/flag/unknown nested save data preserved; repeat load does not duplicate refund. First implementation's19/20 exposed the real takeoff-reset/coyote loophole and drove the latch correction; an intermediate duplicate movement-method parse error was corrected by integrating into the existing method. Final tested logs have no parse/compile/script error. Floor captures visually inspected. Boundary suite still running; earlier35/36 had one invalid starting sample inside existing B2 north door collider; corrected sample to clear adjacent wall, added assertion that every case truly begins a jump. No boundary escape observed in completed cases; do not yet claim final suite pass.
Known diagnostics remain: existing BattleFX/automatic-stairs UID fallbacks, CheatMenu anchors, B2 finite clear_kills, repeated-state requests and ObjectDB/resource-in-use shutdown warnings. Full campaign/export, every corner/gap/ability/dash interaction and independent teammate acceptance not run. Coyote-grace behavior preserved in code, not independently exercised here. No generators, source Godot run/import/cache edit, real save/preferences write or agent commit/push.


### N34 FINAL — occupied basement floor only (2026-11-28)
Rendered19/19 PASS, exit0, on current user-authored Basementfull (B2 root+5; real brick surfaces B1=0/B2=11). B1 overlap view hides B2; B2 view hides B1; jump/door proximity remain stable; checkpoint/door selection immediate; real F ladder route reaches B2 near(18.9,11.01,1),180 monitored rendered frames never show both normal floors or hide both; lower layer persists until actual upper surface, descent restores lower; secret/ceiling policy preserved. This supersedes N33 both-visible assertions/results as acceptance for floor visibility. Earlier N34 development15/19 was a fixture's incorrect surface12 assumption; corrected using actual brick asset/physics surface11. No map, collider, cell or camera edits in N34/N35; Basementfull hash still matches N34-start baseline.

### N35 FINAL — one ground jump, no wall slide/wall jump (2026-11-28)
Rendered20/20 PASS, exit0. Actual Player FSM has14 states without Wall_slide. Ordinary Space works, four additional falling Space presses add no impulse, landing re-enables one jump. Real solid-wall contact under held movement retains downward gravity and cannot wall-jump/reset air jump. Legacy rank cannot revive extra jumps. Upgrade absent from catalog/purchase/UI. Synthetic load refunds exactly3 recorded SP, preserves unrelated rank/flags/nested unknown payload and cannot duplicate after save/load; legacy missing-spending save refunds1SP. Final tested Player integrates jump latch into existing step-aware movement; shared BaseCharacter and enemy movement unchanged.

### N35 boundary check FINAL — hidden cells remain solid; sampled walls contain jumps
Rendered48/48 PASS, exit0. Four cardinal samples on each B1/B2/B3 (12 total) each confirm grounded starting support, hidden GridMap still hit by physical wall ray, actual ground jump begins and70 rendered frames holding outward movement plus repeated jump stay inside the wall. Corrected the first suite's invalid B2-north start embedded in existing door body; clear north-wall sample atx27 passes and actually jumps. No escape observed in these samples. This does not establish every corner/gap/dash/ability/campaign case.
Evidence files under docs/validation/movement-floor-containment-2026-11-28/: floor.log (19 floor assertions/diagnostics), movement.log (20 input/refund assertions/diagnostics), boundary.log (48 wall assertions and12 actual sampled coordinates/peak heights), lower-floor.png/upper-floor.png/ladder-landing.png (visually inspected actual floor views), results.json (separate suite counts/isolation/limits) and source-hashes.json (175/175 source/staged agreements, including all166 runtime scripts/scenes/resources,6 executed fixture files and3 mesh libraries). Historical N34-before overlap0/2 and baseline hashes remain under docs/validation/basement-floor-visibility-2026-11-27/. Every implementation file/purpose is listed in the preceding N34/N35 implemented entry; this final entry completes its pending boundary status.
Final git diff --check and node --check tools/audit_gameplay_cleanup.mjs pass. No SCRIPT ERROR/Parse Error/Compile Error in any of the3 final suite logs. Existing BattleFX/automatic-stairs UID fallback, CheatMenu anchor, B2 quota and repeated-state diagnostics remain; final shutdown3/3/4 ObjectDB instances and one resource-in-use warning remain, not claimed fixed. User-generated sidecars and pre-existing dirty tracked uid_cache.bin preserved; no source Godot/import/cache run, generator, real save/preferences write or agent commit/push. Full campaign/export, every map boundary interaction, explicit coyote-grace playtest and independent owner/reviewer acceptance not performed.


### N36 implemented — door-body trap reproduced; final shared-door verification running (2026-11-28)
User screenshot reports inability to move beside B3 right-hand door. Preserved all pre-existing dirty N34/N35 edits, cache and generated sidecars; no independent owner/reviewer agreement claimed. Before-fix rendered reproduction2/6 PASS, exit1: all3 visual-apron capsule probes overlap the displaced door body, and central Player is physically pushed to(51,1.05,0.700709), remains off-floor and moves0m after15 frames of actual down input. This establishes the wall/door slot trap, rather than assuming an input-state failure.
Changed only shared door solid CollisionShape3D local origin from(0,0,1.2) to(0,1.75,0), so the3.5m box starts at floor height and its plane matches the rendered door. Width/depth/height, static layer, door scripts/locks/IDs/target routes/areas/Spawn markers, walls/cells and Player movement unchanged by N36. The old1.2m forward body left a capsule-width pocket against north wall; aligned body closes that pocket while freeing the visible front apron.
Included files/purposes: levels/objects/door/door.tscn = exact one-line collider-transform correction shared by seven authored doors; tests/door_clearance_check.gd and .tscn = rendered actual Player apron/side escape, seven door approach/retreat/support/solid-plane checks, locked F and actual B3->B2->B3 transitions; tools/audit_gameplay_cleanup.mjs = retain focused door fixture; specs/001-integrate-basement-stage/tasks.md/validation.md = bounded scope/AC/evidence; docs/project-changes-2026-11-14.txt = cumulative per-file/integration/errors/limits record.
Post-change central apron has no initial door overlap; Player settles at(51,1.010205,1.7) and actual down input moves2m toz3.7; both side probes can also leave. First shared suite69/73: all movement, support, lock/conversation-release and actual F round trips passed; four long ray checks at Garden/Castle hit pre-existing perimeter walls ahead of aligned door, so fixture now probes locally across the door plane to isolate the actual solid being asserted. No further game change for that fixture issue. Final run pending. Existing BattleFX/automatic-stairs UID fallback, B2 quota, CheatMenu anchor, repeated-state and shutdown ObjectDB/resource diagnostics remain. No source Godot/cache edit, map-cell deletion/generator, real saves/preferences write or commit/push. Full campaign/export/all approach angles/owner acceptance not run.


### N36 FINAL — wall-mounted door no longer traps Player (2026-11-28)
Rendered Godot4.7.2 Compatibility73/73 PASS, engine exit0. Before2/6 failure includes actual immobile/off-floor Player at the wall pocket. After the one-line shared door solid transform correction, all3 B3 apron probes are non-overlapping and actual retreat moves2m; wall-side approach can leave toward the room. All7 authored doors retain supported arrivals and allow approach/retreat; each direct local ray hits the door solid at the correct localz0.25 plane. Locked B3 exit F does not change stage and closing its dialogue restores controls. Real physical-F B3->B2->B3 transitions complete with supported arrivals and subsequent sideways movement. No stage/door script, input/Player, lock/route/Spawn/interaction area, cell or wall changes by this group.
First shared run69/73 was movement/lock/travel passing with4 long rays intercepted by Garden/Castle perimeter geometry; final fixture isolates the door plane using localz0.4->-0.4 ray. No additional gameplay correction was required. Final log has no SCRIPT ERROR/Parse Error/Compile Error. git diff --check and node --check tools/audit_gameplay_cleanup.mjs pass. All166 runtime source/staged script/scene/resource files agree; selected171/171 hashes including executed fixture and mesh libraries agree.
Included authored files/purposes remain: levels/objects/door/door.tscn (one collider transform), tests/door_clearance_check.gd/.tscn (focused rendered reproduction/integration regression), tools/audit_gameplay_cleanup.mjs (fixture retention), specs/001-integrate-basement-stage/tasks.md/validation.md (scope/results) and docs/project-changes-2026-11-14.txt (cumulative record). Evidence under docs/validation/door-clearance-2026-11-28/: before.log =2/6 real trap; first-shared-check.log =69/73 initial fixture ray limitation; verified.log =73/73 final and diagnostics; center-clear.png = freed central apron, side-escape.png = retreat from wall-side approach, roundtrip.png = movable Player after actual F transitions (all visually inspected); source-hashes.json =171 source/staged matches; results.json = counts, exact change and limitations.
Known warnings retained: BattleFX/automatic-stairs UID fallback, B2 quota, CheatMenu anchors, repeated-state requests and final shutdown10 ObjectDB/one resource-in-use warning. No full campaign/export, exhaustive approach/jump/corner coverage or independent teammate acceptance. All pre-existing N34/N35/cache/generated work preserved; no source Godot/import/cache run, real save/preference change, generator, commit or push. Existing running game needs scene/game restart to load the corrected PackedScene collider.


### N37 FINAL — HurtArea3D accepts expired damage sources safely (2026-11-28)
User exact error reproduced before fix with actual Dark Fairy delayed spell: free caster after cast, then its impact at darkfairy_spell.gd38 invokes take_damage with a freed Node3D. Engine emits the identical third-argument Object-derived-class conversion error; hurt callback never receives that hit. Before fixture1/2 PASS, exit1. Original user stack was not supplied, so this proves a real failing caller and the boundary defect, not the exact original user event.
Root cause: source:Node3D parameter conversion occurs before any function-body validity guard. Changed only scripts/hurt_area_3d.gd gameplay code: source input is Variant, validated with type/is_instance_valid/Node3D/queued-deletion checks before exposing a typed live attacker. Expired/queued/null source becomes null attribution while direction and damage still emit unchanged. Public attacker getter always returns live Node3D or null, so earlier signal listeners freeing the source cannot invalidate later Player/parry reads. Private prior context is held without a typed conversion and revalidated on restoration, preserving reentrant hit attribution; receiver validity checked before restoration. Public signal hurt(Vector3,float), damage values, timing, hit eligibility, Player/parry/enemy/projectile caller code and map/save systems unchanged. User authorizes shared Bao/Duy/Lam damage-boundary correction; no independent owner/reviewer acceptance claimed.
Included files/purposes:
- scripts/hurt_area_3d.gd: safe pre-conversion source boundary, live attacker accessor and validated nested-context restoration.
- tests/damage_source_lifecycle_check.gd and .tscn: actual delayed-spell caster-free reproduction, direct freed/queued/null/live arguments, old context invalidation, source freed between listeners, nested outer/inner restoration, real HitArea caller and receiver queue-free lifecycle.
- tools/audit_gameplay_cleanup.mjs: retain new damage-source regression fixture.
- specs/001-integrate-basement-stage/tasks.md and validation.md: N37 scope/AC and exact before/after evidence/limits.
- docs/project-changes-2026-11-14.txt: cumulative per-file/integration/error/unfinished-work record.
- docs/validation/damage-source-lifecycle-2026-11-28/before.log: exact pre-change engine error and missed delayed damage; lifecycle.log: final18/18 and diagnostics; combat.log: existing combat/burn/boss/parry regression59/59; source-hashes.json:170/170 source/staged matches including all166 runtime script/scene/resource files and both executed fixture pairs; results.json: suite counts/isolation/limits. Existing combat_balance_check files executed unchanged, not implementation edits.
Verification: rendered Godot4.7.2 lifecycle18/18 PASS, exit0, and existing combat59/59 PASS, exit0 (77 combined assertions). Valid source remains visible during synchronous delivery, stale sources deliver intended damage with null source, direct HitArea with freed attacker succeeds, source freed by earlier listener cannot poison later getter, inner hit restores outer and then original context, freed prior context not restored, queued receiver releases safely. Combat covers actual Player fractional/shield hits, contact/projectile enemies, burn timing/reapplication/pause, both fire ultimates, continuous boss hits/parry recovery/phases/deaths and HUD selected-node art. No final SCRIPT ERROR/Parse Error/Compile Error or freed-argument failure. An extra fixture initially attempted free() on its emitting receiver; Godot correctly rejects freeing a locked emitter. Corrected that fixture to legal queue_free(), with no additional gameplay-code change.
Known diagnostics: existing BattleFX UID fallbacks and CheatMenu anchor warnings; combat shutdown ObjectDB/resource-in-use diagnostics remain, not claimed fixed. No full campaign/export/all source-removal timings or independent owner review. All prior dirty N34/N35/N36/source cache/generated work preserved. No source Godot/import/cache edits, generator, real save/preferences write, commit or push. Restart current gameplay to load the updated damage-receiver script.


### N38/N39 FINAL — wall visibility, Castle arena decoration and mounted torches (2026-11-28)
Scope follows latest user instruction: skip separate solid-floor feature. Implemented wall fade/restore, Castle mini-boss ArenaFloor classification and44 named torch mounts only. User authorizes bounded Bao camera / Lam-Quan presentation edits; no independent teammate review or acceptance asserted.
Static causes: basement camera explicitly opted out of helper; replacing parent World GridMap by hiding it also hid child Floor/Wall; ArenaFloor name was not excluded even though it is the decorative arena surface; multiple torches had floating/embedded anchors and side-wall mounts facing the wrong axis. Actual imported KayKit mounted model has back plane localz0 and extends into local+Z.
Implemented files and purposes:
- scenes/camera/camera_rig.gd: enable shared helper in basement as in other stages.
- scenes/camera/wall_occlusion.gd: replace only independent leaf GridMaps; preserve visual containers and all floor-named GridMaps including ArenaFloor; include left/right sprite-edge sightlines; discard freed-map proxies. Existing local material copies, source cells/collision, gradual restoration and story-camera restoration remain. No new floor geometry or floor-level policy.
- levels/level_1/basement_full.tscn:12 named Torch transforms; basement_b3.tscn:4 transforms; castle.tscn:28 transforms. Upright model +Z faces existing exposed wall face inward, back anchor .02m from actual mesh face; preserve world height and inherited scale where measured. Static comparison to HEAD confirms these three scene diffs contain only44 transform lines; no source cells, collision, dependencies or model/light property edits.
- tests/basement_wall_fade_check.gd/.tscn: focused actual B1/B2 fade, parent/sibling visibility, source/collision, restoration, edge coverage and real F ladder integration.
- tests/castle_arena_torch_check.gd/.tscn: actual imported mesh back planes and exposed wall contact/upright/inward/light checks for all44 torches, authored counts12+4+28; actual Castle arena positions, source preservation and wall fade/restoration. Corresponding two .gd.uid files were automatically produced by the existing editor, not hand-authored.
- tests/layout_refresh_check.gd: update only obsolete disabled-helper expectation; full historical layout suite not rerun. Existing tests/wall_occlusion_check.gd/.tscn executed unchanged.
- tools/audit_gameplay_cleanup.mjs: retain the two new focused fixture pairs.
- specs/001-integrate-basement-stage/tasks.md and validation.md: scope, implementation/verified status, exact checks and limitations; docs/project-changes-2026-11-14.txt: this cumulative per-file/integration/error/unfinished-work record.
Integration: helper only affects camera presentation, not movement/input/damage, source GridMap geometry or mesh libraries. Parent branches still own floor visibility and hidden branches also hide their sibling proxies. Torch light properties/resources retained; moving/rotating fixture also moves its attached model/light together. Existing ownership and dirty N34-N37/user/editor work preserved.
Rendered Godot4.7.2 Compatibility results (isolated disposable project/user namespace, no real saves): basement before0/1 confirms helper absent; corrected actual basement13/13 PASS exit0; generic wall18/18 PASS exit0; actual arena/torch52/52 PASS exit0 =83/83 final assertions. Basement suite ran before torch-transform-only edits; final arena/torch suite loaded all three final scenes. Basement covers foreground/side walls, B2 translated height, physical ray still blocked, cell/library preservation, moving-away restoration, hidden upper/lower branches and actual F ladder with180 successive samples. Generic suite covers transformed cell scale/basis/library offsets, only obstructing cells fade, source/shared materials and collision unchanged, visible Player pixels, fixed framing, restoration/re-entry/story takeover, removed-cell ghost cleanup, static mesh material restoration and overhead tile behavior. Arena suite keeps actual ArenaFloor authored/visible and outside helper at center plus3 interior positions, retains cells/library, and verifies Castle foreground fade/restore. All44 actual model back planes remain near-zero offset to their roots, upright, lit and .02m from exposed wall surfaces.
First torch run36/52 and diagnostic36/52 caught16 side-wall rotations serialized with transposed basis values. Corrected Transform3D text row ordering; final52/52 confirms inward orientation/contact. No failing assertion was removed. 172/172 source/staged hashes agree including166 runtime scripts/scenes/resources/shaders and3 executed fixture pairs. git diff --check and node --check tools/audit_gameplay_cleanup.mjs PASS. Final logs contain no SCRIPT ERROR, Parse Error, Compile Error or FAIL assertion.
Evidence files under docs/validation/wall-arena-torches-2026-11-28/: before.log (disabled helper reproduction), basement.log (13/13), wall-regression.log (18/18), torch-first-check.log and torch-diagnostic.log (36/52 rotation issue), arena-torch.log (final52/52), torch-mount-before.json (read-only measured original anchors and proposed planes), torch-mount-verified.json (all44 final contacts), source-hashes.json (172 matches), results.json (counts/isolation/scope/limits). Images basement-fade-opaque.png, basement-fade-b1-player-visible.png, basement-fade-side-wall.png, basement-fade-b2-player-visible.png and basement-fade-ladder.png capture wall/floor/ladder states; arena-torch-arena-center.png and arena-torch-castle-wall-fade.png capture Castle; arena-torch-basement-north.png, arena-torch-basement-side.png, arena-torch-castle-north.png and arena-torch-b3-north.png capture sampled mounts. Actual arena-center, B1 fade, basement north/side and Castle north images visually inspected; remaining saved views not all manually inspected.
Known warnings/errors retained: existing BattleFX/automatic-stairs UID path fallbacks, CheatMenu anchors, B2 quota; shutdown ObjectDB leak warnings and one resource-in-use ERROR per final suite, despite exit0 and passing assertions. Not claimed fixed. Limitations/unfinished checks: leaf GridMaps only (visual containers deliberately stay authored), no full campaign/export/exhaustive camera angles or independent owner acceptance; historical layout suite not rerun. No real save/preferences changes, source Godot launch/import/cache edits, terrain/library generators, commit or push. Existing game/scene needs restart to load updated scripts and transforms.


### N40 FINAL — Return to main menu and unified scene loading (2026-11-28)
User requests in-game Quit -> Về menu chính and a consistent loading screen between scenes. Implemented and focused/runtime verified below; user authorization covers bounded Bao UI/input and shared GameManager transitions across Lam/Quan stages, with no independent teammate/reviewer acceptance asserted.
Included authored files and purposes:
- ui/pause_menu.gd: in-game action and existing styled confirmation use Về menu chính, retain checkpoint reminder/cancel, invoke manager return instead of application quit; F9 refuses while transition owns state. Title desktop Thoát remains the existing application exit.
- ui/main_menu.gd: Continue uses explicit saved target/spawn each time; load failure resets _starting and refreshes actions. No change to New Game overwrite confirmation or settings/save policy.
- scripts/autoload/game_manager.gd: lazy owner of persistent loader, routes change_stage through threaded cover; is_changing includes cover lifetime to reject duplicates; guard destructive New Game/F9 during transitions; new return_to_main_menu ends dialogue and clears transient spawn/health while retaining save/progression; new continue_game reloads save and restores saved scene/id with _booted set to avoid first-register redirect; clear stale current_stage on title and clean failed transient context. Prior double-jump migration and all dirty gameplay edits preserved.
- ui/scene_loading.gd: always-processing CanvasLayer180 survives scene replacement; fully opaque first frame, responsive shared InventoryMenu theme/panel_stone and Foxy atlas, night/gold/violet colors, friendly destination names; actual threaded resource progress0-90, preparation95, readiness100, minimum .45s total visible preparation, .1s readiness hold and .18s reveal. Persistent pause/inventory/cheat menus close before pause ownership; input and duplicate/F9 actions gated; retain old scene for wrong-resource failure with focusable Back button and restored prior pause/mouse; release new scene after rendered ready frame/reveal. No autoload or project.godot registration needed.
- tests/scene_loading_check.gd and .tscn: isolated rendered actual title/pause/confirmation/cancel/accept, cover animation/design/layout, file-byte preservation, B2/Garden stage+checkpoint support, respawn/fullHP, lock and duplicate refusal, wrong-resource error/physical Enter recovery and title retry; capture six screenshots.
- tools/audit_gameplay_cleanup.mjs: retain new fixture pair. Existing tests/door_clearance_check.gd/.tscn executed unchanged for all7 authored doors and actual F transitions; not N40 implementation edits.
- docs/esc-menu-settings.md: cumulative current-behavior supplement while preserving original dated scope. specs/001-integrate-basement-stage/tasks.md/validation.md: scope/status and verified results/limits. docs/project-changes-2026-11-14.txt: this cumulative per-file/integration/evidence/error/unfinished-work record.
- Evidence in docs/validation/menu-scene-loading-2026-11-28/: loading-startup.log (rendered startup exits0), scene-loading-first.log (initial38/38), scene-loading-final.log (extended44/44), door-regression.log (73/73); source-hashes.json (171/171 source/staged matches, all167 runtime script/scene/resource/shader files plus2 executed fixture pairs); results.json (counts, scope, isolation and limitations). scene-loading-new-game.png and scene-loading-return-to-title.png show common loading; scene-loading-pause.png and scene-loading-confirmation.png show new in-game action/confirmation; scene-loading-title-returned.png shows retained Continue; scene-loading-error-small.png shows keyboard recovery at800x450. All six final views visually inspected (new-game/return/title/error before final fixture text-only expansion; confirmation corrected to capture after rendered frames).
Shared integration: loading is centralized for New Game, Continue, doors, checkpoint respawn and return; stage-path locks/canonical references, pending spawn, carried HP, checkpoint/save serialization and stage registration remain. register_stage still clears internal _changing for checkpoint detection; public is_changing remains true until cover finishes to guard user/door input. Same-process Continue no longer relies on first-ever register_stage bootstrap, which was insufficient after returning to title. Source main scene stays title; no map/model/material/collider/mesh-library edits by N40. Existing newly dirty garden.tscn and all earlier wall/torch/door/player/damage/cache work preserved.
Verification: rendered Godot4.7.2 Compatibility final44/44 menu/loading and73/73 actual door regression PASS, both exit0 =117/117 final assertions. Initial38/38 and startup exit0 separately recorded, not added again. No assertion/script/parse/compile failures in final suites. Actual return cancels safely or reaches title with save bytes unchanged; old Stage reference cleared and menus/pause released; title settings still open/cancel; subsequent Continue restores actual B2 checkpoint/support then actual Garden checkpoint/support in same process; saved progress is reloaded. Respawn restores full HP and saved spawn through loading. Loading blocks F9/T/B and freezes outgoing gameplay; duplicate requests produce one stage registration; locked B3 refuses before load; invalid resource keeps old scene, physically pressing Enter returns without lock or save change, and failed title Continue re-enables actions and retries successfully. Shared door suite retains all7 door collision/support/approach checks, lock conversation control release, physical F B3->B2->B3 traversal and movement after arrival. git diff --check and node --check tools/audit_gameplay_cleanup.mjs PASS;171/171 selected hashes agree.
Known diagnostics retained: BattleFX/automatic-stairs/Garden station UID fallback, B2 quota, CheatMenu anchors and repeated-state messages. Menu/loading fixture shutdown emits2 GL texture leak ERRORs,18 ObjectDB instances and1 resource-in-use ERROR; door shutdown diagnostics separately retained in log. These are observed exit-cleanup diagnostics with exit0 and passing assertions, not claimed fixed or proven caused by this change. Fixture intentionally requests icon.svg as a scene twice to exercise failure; warnings expected there.
Limits/unfinished checks: no full campaign/cinematic choreography, exported desktop/web run, exhaustive input/controller/window combinations or independent owner/reviewer acceptance. Resource loading is threaded; PackedScene instantiation/_ready still executes on main thread behind opaque cover. No source Godot/import/cache operation, real game saves/preferences change, generator, commit or push. Restart current game/scene to pick up scripts.


### N41/N42 FINAL — suspension-safe loading and opening No -> title (2026-11-28)
User supplies exact error scene_loading.gd156 / SceneTree set_pause1128 while suspended, and asks No in user-edited possession.dtl to return to menu. Both implemented and focused/runtime verified. User authorizes bounded Bao UI/pause/transition and Lam-Quan story integration; no independent owner/reviewer acceptance claimed. Preserve user's opening narrator, revised question and Yes narration verbatim; static exact-line checks passed. Only old No refusal/loop becomes story_decline followed by end_timeline. Dirty project.godot glossary option, prior maps/player/combat/UI work and editor cache preserved.
Included files/purposes:
- ui/scene_loading.gd: processing_frame signal emitted only from actual Node._process, including when overlay idle; pause restoration and scene swap wait for it. First regular callback acquires loading pause before closing persistent menus. Capture underlying prior pause excluding managed menu ownership; wait for already-closing menus; from_menu resume requests cannot release a busy cover. Success/error keep input/busy until safe restoration; no forced editor resume, timers or cosmetic hiding of engine errors.
- scripts/autoload/game_manager.gd: factor existing lazy loader setup into _ensure_scene_loading and expose async set_pause_safely for persistent menu closure, passing from_menu ownership. Existing stage/locks/spawn/health/save/continuation rules remain.
- ui/pause_menu.gd, ui/inventory_menu.gd, ui/cheat_menu.gd: only asynchronous close/resume pause writes use manager's safe gate; keep is_open/_closing ownership until handoff completes. Existing synchronous normal-input opening pause/settings remain.
- dialog/timelines/possession.dtl: preserve user's new opening/question/accepted prose; No emits story_decline/end instead of old refusal/jump Offer.
- levels/level_1/basement_story.gd: reset/track _declined only for active possession; after normal Dialogic timeline end restore stage/Player/camera, then defer common return_to_main_menu. No does not set completion/acceptance or save; Yes keeps previous completion/save path. No new UI/assets/maps/dialogue addon edits.
- tests/scene_loading_suspend_check.gd: guarded isolated SceneTree fixture with loopback debugger server/client modes; real native suspension while render continuations still execute, then controlled resume; cover/load start, PauseMenu/Inventory/Cheat closes, wrong-resource Back and prior-pause release.
- tools/run_loading_suspension_check.mjs: repeatable hidden helper process runner,127.0.0.1:6179 only, disposable Temp project required, bounded timeout/cleanup of own child processes. No real editor/session/control interception.
- tests/possession_return_check.gd/.tscn: actual Dialogic No/Yes choices after real input blocker, retained save bytes, no looping/stale dialogue, usable title/New Game retry, accepted controls/camera/save/Continue.
- tests/basement_story_loot_check.gd: update obsolete opening No-loop assertion to title/reload and await loader completion; full historical suite NOT RUN. Existing tests/scene_loading_check.gd/.tscn and tests/door_clearance_check.gd/.tscn executed unchanged.
- tools/audit_gameplay_cleanup.mjs: retain new suspension/story fixtures and local debugger runner. docs/esc-menu-settings.md: current pause/initial-choice behavior supplement. specs/001-integrate-basement-stage/tasks.md/validation.md and docs/project-changes-2026-11-14.txt: cumulative scope, per-file status/integration/evidence/errors/limitations.
Root cause/evidence: render and SceneTree process_frame signal continuations can resume while the editor's separate suspension flag is active. Native SceneTree refuses even a same-value pause write in that state; ordinary Node processing does not run then. Local4.7.2 ClassDB has no script-exposed suspend setter/getter. Public4.5 engine reference [SceneTree pause guard](https://github.com/godotengine/godot/blob/4.5/scene/main/scene_tree.cpp#L1023) and [native debugger suspension](https://github.com/godotengine/godot/blob/4.5/scene/debugger/scene_debugger.cpp#L179) informed the test; actual installed4.7.2 reproduced the identical error at1128 before fix. Clean before supports5/5 environment/retained-scene probes, client exit0, while logging the exact engine error; those probes do not count as successful fix verification.
Intermediate findings preserved: first story test selected No before Dialogic's blocker expired (5/9 supporting assertions, exit1); fixture now waits for actual choice availability, no gameplay change for that timing issue. First safe-pause menu regression43/44 exit1 exposed a real unpaused frame between menu release and loader acquire; corrected ownership/acquire order, kept the original movement assertion. Early loopback harness draft typed Stage in a SceneTree entry script before autoload globals and used incorrect CheatMenu opener; corrected harness before clean before/final runs, no production change for those draft errors.
Final rendered Godot4.7.2 Compatibility: native17/17, real opening19/19, existing menu/loading44/44 and actual7-door regression73/73 =153/153 PASS. Final combined runner exit0; native client explicitly exit0 and each fixture uses quit0 on these passing results. Final logs have no SCRIPT ERROR, Parse Error, Compile Error, failed assertion or suspended-pause error. Native tests verify real suspend/resume for load start, all3 persistent menu closes and error return; requests wait without forcing resume and restore normal play afterwards. Opening tests verify No ends dialogue and releases stage to actual title, no accepted flag/save change, fresh New Game asks again; Yes restores interactions/stage/camera and saves, Continue does not replay accepted opening; stray decline outside opening has no effect. Existing44-case suite verifies frozen outgoing Player, file-byte retention, exact B2/Garden checkpoint continuation, fullHP respawn, title/settings/input/duplicate/lock/error recovery. Existing73-case suite verifies all7 door collision/support/approach/retreat, lock controls, actual physical F B3->B2->B3 and movement after arrival.194/194 source/staged hashes agree:167 runtime files,20 dialogue resources and7 executed fixture files. git diff --check and node --check for both audit/runner pass.
Evidence under docs/validation/suspension-opening-return-2026-11-28/: suspend-before.log and suspend-before-server.log (exact native error reproduction), suspend-final.log and suspend-final-server.log (17/17 final native cases); story-first-choice-too-early.log (fixture blocker failure), story-final.log (19/19 final); menu-handoff-before.log (43/44 actual gap), menu-final.log (44/44 corrected); door-final.log (73/73); source-hashes.json (194 matches), driver-hash.json (exact executed harness hash/loopback boundary), results.json (counts/limits/isolation); possession-choice.png, possession-menu.png and possession-accepted.png (real revised question/choices, usable title after No, normal play after Yes; visually inspected).
Shared effects: central loading pause is retained continuously while async persistent menus relinquish control; source collision/map/material/AI/damage systems untouched. Story still uses normal Dialogic completion/restoration before navigation, avoiding nested timeline teardown or re-offer race. User narrative edits preserved; No change does not create or rewrite save. No real saves/preferences, source Godot/import/cache operation, generator, commit or push.
Known diagnostics/limits: existing BattleFX/stairs/Garden UID fallbacks, B2 quota, CheatMenu anchors and repeated-state requests remain; final menu suite shutdown GL texture leak/ObjectDB/resource-in-use diagnostics and story/door cleanup diagnostics retained, not claimed fixed. Icon.svg-as-scene warning is intentional fixture error-path input. No full historical story/loot suite, full campaign/export/controller or exhaustive embedded debugger frame-step coverage; actual native suspension is tested through the same engine debugger command, not the user's editor toolbar. No independent owner review or acceptance. Stop and restart the running game to load updated autoloads/signals.

Post-validation source-state note: existing editor automatically produced ui/scene_loading.gd.uid and tests/scene_loading_check.gd.uid (N40 script resource identities); preserve these sidecars and dirty cache, no hand edits. Existing user-edited dark_fairy_intro.dtl/dark_fairy_defeat.dtl and project glossary setting preserved; no N41/N42 authoring changes to them. Final194 recorded source hashes still agree with current source.

## N43 — Weapon combo steering and inventory badge (2026-11-28)
Status: implementation complete, runtime verification pending. Scope/acceptance are recorded in tasks.md. User-authorized Bao combat and inventory UI changes; initial Git status was clean. Static source findings: the basic combo previously called stop_horizontal throughout each strike, while click buffering/charge, combo counts, hit windows and dash cancel already existed. The inventory's equipped marker was ✓ (U+2713), which depended on font glyph support.

Included files and purposes:
- `scenes/player/states/weapon_attack.gd`: allow input-directed drift at 45% walk speed during light combo strikes without rotating the committed attack direction; no-input stopping remains; spear's existing lunge overrides movement during its hit window.
- `ui/inventory_menu.gd`: replace the equipped check glyph with outlined ASCII `TRANG BI`, move equipped art below the label, and explain the text in the inventory hint. Consumable stack counts are preserved.
- `tests/weapon_combo_check.gd`: add no-input stop, bounded movement and facing assertions to the existing focused combo fixture.
- `tests/inventory_check.gd`: assert the plain-text marker fits and the old check glyph is absent.
- `specs/001-integrate-basement-stage/tasks.md` and this file: scope, status, evidence and limitations.
- `docs/project-changes-2026-11-14.txt`: cumulative per-file/integration/verification/error/limitation record.

Shared-system effects: only Player light-combo horizontal velocity is affected; attack direction, weapon stats, charge, combo cadence/hit windows, damage, hit effects, spear lunge, dash and save data are unchanged by source edits. Inventory label uses basic ASCII and existing UI font/theme; no shared font, item data or save changes.

Verification: `git diff --check` passes. Source inspection confirms the marker contains only ASCII characters and the equipped label occupies a separate row above its icon. The Godot combo and inventory fixtures were updated but NOT RUN. No Godot process, PATH command, or executable was found in searched workspace/runtime locations, so no parse/import, rendered playtest, screenshot review or runtime legibility claim is made. No before/after runtime baseline, full campaign/export or teammate review was performed. Remaining work: run both fixtures with Godot 4.7.2 Compatibility, inspect normal and compact viewport captures, and adjust if layout/text fails. No errors from a Godot run are available because the engine was not present; no commit/push.

## N44 — Lower-screen wall fade (2026-11-28, source implemented; runtime pending)
User clarifies that "behind" means a wall at the bottom of the screen, toward the camera, covering Foxy; Player facing is irrelevant. `scenes/camera/wall_occlusion.gd::_blocks` now compares the screen projection of the upright wall's ground center with the projected Player position, then retains the existing camera-to-Player sightline intersection test. Upper-screen and side walls stay opaque. Horizontal floor/ceiling handling remains unchanged. User screenshot is context, not runtime verification.

The generic fixture covers a lower-screen wall fading and upper/side walls remaining opaque; actual B1/B2/Castle fixture labels and placement no longer depend on Player facing. Existing restoration, map/material/collision, and story-camera assertions remain. Required Godot rendered tests are not run. Preserve dirty `.godot/uid_cache.bin` and earlier work.

### N44–N51 implementation status (2026-11-28)

Implemented source changes; runtime verification remains pending. No Godot process or executable is available in the searched project/runtime locations. Do not treat static checks as proof of in-game behavior. User reports Duy approval for the enemy hurtbox, peer collision, and projectile reflection scopes; this is recorded as reported approval, not direct teammate sign-off.

- **N44, lower-screen wall fade:** `scenes/camera/wall_occlusion.gd` gates upright bounds using their ground-center screen projection, retaining the existing ray intersection and floor exception. Updated generic synthetic and actual basement/Castle fixture descriptions for lower-screen fade and upper/side opacity. These are fixture source changes only; no Godot run or rendered capture was performed. Actual projected placement, restoration and visuals need runtime verification.
- **N45, +25% enemy hurtboxes:** uniformly scale only each separate HurtArea collision node by1.25 in Crab (inherited by ZoneCrab), Skeleton Warrior/Mage, Starfish and Evil Wizard 1/2. Pelican and Mushroom packed scenes have no separate HurtArea, so their body colliders are intentionally untouched. Body, detection and hit shapes were not scaled by these scene edits. Runtime hit reach/damage feel remain unverified.
- **N46, mob separation:** ground enemy bodies in Crab/ZoneCrab, Skeleton Warrior/Mage, Starfish and Evil Wizard 1/2 retain layer8 and now use mask9 (world1 + peer8). No edits to Pelican, Mushroom, bosses, summons, barrels, projectile bodies, area masks or AI movement scripts. Runtime cluster/wall/player/chase/death checks remain pending.
- **N47, projectile parry:** `HitArea3D.hit` temporarily attributes a parent projectile implementing `parry_from_player` as the Player damage source; successful parry reverses incoming velocity, changes ownership to Player and defers HitArea mask4→16. Skeleton/Arcane, Barrel and Pelican projectile scripts preserve the initial parry contact; a first returned hit or wall collision disables the hit area and queues the projectile for deletion. `HitArea3D` now guards duplicate same-frame hits. Other parries are unchanged. No fixture/runtime reflection check was run; damage-once, mask timing and wall behavior remain unverified.
- **N48, weapon sounds:** light and charged attacks request `weapon_attack_<kind>` and map sword/axe/spear/dagger to Sword Attack1, chop1, Sword Attack2 at lower pitch, and Sword Attack3 at higher pitch. Source asset paths exist statically; no runtime asset import/playback or listening-level verification was performed.
- **N49, Skeleton aim:** at the ranged Skeleton attack animation event, refresh the stored aim from the current live Player position before launching. Duy approval is user-reported. No Godot runtime aim check was performed; only `scenes/enemies/skeleton/skeleton.gd` is changed, with no speed/damage/timing tuning.

### N51 — Evil Wizard projectile visual (reverted at user request)

User reported runtime error `Can't add child 'WizardFireballVisual' ... already has a parent` at `arcane_enemy.gd:148`. Root cause: `BattleFX.elemental_orb()` already parents its returned sprite to the projectile, and the Wizard helper attempted to add it again. Removed the Wizard-specific helper/call and reverted the unused `follow_projectile` option from `BattleFX.elemental_orb`; Evil Wizard now uses the same existing projectile sprite as before. The user specifically requested restoring that asset. No Godot run was performed after revert.

Parser corrections: user reported type inference errors for `rear`, then `offset`, in `scenes/camera/wall_occlusion.gd`. Those direction-vector checks were replaced with the clarified screen-projection rule; computed bounds, projected screen positions, inverse transform and local ray origin have explicit types. Godot parsing could not be rerun in this environment, so parser resolution remains unverified.

Additional parser correction: user reported `The member "BattleFX" already exists in parent class EnemyCharacter.` Removed the duplicate constant from `scenes/enemies/arcane/arcane_enemy.gd`; the Wizard fireball helper now uses the inherited `EnemyCharacter.BattleFX`. No Godot parse was available to confirm this correction.

`git diff --check` passes; Git only reports existing CRLF-to-LF normalization warnings. No Godot test/playtest was run. Known limitation: the wall, collision, parry and audio effects all need focused Godot runtime review before claiming them verified. No commit/push.

## N52 — Ordinary checkpoint contact activation
Implemented: checkpoint contact now saves independently of the F interaction gate. While an inactive checkpoint overlaps the living Player in the active unpaused stage outside a transition or checkpoint conflict, it retries activation until accepted/current; this covers a temporary interaction lock without repeat-saving an already active checkpoint. F remains available to re-save the snapshot. Prompt changed to `Chạm / F: Lưu` to disclose both actions. Static source review confirms `GameManager` persistence, authored checkpoint Spawn, full-health stage-reload respawn and stage reset remain unchanged; save format and inventory rollback policy remain unchanged. `git diff --check` passed. Godot executable unavailable in this environment; runtime input/contact, save, death/respawn and visual-feedback playtest not performed. Implemented, not runtime-verified; no independent teammate review claimed.

### N53–N55 implementation — verification pending (2026-11-28)
- `scripts/autoload/game_manager.gd`: checkpoint snapshots now include Skill Menu balance, purchases, weapon form, unlocked/selected skills, and chest rolled/claimed states. Death restores the snapshot; chest contents rolled after the checkpoint remain the same while claims revert so rolled-back items/EXP can be collected again. Existing world unlock flags remain outside the rollback. `new_game()` refuses while Dialogic is active, including the pause-menu F9 path.
- `ui/skill_tree_layout.gd`: refuses to open the Skill Menu during an active dialogue. Inventory, Cheat and Pause already had Dialogic open guards; their dialogue choice and normal post-dialogue paths are unchanged.
- `levels/objects/experience_point/floor_clear_chest.gd`: preserves the existing five-frame opening animation and attaches an off-screen indicator for an unopened chest or an open chest with unclaimed rewards.
- `ui/chest_offscreen_indicator.gd` (new): draws a high-contrast gold arrow and ASCII `RUONG` badge at the viewport edge, aiming toward the off-screen chest. It hides when the chest is on-screen or has no outstanding reward.
- `levels/level_1/basement_full.tscn`: disables the indicator for the hidden SecretChest. User reports Lam approved the chest presentation boundary; this is reported coordination, not direct owner sign-off.
- `specs/001-integrate-basement-stage/tasks.md` and `validation.md`: record N53–N55 scope, implementation state, checks and limits. This file records the per-file and integration effects.

Checkpoint behavior remains compatible with existing N09 policy: death restores XP/level, inventory/equipment and post-checkpoint EnemyZone baseline while preserving world unlock flags; it now also restores Skill Menu state and avoids losing claimed chest rewards when the items/EXP rewind. Continue without death retains current live progress. SaveSystem version and inventory serialization are unchanged. Dialogue still owns its input; skill/inventory/cheat/pause entry points reject opening until the timeline ends.

Static source inspection and `git diff --check` only. Godot is unavailable in this workspace, so no actual death/respawn, chest collection/animation/off-screen rendering, secret-chest exclusion or Dialogic/menu playtest was run. Do not treat this as runtime verified. Full campaign/export and independent owner sign-off not performed; no commit/push.

### N53–N55 — Implementation state
Implemented: checkpoint snapshot now includes skill points, skill spending/allocations, weapon form, unlocked skills and selected ultimate. Restore also reconciles chest claim indices with the checkpoint while preserving chest item rolls created after it, so restored inventory can reclaim those drops. Existing stage/EnemyZone rollback and persistent world unlock behavior remains. Floor-clear chest retains its existing five-frame opening animation and now attaches an off-screen arrow/`RUONG` badge while eligible rewards remain; hidden SecretChest opts out. Skill Menu and GameManager New Game/F9 now reject active-dialogue requests; Inventory, Cheat and Pause already had guards.

`git diff --check` passes. Godot is unavailable, so no runtime validation or visual inspection was run; checkpoint death/Continue, skill-tree restoration, chest indicators/claims/animation and dialogue/menu gating are implemented but not verified. User reports Lam approval for the chest presentation request; no direct owner sign-off observed. No SaveSystem schema bump, test run/addition, commit or push.

### N56 — Open chest disappears; compact off-screen icon (implemented, runtime pending)
`levels/objects/experience_point/floor_clear_chest.gd` now restores any outstanding rewards after an already-open chest is loaded, then queues the chest for deletion; during a fresh opening it completes the existing five-frame animation, instantiates the rewards, and frees the chest. `ui/chest_offscreen_indicator.gd` removes the text badge and draws only a small chest sprite in a dark/gold frame with a compact directional arrow. The indicator is created only for a closed chest, so an opened chest cannot keep pointing after it disappears. N54 hidden SecretChest opt-out remains. Changelog records every included source/sidecar/docs file and integration effects.

`git diff --check` passed. No Godot runtime/visual test was run; opening completion, lingering drops, reload/no-duplicate behavior, marker size/legibility and hidden-chest exclusion are implemented but unverified. Existing claim snapshot and item-roll behavior are unchanged. No test added/run, no commit/push.

### N57 — Descent interactions (planned; runtime playtest pending)
Pre-implementation scene inspection: `automatic_stairs.gd` forms a traversal route from the interaction area's global position, optionally adds its exported vertical `climb_height`, then appends the area's local `destination` transformed to world coordinates. Existing B1 ascent goes from `(17, 1, 1)` to `(19, 11.2, 1)`; existing Castle ascent goes from `(7, 1, 45.5)` to `(7, 9, 26.5)`. The F2 north-side landing is clear of the authored south/east railing. Planned reverse routes use these same endpoints in reverse and existing collision-aware Player stair movement; no collision, cells or floor geometry are changed.

Implementation status: pending. Static verification planned: inspect both trigger transforms/destinations and direction text, preserve ascent settings, `git diff --check`. Required runtime verification per constitution: play actual Basement descent and ascent and Castle descent and ascent, observe prompts, floor support and exact landings, check no railing snag. Godot executable was not available during initial inspection; no runtime playtest is claimed.

### N57 implementation state — source complete, runtime pending
The approved descent points are implemented. `automatic_stairs.gd` now chooses readable F text from traversal direction: existing upward prompts remain, and negative ladder height/downward stair destination show `Xuống thang` or `Xuống cầu thang`. In `basement_full.tscn`, `LadderDown_B2_B1` is at B2-local `(19, 6.2, 1)` (world `(19, 11.2, 1)`); negative ladder height `-10.2` and destination `(-2, -10.2, 0)` reverse the existing ascent endpoints `(17, 1, 1)` ↔ `(19, 11.2, 1)`. In `castle.tscn`, F2-local `(7, 1, 26.5)` (world `(7, 9, 26.5)`) descends to F1 `(7, 1, 45.5)` with destination `(0, -8, 19)`, through the existing north-side stair opening. Trigger masks/shapes reuse the existing Player-only entrance configuration. No Player movement code, stair/ramp collision, map cells, mesh, save, or progression logic changed.

Static verification: `git diff --check` passed. Diff review confirms existing ascent coordinates/configuration are intact and both reverse endpoint calculations match their recorded ascent paths. No Godot executable was available and no gameplay test was run, so prompts, overlap, floor support, descent animation, actual landing, no-snag behavior and ascent regression remain runtime-unverified. Preserve the earlier dirty Basement SecretChest setting, other working-tree edits and `.godot/uid_cache.bin`; no commit/push.

### N58 — Direct active-skill key remap (planned)
Static baseline: `active_skill_1..4` currently only select slots via1–4; `skill` (U/E) begins the shared mouse aim/cast; `SkillState` throws the neutral main weapon when slot1 is empty; ultimate is R/I; carry is X/K; Dialogic also uses X only for dialogue advance. User chooses direct casting: Z/X/C/V each press-and-release must set its slot and use existing mouse-aim/cooldown/state behavior; E must request only the neutral weapon throw; R remains ultimate. Existing keyboard remapping is stored in `GameSettings`' user settings, so migrate only exact previous defaults and retain customized actions. Preserve U as optional currently-selected-skill cast and K as the carry key. Implementation pending. Verify action-map uniqueness, migration conditions, Player press/release/cancel/aim flow, HUD key labels, settings help, and `git diff --check`. No runtime or automated tests will be run in this turn; runtime behavior remains unverified.

### N58 — Implemented (runtime not verified)
Files/effects: `project.godot` maps direct active slot actions to physical Z/X/C/V, removes X from carry, keeps K, makes E its own `weapon_throw` action, removes E from generic `skill`, and leaves ultimate R only. `scenes/player/player.gd` now selects a slot on the key-down and starts the existing aim flow for that slot; matching key-up commits the same cursor target. A dedicated E path selects the neutral slot and sets an explicit throw request; the generic U cast requires a real selected skill and cannot silently throw the main weapon. `scenes/player/states/skillstate.gd` only enters its existing straight weapon-throw path for that explicit request, using existing cooldown, pickup, damage and 7 m behavior. Existing mouse aim, state/cooldown gates, menu/dialogue guard and ultimate casting flow are retained. `scripts/autoload/game_settings.gd` adds an independently remappable weapon-throw binding and labels the direct skills; existing saved keymaps migrate only exact previous defaults (1–4, X/K carry, U/E skill, R/I ultimate). Custom X carry and E skill bindings are moved off the newly reserved keys while retaining the other binding where possible. `ui/player_hud.gd` shows E on the neutral weapon slot, dynamic skill key labels, and R when no ultimate icon exists; `ui/skill_tree_layout.gd` marks ultimates with R; `ui/pause_menu.gd` and `README.md` explain the controls. `tasks.md`, this validation record and the cumulative changelog capture scope/results.

Integration: K remains the object carry key; X is the second direct skill and still advances Dialogic only while Player input is suppressed. E is reserved for throwing the neutral main weapon; U remains as a secondary trigger for an already selected active skill. R is the sole default ultimate key. No save/gameplay progression schema, attack balance, skill targeting, controller event, or real settings file was changed. User directly authorized the Bao-owned controls/skills change; no separate teammate review claimed.

Verification: source/diff and binding migration conditions were statically reviewed; `git diff --check` passes. No Godot parse/playthrough or automated tests were run in this turn; no runtime/parser result is claimed. Input press/release aiming, HUD appearance, Settings remapping UI and saved-config migration remain unverified in the running game. No commit or push.

### N59 — Wind C reach, line damage and lethal cooldown reset (implemented; runtime pending)
Static source review: `active_wind_3` now moves 2.5 m at base plus 0.5 m per Gale evolution rank and uses the identical reach for its existing 1.6 m-wide line damage. The shared hit helper records whether an enemy's health crossed from positive to zero during this skill hit; `PlayerSkillState` consumes that result and skips starting the six-second cooldown after a kill. Nonlethal casts continue through the existing cooldown path. Skill Tree copy describes the new effect. Existing aim, damage formula, status/effects, target filtering and skill-state animation remain in place. `git diff --check` is the static formatting check for this change. No automated test or Godot playthrough was run; distance, multiple-target hits and kill/nonkill cooldown behavior are runtime-unverified. No commit/push.

### N60 — Basement B2 ladder descent route correction (implemented; runtime pending)
Static route calculation for the B2 trigger: upper point is `(19, 11.2, 1)`, final destination is `(17, 1, 1)`, and the corrected intermediate shaft top is `destination + UP * abs(climb_height) = (17, 11.2, 1)`. This reverses the existing B1 ascent's horizontal-at-top then vertical-shaft path. Only the negative-height ladder branch in `automatic_stairs.gd` changes; positive ascent, Castle route, trigger shape and map geometry stay unchanged. `git diff --check` and source review are the static checks. No Godot playtest was run; B2 descent, landing, and return ascent remain runtime-unverified. No commit/push.

### N61 — Garden/Castle story, boss rewards and Coming Soon (planned)
Owner/review: user authorized the request and confirmed Lam/Quan approval for the map/loot scope. No boss-AI files are in scope; encounter dialogues will use a scene-local proximity listener and the bosses' existing defeat signals. Design decisions: one reward chest per defeated boss; replace the Garden `??` placeholder with `Có ai đang chăm sóc khu vườn này sao?`. Implementation files are specified in `tasks.md`. Static checks: inspect timeline registration, persistence keys, signal setup, camera restoration, unique chest IDs, door branch ordering and `git diff --check`. No runtime verification yet. Garden camera framing and interactions, boss-intro timing/freeze, chest persistence and F2 Coming Soon dismissal must be playtested before claiming verified.

### N61 — Implementation state (runtime pending)
Source review confirms Dialogic registrations match the five added timelines and two character resources; Garden/Castle scene hooks point to their controllers and stable flag keys; the Garden cutscene signal switches camera target/FOV and restores Player/FOV after the timeline. The F2 door is explicitly marked `coming_soon`; its branch precedes the empty-destination/locked checks and displays the pausing overlay. Castle has separate encounter containers, clear flags, reward markers and unique chest IDs for each boss; the existing clear portal listens to each boss's `defeated` signal and uses the current chest persistence/drop flow. Lam/Quan approval is user-reported; no Duy boss-AI file was changed. `git diff --check` passes. No Godot run or gameplay test was performed. First-arrival persistence, camera framing/restoration, line text/presentation, boss trigger timing and pause/resume, per-boss chest spawning/pickup/reload, and Coming Soon open/dismiss remain unverified. No new boss portraits were added. No commit/push.

### N62 — Active-skill HUD border flash (planned)
Review baseline: `_refresh_skill_bar()` colors the border green whenever `player.selected_active_slot` matches the slot, so it stays lit. Implement a short HUD-only flash timer started by the existing slot-change signal; after it expires all four skill borders return gray while the Player's selected slot remains unchanged. Do not touch ultimate readiness or cast state. Static `git diff --check`; actual visual timing has not been observed.

### N62 — Implementation state (runtime pending)
`ui/player_hud.gd` now flashes the newly signaled slot for 0.45 seconds, holds full green for roughly the first quarter-second, then fades the border to neutral gray. Initial HUD setup refreshes without a flash; repeated slot signals restart the timer. The persistent Player selection value still drives gameplay, and ultimate readiness styling is unchanged. `git diff --check` passes. No Godot visual test/run was performed; actual timing/readability remain unverified. No commit/push.

### N63 — Castle boss intro/reward runtime errors (implemented; runtime pending)
Static inspection traced the physics warning to synchronous `process_mode` assignments from the boss trigger's `body_entered` callback. Both disable and restore now use `set_deferred`. The Necromancer error's encounter container and clear flag are authored in `castle.tscn`, but the two typed Node references (`encounters`, `clear_reward`) lacked `node_paths` serialization; both Castle boss reward nodes now declare those paths, matching the existing Basement scene pattern. `git diff --check` and source/scene inspection are the planned checks. No Godot run was performed; warning removal, resolved runtime references, chest spawn and pickup remain unverified. No unrelated changes or reviewer agreement implied.

### N64 — Lateral walls stay opaque (implemented; runtime pending)
`wall_occlusion.gd` no longer adds camera-right/left edge anchors to the fade sightlines. The remaining anchors lie on Foxy's centerline, so a neighboring wall caught only by an edge ray cannot fade; the existing lower-screen projection and centerline obstruction tests remain. Static source inspection plus `git diff --check`; no Godot runtime/visual check was run, so in-map appearance remains unverified.

## N65 — Skill Tree folio (before implementation)
The review applies to Bao-owned Player skills/Skill Tree presentation. Working-tree baseline inspected: unrelated existing edits to mobile controls, HUD/pause UI, Player/camera and tracked Godot UID cache are preserved; the Skill Tree source files are clean. Current source already contains a left detail panel, selection confirmation callback, hover descriptions, basic available/purchased/focus styling and dependency-link storage; planned changes clarify and finish these states instead of replacing those systems.

Acceptance: idle confirmation remains visible and disabled; selecting a node shows its Vietnamese name, effect, cost and requirement; locked nodes have an explicit lock treatment and purchased/available/focused states remain distinguishable; dependency links clearly communicate closed/open branches; character stats use full names and pictograms; terms are consistent between tabs and chapter headings; selected weapon form and page number are explicit; readable labels, drag hint and zoom controls fit the book; free reset requires an explicit confirmation and is visually separated from close. Purchase costs, progression and IDs must not change.

Checks planned: focused source review, verify help text matches controls and current gameplay progression, `git diff --check`. No test, Godot run or screenshot was requested/performed. Mobile pinch/gamepad navigation is deferred to a separate input-focused task. No teammate review or acceptance is implied.

## N65 — Implementation status (source complete; runtime pending)
Changed files: `ui/skill_tree_layout.gd` (labels, action state, hover/selection panel, form and two-page spread identification, stat labels/icons data, branch spacing, control sizes, reset confirmation), `ui/skill_tree_graph.gd` (open/closed link contrast, weight and direction arrows), and `ui/skill_tree_node.gd` (pixel pictograms, lock badge, label spacing/contrast). Appended this N65 task and validation entry; cumulative record updated in `docs/project-changes-2026-11-14.txt`.

Integration effect: presentation only. Existing GameManager purchase/reset APIs, IDs, costs, progression gates, books, pause behavior and controls remain in place. The cumulative record was already dirty from mobile-control work; that work and all other unrelated changes are preserved. Static copy/source review found no remaining `Binh khí`, `Tu luyện`, acronym stat icons or instructions referring to a missing confirmation control in the changed Skill Tree scripts. `git diff --check` passed for all three UI scripts.

No automated tests, Godot runtime, visual screenshot, native-input check, teammate review or acceptance was performed. Remaining risks: source/runtime font fallback and icon/arrow layout, resized menu and reset-dialog fit need a rendered review; pinch zoom and gamepad navigation remain separate follow-up work. No commit/push.

## N65 parser follow-up (2026-11-28)
Root cause: an extra leading tab at `ui/skill_tree_node.gd:131` placed a `draw_string` statement inside no block; Godot could not parse the `SkillTreeNode` global class. `ui/skill_tree_layout.gd` then failed to resolve its `TREE_NODE` preload, and `ui/skill_tree.gd` failed to resolve its base script. Removed the extra indentation only; the `res://` references were already correct. Godot editor reloaded all three scripts and showed no script errors. `git diff --check` passed. The editor displayed 11 warnings on the layout script; they remain unreviewed. No scene/playthrough or automated tests were run, so gameplay behavior and visuals remain unverified.

## N66 — Inventory shared-frame validation (2026-11-28)
Implementation status: source updated; runtime verification pending. Initial Git status contained unrelated modified/untracked project work, including `.godot/uid_cache.bin`; these were preserved. Static design review confirms the menu reads current equipped items, Player attack damage/max HP, existing item catalog fields, current farm seed/produce records, existing inventory actions and existing F planting instructions. No save schema, item ownership, gameplay action, bag capacity or new stat logic was changed. Starter display text is now “Kiếm cũ”.

Files/purposes: `ui/inventory_menu.gd` rebuilds Inventory into fixed loadout, center tabs/grid, detail panel and keyboard footer; `scripts/item_catalog.gd` localizes starter and consumable-slot display names; `specs/001-integrate-basement-stage/tasks.md` and this validation entry record scope/status; `docs/project-changes-2026-11-14.txt` records the cumulative file/integration summary.

Verification: inspected source and existing data/API contracts only. No Godot parse, interaction fixture, screenshot or native menu inspection was run. Therefore three-column fit, text/glyph fit, keyboard focus, grid scrolling, tab counters and action buttons are unverified. No reviewer agreement, teammate sign-off or runtime acceptance claimed. Preserve all pre-existing modifications/cache; no commit or push.

N66 correction: fixed the reported GDScript warning-as-error by explicitly typing the empty equipment icon definition as `String` and converting the dictionary result. Confirmed the changed declaration by source inspection; no Godot rerun or additional behavior check. Other Variant warnings, if any, remain unverified.

## N67 — Inventory empty-cell visual correction (2026-11-28)
User reports the colored, inconsistent empty cells resemble owned items and requests a closer match to the supplied image. `ui/inventory_menu.gd` now gives empty bag and loadout cells a shared charcoal StyleBoxFlat with gray outline; their dimensions now match filled cells at72×72. Type hints are code-drawn monochrome line art. Farm cells with quantity0 use the same slot style and a grayscale shader/modulate for dim crop art; owned items preserve their colored art/skin.

Files/purpose: `ui/inventory_menu.gd` provides the shared empty style, monochrome glyph drawing, square sizing and zero-count desaturation; tasks.md, this validation record and docs/project-changes-2026-11-14.txt update N67 scope/status/evidence limits. No inventory state, gameplay, save data or item behavior changed.

Verification: static source inspection and `git diff --check` only. No Godot parse/run or screenshot was performed, so draw-call syntax/appearance, shader output, contrast and resemblance at game resolution remain unverified. No reviewer or acceptance claim. Pre-existing dirty files/cache remain preserved.

## N68 — Equipment display size correction (2026-11-28)
User requests the equipped object fill its slot and become the clearest element in the loadout. In `ui/inventory_menu.gd`, loadout item/empty cells are now100×100; equipped item art uses an80×76 TextureRect area and the status badge has a wider legible row. Empty equipment glyphs scale to64×64 with centered line drawing. Center inventory/farm tiles stay72×72. No ownership, selection, item data, action, save, or gameplay logic changed.

Verification: source inspection and `git diff --check` only; no Godot render/screenshot. Confirm equipment row fit and item texture visibility at target resolution in runtime; no visual acceptance or independent review claimed.

## N69 — Main menu and new-game confirmation (2026-11-28)
User-provided reference and requirements were applied to `ui/main_menu.gd`. The existing title menu now separates the left-side logo/Foxy composition from a compact, vertically centered action panel. Four existing spell-orb textures are used for Fire, Earth, Water (ice orb artwork) and Wind and move with distinct sine phases. Continue retains its existing enabled/disabled condition and continuation call, while receiving the reference's selected treatment. New Game/settings/quit still call their existing handlers. The top-left language control is present as a visual control; the project has no connected title-menu localization flow in this scope. The version and current save/checkpoint status appear at the requested corners/under the panel.

The built-in ConfirmationDialog was replaced with an in-scene overlay and stone-frame panel. Back receives focus on open and Esc returns to the menu; New Game keeps the existing GameManager call. The warning text explicitly states that progress is deleted permanently and cannot be restored. The checkpoint line reads the already-loaded `GameManager.checkpoint_id`; no save file API or persistence format was changed. No close X is present.

Files/purpose: `ui/main_menu.gd` implements the layout, icon animation, selected/quit button treatments, responsive modal positioning and checkpoint description; `specs/001-integrate-basement-stage/tasks.md` and this validation entry record scope/status; `docs/project-changes-2026-11-14.txt` records the cumulative file and integration effects.

Verification: source/API review and `git diff --check` only. No tests, Godot parse, scene launch, rendered screenshot or keyboard/mouse interaction was run. Therefore script loading, theme style appearance, small-viewport fit, element motion, focus behavior, dialog wrapping and visual match remain unverified. No teammate review or acceptance is implied. Existing unrelated worktree modifications and tracked cache changes were preserved; no commit/push.

## N70 — Compact reset confirmation (2026-11-29)
The user-provided screenshot shows the built-in `ConfirmationDialog` consuming almost the full viewport, keeping its long message on one line, and initially focusing “Hoàn điểm”. In `ui/skill_tree_layout.gd`, it is replaced with a bounded in-scene panel and full-screen click-blocking shade. The message is word-wrapped; the heading uses a warning glyph; “Quay lại” is gold and receives focus first; “Hoàn điểm” is red-brown. Esc now closes only this prompt while it is open; after dismissing it, focus returns to the reset trigger. The dialog is recentered on resize. Confirm still calls the same `GameManager.reset_skill_tree()` method, which returns allocated skill points and clears skill allocations/form/unlocks as before; no progression or save behavior changed.

Files/purpose: `ui/skill_tree_layout.gd` implements the compact modal, focus/cancel handling and responsive centering; `specs/001-integrate-basement-stage/tasks.md` and this validation entry record scope and status; `docs/project-changes-2026-11-14.txt` records this follow-up cumulatively.

Verification: source review and scoped `git diff --check` only. No Godot parse, runtime or rendered screenshot check was performed; actual dimensions, wrapping, focus and click blocking remain visually/runtime-unverified. No reviewer acceptance is claimed. Existing dirty files and tracked cache changes were preserved; no commit/push.

## N71 — Title menu polish and animated scene (2026-11-29)
Status: implemented in source; visual/runtime verification pending. Owner: title-menu presentation; `ui/pause_menu.gd` changes only the shared settings tab labels/content. No teammate approval or reviewer acceptance is claimed.

Included files and purpose:
- `ui/main_menu.gd`: adds separated VI/EN controls, a centered taller action panel with a drop shadow and opening animation, a warm ARCANA shimmer and star between DAY/NIGHT, animated Foxy/orbiting elemental orbs, mouse parallax across distant/near tower layers, locally timed day/night color, mist/embers/vignette, hover/focus arrows and generated short UI tones, press scale, keyboard navigation bindings and footer hints, Continue disable state/save checkpoint+file-date display, overwrite/quit confirmation, Credits/Achievements panels, and a fade before Continue/New Game.
- `ui/pause_menu.gd`: splits existing Controls, Audio and Graphics controls into four tabs by adding a Language tab that explicitly reports English translation is not available yet; existing controls and settings calls remain in place.
- `specs/001-integrate-basement-stage/tasks.md`: records N71 scope and acceptance criteria.
- `docs/project-changes-2026-11-14.txt`: records included files, shared settings effect and verification limits cumulatively.

Shared-system/integration effects: Continue and New Game still call existing `GameManager` APIs; checkpoint label reads the loaded ID; save date comes from file modification time. No save-schema, gameplay, progression, stage, combat, input gameplay action or settings data key changed. Settings UI gains a fourth informational tab; no locale setting or translation table exists. The Achievements entry is an explicit placeholder because no achievement system is present. Save payload has no playtime or screenshot metadata, so neither is shown. Existing project audio assets inspected are environmental and spell/UI effect sources, not menu music; no new menu music/ambient loop was added. No first-launch studio splash was added because the project has no supplied studio identity/startup flow. These features remain follow-up work if desired.

Verification: source review and `git diff --check` passed. No automated tests were requested or run. A Godot executable was not available in the command environment, so script parsing, shader rendering, panel fit, all mouse/keyboard/gamepad paths, save-date display, transitions and audio playback remain unverified. No commit/push.

## N72 — Settings visual and interaction follow-up (2026-11-29)
Status: source updated; Godot runtime/render review pending. User supplied settings review; no independent teammate approval or reviewer acceptance claimed.

Included files and purpose:
- `ui/pause_menu.gd`: replaces the flat rounded shell with the shared stone pixel frame, wood button/tab/scroll skins and inherited pixel font; fully covers the title menu behind settings; adds open/close fade-scale, bottom scroll fade/right inset, category-grouped binding rows with Primary/Secondary headings and in-cell hover clear buttons, contextual tab hints, focus/hover row shading, capture blink, dirty Apply enablement, discard confirmation, explicit all-settings reset prompt, and existing-channel mute toggles for Music/SFX/UI. The existing display settings remain; unsupported accessibility/render options are identified rather than simulated.
- `scripts/autoload/game_settings.gd`: adds persisted `music_muted`, `sfx_muted` and `ui_muted` flags for the existing audio buses; updates key labels for arrows, Space, Enter, Esc, etc., and labels empty bindings “Chưa gán”. Existing saved files inherit false defaults without a format version change.
- `ui/main_menu.gd`: corrects missing closing parentheses on mouse enter/exit signal connections reported at line 406.
- `specs/001-integrate-basement-stage/tasks.md` and `validation.md`: record N72 scope/status/evidence.
- `docs/project-changes-2026-11-14.txt`: cumulative implementation record.

Shared-system effects: `GameSettings.apply_audio()` now checks optional mute flags on the existing Music, SFX and UI buses; their persisted volume sliders still set level. No Voice/Ambient bus, controller rebinding, screen-shake, brightness, integer pixel scale, accessibility controls or localization backend exists in the current settings model, so those are not exposed as working controls. Existing display confirmation/apply and settings file version remain unchanged. No gameplay or save-progress change.

Verification: static source review and `git diff --check` passed. No tests were requested or run. The reported malformed mouse callbacks were corrected by source inspection; the Godot parser was not available to confirm compilation. Visual layout, shader fade, focus/hover, dirty/discard behavior, audio mute persistence, controller navigation and display confirmation remain runtime-unverified. No commit/push.

## N73 — Scene-loading pause flag type inference (2026-11-29)
Status: source correction applied; Godot parser/runtime verification pending. User reported `Cannot infer the type of "menu_owns_pause"` at `ui/scene_loading.gd:165`.

Included files and purpose: `ui/scene_loading.gd` explicitly declares `menu_owns_pause: bool` and casts each dynamic menu ownership property with `bool(...)`; `specs/001-integrate-basement-stage/tasks.md` records N73 criteria/status; `docs/project-changes-2026-11-14.txt` records this correction cumulatively.

Integration effect: none intended beyond making the existing OR expression's boolean type explicit. The pause-owner decision, loader acquisition, menu close order and restoration behavior are otherwise unchanged.

Verification: source inspection and `git diff --check` passed. No tests requested or run. Godot was unavailable, so parser acceptance and loading/pause runtime behavior remain unverified. No reviewer agreement, commit or push.

## N74 — Settings tab match indentation (2026-11-29)
Status: source indentation corrected; Godot parser verification pending. User reports `Expected ":" or "when" after "match" patterns` at `ui/pause_menu.gd:400`.

Included files and purpose: `ui/pause_menu.gd` dedents `_set_tab_hint(index)` so it runs once after the tab match; `specs/001-integrate-basement-stage/tasks.md` records N74 criteria/status; `docs/project-changes-2026-11-14.txt` records the fix cumulatively.

Integration effect: no tab contents, index mapping, settings values or actions changed. All tabs still share their hint update after content is built.

Verification: source indentation review and `git diff --check` passed. No tests requested or run. Godot parser/runtime was not run, so the editor's exact diagnostic clearance remains unverified. No reviewer agreement, commit or push.

## N75 — Title-menu panel StyleBox type mismatch (2026-11-29)
Status: source correction applied; Godot parser/render verification pending. User reported the `StyleBoxTexture`/`StyleBoxFlat` type mismatch at `ui/main_menu.gd:117`.

Included files and purpose: `ui/main_menu.gd` keeps `InventoryMenu._skin("panel_stone", 24)` as the panel's StyleBoxTexture and draws the drop shadow through a separate transparent Panel with a StyleBoxFlat; `specs/001-integrate-basement-stage/tasks.md` records criteria/status; `docs/project-changes-2026-11-14.txt` records the correction cumulatively.

Integration effect: panel position/size, pixel frame and menu behavior remain the same; only the drop shadow is rendered by a sibling panel.

Verification: source review and `git diff --check` passed. No tests requested or run. Godot was unavailable, so type checking and the resulting shadow appearance remain unverified. No reviewer agreement, commit or push.

## N76 — PauseMenu skin initialization order (2026-11-29)
Status: source correction applied; Godot runtime verification pending. User reports `Invalid access to property or key 'panel_stone'` from `InventoryMenu._skin()` called by `PauseMenu._build_shell()`.

Included files and purpose: `ui/pause_menu.gd` defers shell construction and dependent signal/layout setup to the idle/deferred phase; `specs/001-integrate-basement-stage/tasks.md` records N76 criteria/status; `docs/project-changes-2026-11-14.txt` records this correction cumulatively.

Integration effect: no autoload order, shared skin data, settings behavior or game logic changed. The settings shell is built once later in startup, after InventoryMenu's `_ready()` has loaded its skin dictionary and shared theme.

Verification: confirmed `PauseMenu` precedes `InventoryMenu` in the autoload list and confirmed the existing `_ready()` call path reads `_skin()` during shell construction; static source review and `git diff --check` passed. No tests requested or run. Godot runtime verification was not performed, so deferred initialization behavior remains unverified. No reviewer agreement, commit or push.

## N77 — Title-menu modal null Label and achievements (2026-11-29)
Status: source updated; runtime verification pending. User reported a null-instance `.text` assignment while requesting an integrated achievement list.

Included files and purpose: `ui/main_menu.gd` stores direct confirmation Label references instead of resolving fragile child paths at every modal update, guards missing controls, and replaces the placeholder with seven read-only achievements computed from current checkpoint, B2 clear, level, skill and EXP-source progress. The modal expands for the list but remains constrained to the viewport. `specs/001-integrate-basement-stage/tasks.md` records the acceptance criteria and implementation state; `docs/project-changes-2026-11-14.txt` records the change cumulatively.

Integration effects: reads existing `GameManager`/`SaveSystem` state only; no autoload, save schema, progression rules, rewards, gameplay or shared ownership system changed. Achievements are derived/displayed and have no separate unlock persistence.

Verification: static source inspection and `git diff --check` passed. No tests or Godot runtime interaction were requested/performed. Exact runtime source of the user's null error and successful modal rendering/input behavior remain unverified. No reviewer agreement, commit or push.

## N78 — Credits removal, achievement scrolling and full-screen shade (2026-11-29)
Status: source updated; Godot visual/input verification pending. User asks to remove Credits, improve vertical scrolling in Achievements and notes the dark overlay does not cover the whole screen.

Included files and purpose: `ui/main_menu.gd` removes the Credits button/handler, places the achievement Label in a vertical ScrollContainer, routes `ui_up`/`ui_down` through that container while the long modal is open, and reapplies full-viewport anchors/size to the menu root and modal shade during layout. `specs/001-integrate-basement-stage/tasks.md` records N78 criteria/status; `docs/project-changes-2026-11-14.txt` records this implementation cumulatively.

Integration effects: no save, achievement criteria, GameManager or gameplay changes. Existing modal actions remain.

Verification: static source inspection and `git diff --check` only. No tests or Godot runtime interaction were requested/performed. Mouse-wheel/controller scroll feel, clipped text, modal close focus and full-screen coverage across resolutions remain unverified. No reviewer agreement, commit or push.

## N79 — Achievement cards, hints, progress and scroll presentation (2026-11-29)
Status: source updated; Godot visual/input verification pending.

Included files and purpose: `ui/main_menu.gd` replaces the single centered text block with 12 left-aligned achievement cards, each with a dedicated icon, two-line bold-title/hint-or-completion description, muted locked state and colored unlocked/locked badge; adds an opened/12 progress label and bar; increases dialog height, reduces spacing, widens/insets the pixel scrollbar and adds a bottom fade while more entries remain. Achievement conditions continue to derive from tracked checkpoint, floor-clear, weapon-form, skill, level and EXP-source state. `specs/001-integrate-basement-stage/tasks.md` contains N79 acceptance and implementation status; this record and `docs/project-changes-2026-11-14.txt` record validation and limits.

Integration effects: no save/schema, GameManager mutation, gameplay or reward changes. The cards only read existing progress values.

Verification: static source review and `git diff --check` only. No tests or Godot runtime visual/input run requested/performed. Row clipping, text wrapping, bottom-fade timing, wheel/controller scroll, and appearance across viewport sizes remain unverified. No reviewer agreement, commit or push.

## N80 — Achievement density, alignment and scrollbar gutter (2026-11-29)
Status: source updated; Godot visual/input verification pending.

Included files and purpose: `ui/main_menu.gd` puts the opened count, meter and explicit percent on one aligned row; expands the modal to the viewport limit; keeps 10px list-bottom padding; gives the scrollbar an empty transparent track, visible gold thumb and reserved inset gutter; aligns the progress row and cards; improves locked hint contrast and removes the redundant locked badge. The achievement list remains 12 entries with the lower-edge fade. `specs/001-integrate-basement-stage/tasks.md` records N80 scope/status, and the cumulative change record documents the update.

Integration effects: presentation only; no achievement criteria, save data, game progression or shared systems changed.

Verification: static source review and `git diff --check` only. No Godot visual/input check or tests requested/performed. The modal's actual visible row count, scrollbar positioning, right-edge contrast, progress readout and close spacing remain unverified. No reviewer agreement, commit or push.

## N81 — Compact achievement rows with unique icons (2026-11-29)
Status: source updated; Godot visual verification pending.

Included files and purpose: `ui/main_menu.gd` reduces each card from 70px to 60px, trims internal padding/gaps, reduces icon and body type sizes while retaining the two-line hierarchy, and assigns a distinct decorative symbol to each of the 12 milestones. Unlock conditions, hints, progress row, fade and scrolling behavior remain as in N80. `specs/001-integrate-basement-stage/tasks.md` records N81 criteria/status; this file and the cumulative project-change record capture verification limits.

Integration effects: presentation-only; no achievement criterion, save, progression or shared-system change.

Verification: static source review and `git diff --check` only. No tests or Godot visual run requested/performed. Actual number of visible cards, text fit and icon glyph rendering remain unverified. No reviewer agreement, commit or push.

## N82 — Improve gameplay HUD readability (2026-11-29)
Planned checks: review the resulting HUD code and scene geometry for preserved action mappings, health/rage/EXP value updates, cooldown overlay behavior, skill-point badge and visible key labels; run `git diff --check`. No gameplay test suite or Godot run is requested. Report runtime appearance/fit checks as pending unless a render is observed.

Implementation/status: source updated. Static review confirmed `_bar` remains a `TextureProgressBar`, action IDs and displayed key hints use the existing InputMap, health/rage/EXP continue reading existing values, and all existing cooldown timers remain the source of overlays/countdowns. Dash/parry now use their existing cooldown overlay nodes. N83's Godot 4.7.2 headless fixture parsed the HUD code and verified rage values plus viewport bounds. Pixel-level rendering, icon glyph fallback, cooldown countdown and held-key appearance remain unverified; no reviewer agreement claimed.

## N83 — Rage formatting and screen-fit regression (2026-11-29)
Status: source updated; targeted headless runtime checks pass.

Included files and purpose: `ui/player_hud.gd` replaces the unsupported rage `%g` formatting with numeric string conversion and calculates a centered, viewport-scaled bottom HUD layout including the quick item/menu shortcuts. `ui/main_menu.gd` routes resize events through a shared size-based layout helper, avoids resetting full-rect anchored Control sizes during resize, and wraps the New Game confirmation title so the panel can shrink on narrow screens. `tests/quick_item_hud_check.gd` asserts rage text/value and checks all HUD slots, menu shortcuts and bars/labels against five viewport sizes. `tests/main_menu_check.gd` adds an isolated layout-only path that opens the actual New Game confirmation and checks its title panel/buttons at those sizes; the full game-transition portion remains available in the existing fixture. `ui/hud.tscn` carries the N82 bar scene geometry. `tasks.md`, this validation record and `docs/project-changes-2026-11-14.txt` keep scope/status/evidence cumulative.

Integration effects: presentation and layout only. No InputMap, combat, progression, cooldown calculation, menu action, GameManager or save-schema change. The new layout helper is called both by the viewport resize signal and by the fixture with explicit test dimensions.

Verification: Godot 4.7.2 headless `quick_item_hud_check.tscn` passed 129/129 checks with exit code 0, including rage text `35.5 / 100` and HUD bounds at 480×270, 360×360, 360×270, 800×270 and 270×480. `main_menu_check.tscn --layout-only` passed 26/26 checks with exit code 0, including the real confirmation flow and both action buttons at the same viewports. Tests ran in an isolated temporary project/user-data identity (`ArcanaN83`); existing imported-resource cache was copied there after a cold copy lacked the potion texture. Final logs contain vendor invalid-UID fallback warnings, an existing opposite-anchor warning in `ui/cheat_menu.gd:115`, and `ERROR: 1 resources still in use at exit` from the HUD fixture; no GDScript parse/script error was reported in final runs. `git diff --check` passed after the final cumulative record update with only Git's CRLF-to-LF working-copy notices.

Limits: the layout fixture deliberately stops after measuring the visible New Game confirmation; it does not claim a full new-game scene handoff result. No interactive screenshot or pixel-level contrast/cooldown/pressed-state review was performed. No reviewer agreement, commit or push claimed.

## N84 — Match reference HUD layout and keep overlays/notices visible (2026-11-29)
Status: source updated; targeted Godot 4.7.2 headless checks pass. No reviewer agreement claimed.

Included files and purpose: `ui/player_hud.gd` scales the whole HUD against its 480×270 layout reference, extends the XP bar to 32 logical pixels from either edge, and raises level-up notices to a dedicated CanvasLayer above the gameplay HUD; `ui/main_menu.gd` reapplies root/shade full-rect layout and keeps short-dialog actions within their panel by constraining the message scroll area; `scripts/autoload/game_settings.gd` and `project.godot` set fullscreen for first-run defaults; `tests/quick_item_hud_check.gd` checks rage formatting, five-viewport bounds, XP width, and notice visibility/order; `tests/main_menu_check.gd` checks menu/shade/buttons and dialog containment against the actual logical viewport; `tasks.md`, this record, and `docs/project-changes-2026-11-14.txt` track scope and evidence.

Integration effects: presentation/layout plus first-run display preference only. No InputMap, gameplay values, cooldown calculations, progression, save schema, menu actions, or shared gameplay systems changed. Existing saved settings remain authoritative: the current `C:/Users/BaoHo/AppData/Roaming/Godot/app_userdata/Tower of Arcana/settings.cfg` contains `window_mode=0` (windowed), and was read only.

Verification: Godot 4.7.2 headless `quick_item_hud_check.tscn` passed 150/150 with exit 0; it checked rage `35.5 / 100`, the new notice canvas/order/non-overlap, XP width, and bounds for HUD controls at 480×270, 360×360, 360×270, 800×270, and 270×480. `main_menu_check.tscn --layout-only` passed 42/42 with exit 0; it opened the New Game confirmation, confirmed the first-frame panel fits and both buttons are visible/contained, and checked root/shade/buttons across those sizes. Non-headless runs also passed 151/151 (HUD, including the square-window check) and 42/42 (menu). I inspected the isolated 480×270 HUD and confirmation renders: HP/rage remain upper-left, the item/skill groups sit above the bottom XP strip, and the modal border and both actions are visible without an extra scrollbar. Fixtures used a temporary `ArcanaN83` identity with the existing import cache; neither the working project nor real user settings were used for test writes. No rage-formatting error occurred in the final HUD logs. Logs retain vendor invalid-UID fallback warnings, an existing opposite-anchor warning in `ui/cheat_menu.gd:115`, and `ERROR: 1 resources still in use at exit` from the headless HUD fixture. Static inspection confirms saved `window_mode=0` is loaded over the new `2` default; actual desktop mode switching was not exercised. `git diff --check` exited 0; Git emitted only CRLF-to-LF working-copy notices.

Limits: renders were inspected in the isolated 480×270 fixture, not compared pixel-for-pixel at the user's 1280×720 display size. Cooldown countdown and held-key appearance, actual desktop fullscreen switching, and full new-game scene handoff remain unverified. No reviewer agreement, commit, or push claimed.

## N85 — Match player HUD scale to supplied reference (2026-11-29)
Planned checks: normalize the 2628×1480 screenshot against the 480×270 design viewport; compare HP/Rage/XP geometry and the lower skill group in a rendered 480×270 HUD fixture; assert target dimensions and all-control bounds at 480×270, 360×360, 360×270, 800×270 and 270×480; run Godot headless/rendered HUD fixtures and `git diff --check`. Preserve all gameplay values, InputMap routes, cooldown state and menu behavior. Record any pixel/layout differences and existing engine diagnostics; no reviewer agreement claimed.

Implementation/status: `ui/player_hud.gd` now scales the gameplay HUD at 0.6 of the 480×270 design viewport. Rendered target geometry is HP 116.4×10.8 at (12,10.2), Rage 116.4×7.8 at (12,22.2), lower group 246px wide with a 16.8px bottom inset, and XP 212×4 at x≈121 with a 9px bottom inset. Anchor compensation keeps the lower group, top-right potion HUD and centered level-up notice in their intended viewport positions after the canvas transform. Values, action mappings, cooldown sources, progression and menu behavior remain unchanged.

Verification: Godot 4.7.2 headless HUD fixture passed 200/200; the non-headless console-backed fixture passed 201/201, including the square-window check. Both checked the five viewport sizes listed above, reference bar/cluster dimensions, transformed viewport bounds, notice order and rage value formatting. I inspected `q-hud-baseline.png` from the clean 480×270 design-viewport HUD rendered in a 1280×720 fixture window and compared it with the supplied image: HP/rage insets and widths, lower group width and XP placement/scale align with the measured reference. The fixture uses an isolated `ArcanaN83` project/user-data identity; the actual game scene and real user settings were not modified. `git diff --check` passed after this record update (exit 0; Git emitted only CRLF-to-LF notices).

Known diagnostics/limits: final Godot logs have vendor invalid-UID fallbacks, the existing unrelated opposite-anchor warning at `ui/cheat_menu.gd:115`, and fixture shutdown reports 3 leaked ObjectDB instances plus 1 resource still in use; no script parse/rage formatting error appeared. The render is the isolated HUD fixture rather than the full game scene, and no automated pixel-by-pixel diff or reviewer agreement is claimed.

## N86 — Level 1 waves, hidden room and skill practice (2026-11-29)

Authorization/ownership: the user stated that all needed approvals are in place. This is recorded as user-reported authorization; no independent teammate review/sign-off was supplied in this thread. Scope is the requested wave setup for `basement_1.tscn`, its existing secret-room and exit integration, and fresh-run practice setup. Pre-existing changes in menu/HUD/settings/spec files were left untouched.

Included implementation files and purpose:
- `levels/objects/room/wave_enemy_entry.gd`, `wave_data.gd`, `room_wave_config.gd`: typed Resource classes for enemy entries, wave lists and room configuration; their matching `.gd.uid` files register stable script identities.
- `levels/objects/room/room_wave_spawner.gd` and `.gd.uid`: single-trigger finite waves, distance-filtered marker selection, spawn FX/lockout, health and tree-exit accounting, fall watcher, summon accounting, gate sounds and CanvasLayer announcement.
- `levels/level_1/room_1_waves.tres`, `room_2_waves.tres`: editable examples for first-combat `B1/Room2` 3/4/6 and boss-room `B1/Room3` 4/6/1 (executioner boss).
- `levels/objects/room/basement_room.gd`: optional wave-provider delegation; the Spawn Room `B1/Room1` has no wave provider, while `B1/Room2` and `B1/Room3` delegate to their assigned spawners.
- `levels/level_1/basement_1.tscn`: wire wave resources and spawn markers only into `B1/Room2` and `B1/Room3`; keep `B1/Room1` as the no-wave Spawn Room with its dummy; hide B1_5 until discovery; and gate the existing exit on `bsm1_room3`.
- `levels/level_1/secret_wall.gd`, `hidden_room_reveal.gd`, and `hidden_room_reveal.gd.uid`: warm clue light, wall-broken signal and one-time fade reveal while retaining the existing persistent break and chest.
- `levels/objects/room/floor_exit.gd`: optional clear-flag gate and fade; default Inspector target is the requested `res://levels/level_2.tscn`, while this existing scene keeps its `basement_2.tscn` override and GameManager transition.
- `scenes/enemies/training_dummy.gd`, `training_dummy.tscn`: stationary 1000-HP barrel-art target that does not attack or drop EXP; its layer-16 `HurtArea3D` matches the player's current hit-area mask. Actual damage reception is runtime-unverified.
- `scripts/autoload/game_manager.gd`: fresh New Game starts with 3 skill points and refreshes the saved checkpoint baseline; no existing loaded save is changed by this path.
- `.godot/global_script_class_cache.cfg`: Godot's generated registry now lists the added global script classes. It was not hand-edited or cleaned.
- `specs/001-integrate-basement-stage/tasks.md`, this validation file, and `docs/project-changes-2026-11-14.txt`: record scope, status, verification and integration limits.

Integration effects: `BasementRoom` retains its old path unless `wave_spawner` is assigned. Wave room clears use existing `clear_flag` persistence; no save schema was added. The new-game point grant is saved once by the existing manager path; loaded existing saves are not granted additional points. Room3, the current B1→B2 route, and existing chest IDs remain in place. `res://levels/level_2.tscn` is absent from the repository, so the live `ExitToB2` override remains `res://levels/level_1/basement_2.tscn`.

Correction after the user's layout clarification: the top-left `B1/Room1` Spawn Room has no waves; first-combat waves are in `B1/Room2`; `B1/Room3` remains the later regular-enemy/boss encounter. The exit requires `bsm1_room3`. The training dummy stays in the Spawn Room and now has a HurtArea compatible with the player's layer mask. This establishes static collision-layer wiring only, not runtime-confirmed damage reception.

Runtime-error follow-up: the user reported `RoomWaveSpawner._find_spawn_point()` receiving a null `spawn_points` on `B1/Room2`. Static inspection found the `SpawnPoints` and `Enemies` nodes and relative paths in both combat rooms, but the `WaveSpawner` scene declarations lacked the `node_paths` metadata used to resolve their exported Node references. Added both exported reference names to the `WaveSpawner` node declarations in Room2 and Room3. This is a source-level fix hypothesis supported by the scene serialization pattern; no Godot reload/playtest was run afterward, so the reported error is not yet marked resolved.

Enemy-theme steering: the user requests Level 1 wave spawns to use the dungeon roster seen in `basement_full.tscn`, not crab-type enemies. Both wave resources now use `skeleton_warrior.tscn` for melee entries and `skeleton_mage.tscn` for ranged entries; Room3's final `undead_executioner.tscn` boss remains. `basement_full.tscn` uses the same Skeleton Warrior and Skeleton Mage prefabs in B1. This is static resource-path inspection only; wave visuals/combat were not playtested.

Verification: static review of the changed scripts and scene wiring only, including the corrected room-to-resource mapping and dummy HurtArea layer. `git diff --check` exited 0; Git printed only CRLF-to-LF working-copy notices. No Godot parser/load, gameplay run, test fixture, or visual playtest was run in this slice. No reviewer agreement, commit or push is claimed.

Known limitations/unverified work: Godot syntax/resource parsing, marker floor placement, gate clearances, spawn distance in a live room, executioner summons and death cleanup, hidden-room fade/light clue, skill-point UI/new-game save, dummy placement and live hit reception, and exit fade/transition remain runtime-unverified. The integrated scene contains `B1/Room1` (no-wave Spawn Room), `B1/Room2` (first combat room), and `B1/Room3` (later boss room), then continues to Basement2. The existing secret wall break is the discovery trigger. The separate T022–T024 checkpoint/reset handshake and broader wave lifecycle work remain open.

## N87 — Boss spawn reliability and waves on B2/B3 (2026-11-30)
User authorizes this extension; prior user-reported owner approval carries forward, without independent teammate sign-off. Scope: RoomWaveSpawner lifecycle and finite encounters in the current basement_1 -> basement_2 -> basement_3 route; basement_b3/full legacy scenes are read-only references and were not changed.

Included files/purpose: levels/objects/room/room_wave_spawner.gd now positions actors before add_child (Dark Fairy caches spawn_position in _ready), prevents concurrent advance timers, treats wave announcement as part of spawning, and checks removal on a deferred call so live reparenting is retained. levels/level_1/room_2_waves.tres explicitly sets boss count=1. levels/level_1/b2_regular_waves.tres and b2_final_waves.tres provide separate Inspector-editable B2 configs (3/4/6 and 4/6/1). levels/level_1/b3_boss_waves.tres has exactly one Dark Fairy entry in one wave. levels/level_1/basement_2.tscn adds four markers per room, assigns providers/configs with exported NodePath metadata, and gates ExitToB3 on bsm2_room3. levels/level_1/basement_3.tscn adds five boss markers and its provider, gates ExitToGarden on bsm3_boss. tests/basement_wave_check.gd and .tscn provide a scene-based isolated runtime fixture that rejects the real user-data identity. tasks.md, this file and the cumulative change record record implementation/evidence/limits. No map generator or production-cache editing; pre-existing dirty files preserved.

Reproduction: after supplying the existing UID cache to the isolated copy, the unchanged B1 wave script/config revealed all 13 regular-room actors and 11 final-room actors, including one Executioner at wave3 with health180; the user's missing-boss symptom was not reproduced. Baseline fixture also reported the expected absent B2/B3 providers. Inspection of current user save flags was read-only; it contains bsm1_room2 but not bsm1_room3, so there is no evidence that a saved final-room clear caused the symptom. No real save reset/change was made. The lifecycle fixes should not be presented as a proven root-cause fix for the original report.

Final verification: Godot 4.7.2.stable.official.ed1daf0bf, --headless, isolated project C:/Users/BaoHo/AppData/Local/Temp/ArcanaWave-N87-20261130 with custom user-data identity ArcanaWaveN87; run res://tests/basement_wave_check.tscn as a scene (not --script, which initializes classes before required autoloads). Final log final.txt/final.log: 191 PASS, zero FAIL, WAVE_FAILURES=0, engine exit0. The fixture loads actual B1/B2/B3 scene/resources, teleports a disabled Player to each trigger center, invokes entry, accelerates game time10x, then alternates lethal health signals and direct queue_free. Counts observed per room: B1 13/11, B2 13/13/11, B3 1. Both Executioners reveal with HP180; Dark Fairy with HP60, matching current prefab. Assertions cover Node references, closed/open gate states, positive HP, >=5m horizontal player spacing, Dark Fairy's cached marker position, completed wave/room state, exactly one boss per final room and no respawn after loading cleared scene flags. This is controlled lifecycle verification, not manual combat/traversal or rendered cinematic acceptance. Existing boss summon abilities are retained; B3 has no ordinary-enemy wave entries.

Diagnostics/limits: initial fixture attempts lacked copied UID mappings and produced autoload/compile errors; adding a copy of uid_cache.bin resolved them. Final run has vendor invalid-UID path-fallback warnings, existing cheat_menu.gd:115 opposite-anchor warning, and shutdown reports10 ObjectDB instances plus1 resource in use, despite exit0; no final script parse/runtime error. Marker-to-floor/body clearances, camera visibility during actual play, boss abilities/cinematics, physical gate traversal and actual exit fade/transition still require rendered/manual playtests. The original user-specific missing spawn remains unreproduced. Broader checkpoint/reset handshake T022-T024 remains open. git diff --check passes. No reviewer agreement, commit or push.

## N88 — Split-route story, menu and chest integration (2026-11-30)
Scope/authorization: user requests Main Menu -> basement_1, logically placed story across basement_1/2/3, and a chest after every cleared combat room. Prior user-reported owner approvals carry forward; no actual teammate review/sign-off supplied. Existing working-tree HUD/settings/cache work and the pre-existing basement_1.tscn~RF19c0c0ef.TMP were preserved.

Included files and purposes: scripts/autoload/game_manager.gd adds NEW_GAME_STAGE for New Game and no-checkpoint Continue/respawn, retaining FIRST_STAGE as the old integrated-basement checkpoint target; ui/main_menu.gd recognizes split checkpoint IDs in display/achievements; ui/scene_loading.gd names the three destination floors. levels/level_1/basement_story.gd selects practice/B1-clear/B2-arrival/B2-clear/B3-arrival beats using current room clear flags and existing persistent story flags, and exposes awaited prepare_departure. levels/objects/room/floor_exit.gd waits for that story preparation before its existing fade/change_stage. levels/objects/room/room_wave_spawner.gd uses defeated where available so Dark Fairy defeat dialogue/cinematic completes before room clear/reward. levels/level_1/basement_1.tscn gives first combat Room2 a unique chest marker/ID; basement_2.tscn gives Room1/Room2 their own markers/IDs. Existing final-room reward IDs and chest code/loot rules are unchanged; all6 combat rooms now have one reward, the Spawn Room none. dialog/timelines/basement_practice.dtl, basement_1_clear.dtl, basement_2_arrival.dtl, basement_2_clear.dtl, basement_3_arrival.dtl (and editor-generated .dtl.uid files) provide the new text. tests/basement_route_story_check.gd/.gd.uid/.tscn are the isolated route fixture; tests/basement_wave_check.gd extends physics-trigger/chest/restoration and teardown coverage; tests/main_menu_check.gd adjusts only its New Game destination expectation. tasks.md, this validation and the cumulative change file record work and evidence. Generated tracked caches remain dirty from earlier/editor work; they were not hand-edited/reset.

Story arrangement: New Game retains possession choice, followed by a skill/dummy practice hint; B1 final clear draws attention to the reward and passage; B2 arrival/clear connects the skeleton guards to the magical presence ahead; B3 arrival prepares the player to approach its lone boss; the boss retains the existing Dark Fairy intro/defeat dialogue and cinematic API; Garden retains its existing arrival. Full-path timeline loading needs no project.godot registry change. Seen flags are written only after story_done (and story_accept for possession); interrupted arrival is eligible again. Exits drain pending arrival/clear dialogue before fade. Boss health0 alone no longer opens its room while defeat dialogue is pending.

Verification: private disposable project C:/Users/BaoHo/AppData/Local/Temp/ArcanaWave-N87-20261130, custom user directory ArcanaWaveN87, Godot4.7.2 official. Headless route attempt stalled in the existing SceneLoading.frame_post_draw wait; it is NOT a gameplay failure or passing result. Rendered Compatibility final route fixture res://tests/basement_route_story_check.tscn (640x360, accelerated time) passed13/13, STORY_CHECKS=13 FAILURES=0, engine exit0, logs n88-final-story.txt/.log. It presses real New Game, accepts/drives actual Dialogic text, observes level1/3 points, interrupts/replays B2 arrival without false seen flag, invokes all three actual FloorExit callbacks to reach B2/B3/Garden, saves B2 checkpoint and uses real menu Continue without repeating arrival, spawns actual Dark Fairy, confirms zeroHP does not clear and completed defeat event grants one chest. Tests drive boss defeated rather than play the natural fight/cinematic. Final physical wave fixture passes224/224 headless and224/224 rendered, both exit0; every room has exactly one chest only after its final enemy, repeated clear does not duplicate and cleared-room reload restores one unopened chest. Existing persistent chest code was reused; opened loot was not rerolled or newly tested in this slice. git diff --check passes.

Diagnostics/limits: final logs show known vendor UID path fallbacks, existing CheatMenu opposite-anchor warning and shutdown ObjectDB/resources-in-use diagnostics (route24 objects/1 resource; rendered wave12 objects/1 resource; headless wave16 objects/3 resources). No final script parse/runtime error. These are controlled rendered fixtures, not manual shot composition, reading-speed/pacing, natural combat/cinematic, whole-campaign or export acceptance. Older checkpoint fixtures were not all rerun; legacy constants/mapping intentionally retained. No production save modification, commit/push or independent review acceptance.

## N89 — Stage teardown wave null-tree callback (2026-11-30)
User supplies exact stack _check_enemy_removed -> _mark_enemy_removed -> _advance_wave -> get_tree/create_timer null. Read-only actual Godot log confirms it. Root cause: deferred child tree_exited callbacks run after Stage leaves SceneTree, where they can drain the tracked enemies and request an advance timer. The source fix in levels/objects/room/room_wave_spawner.gd sets _exiting on _exit_tree and guards the deferred removal, removal accounting and advance entry against detached/deleting spawners. Teardown neither advances waves nor writes a false room clear. tests/basement_wave_check.gd reproduces by removing the actual B1 Stage from the tree while wave1 still tracks3 live enemies, then waits for queued callbacks. tasks.md/this file/cumulative record updated.

Before/after: disposable pre-guard variant (production source was not reverted) yields223 PASS/1 FAIL and the identical Parameter data.tree is null / Cannot call create_timer stack, logs n88-before-cancel.txt/.log. Current code yields224/224 headless and rendered with no such error and exit0, logs n88-final-wave and n88-rendered-wave. Both B1 combat rooms and B2/B3 activate through actual physical Player/Area overlap, reveal all configured enemies, progress waves and clear/open gates. The user's ordinary no-spawn symptom did not reproduce in these current fixtures. Current user save inspected read-only has bsm1_room2 and its chest already completed; a completed room intentionally does not respawn enemies. No save reset/edit made and no claim that this fully explains the user session. Existing running coroutine state requires scene reload to use the updated implementation. Natural player-session playtest remains outstanding; no full acceptance or teammate sign-off.

## N90 — Spawn all entries before resolving wave; room-clear popup (2026-11-30)
User clarifies the screenshot is first combat room at Wave2/3 with visible enemies already cleared, requests computing clear only after all configured enemies spawn, and requests a clear notification matching wave announcements. Previous ownership authorization persists. Scope: levels/objects/room/room_wave_spawner.gd, new tests/basement_spawn_race_check.gd/.tscn, task/validation and cumulative record. Preserve map/resources/config counts/save state and unrelated working changes; no separate reviewer approval claimed.

Finding/reproduction: old _spawn_enemy added an invisible, process-disabled enemy to Enemies and the global enemy group before awaiting0.65s reveal. If a cleanup/removal callback freed it during that await, _spawn_enemy returned false, causing _run_wave to exit its remaining spawn loop without advancing. A targeted fixture queues the first wave2 actor for deletion on child_entered_tree and kills other visible actors through their real HurtArea3D.take_damage/death animation. On the previous spawner, the room stalls with entered counts[3,1,0], no room clear, no chest and closed gates; n90-before.txt/.log has6 failed checks and engine exit1. This establishes a real matching failure mode; the user's exact removing caller was not observed, so it is not attributed to a specific skill.

Implementation: _pending_spawns starts at total configured count and decrements for each successful instantiation; _spawned_count records successful slots. _try_finish_wave and _advance_wave require spawning finished, pending0 and no remaining tracked enemy. Death/removal during spawning is recorded but cannot trigger completion. The warning effect now runs before instantiate/add_child, so no invisible actor can be targeted/freed while waiting on that effect, and actor _ready still sees the final marker position. Scene teardown/defeated/tree-exit accounting from N89 is retained. _finish_encounter displays Đã dọn sạch phòng! through the shared centered announcement helper and fade/scale animation, emits waves_completed once, then cleans the layer. Font32 for the longer completion sentence and clip_text keep it within the same centered360px box; Wave X/N remains font40. Existing room handler still opens gates and creates one chest; restored clears use mark_completed without replaying popup.

Verification in disposable ArcanaWave-N87-20261130 copy/private ArcanaWaveN87 user directory, Godot4.7.2 official: same headless race fixture now14 PASS/0 FAIL, counts[3,4,6], engine exit0, n90-after.txt/.log. Rendered Compatibility final fixture15/15, counts[3,4,6], exit0, n90-final-popup.txt/.log. Assertions check no clear with pending spawns even after early deaths, all13 actors entered, pending0/live-set empty on completion, real HurtArea/death handling, wave2 reaching wave3, one completion notification, one reward, both gates open, popup fade-in and cleanup. Final capture C:/Users/BaoHo/AppData/Roaming/ArcanaWaveN87/n90-room-clear.png visually inspected: centered gold completion text/shadow over the combat room and reward chest, complete Vietnamese glyphs, no clipped text. Existing six-room physical Player/Area trigger, boss-count, HP/spacing, gate/chest/restoration and teardown suite passes224/224 rendered with exit0 and no script runtime error (n90-wave.txt/.log). The final font/clip adjustment was followed by the15-check rendered race/popup rerun; it does not alter wave logic. git diff --check passes.

Diagnostics/limits: vendor UID fallback/known CheatMenu anchor warnings remain. Race shutdown reports4 ObjectDB instances and1 resource in use; full suite retains its existing shutdown diagnostics despite exit0. No production save edits/resets. Earlier assertions which killed only visible actors missed this pre-reveal removal race. This is controlled rendered/physical-trigger regression, not a complete manual player/skills/cinematic playthrough or all-legacy/export acceptance. The user's exact running coroutine state is not live-repaired; reload the scene for the new implementation. No independent reviewer agreement, commit or push.

## N91–N93 — Batch spawn follow-up, basement boss dialogue and parry weapon pose (2026-11-30)
User-authorized scope: finish previously interrupted batch-spawn validation, restore mini boss/boss dialogue, keep weapon at right hand and animate it during parry. User reported required ownership approvals earlier; no independent review/sign-off claimed. Read AGENTS/constitution and prior recorded N91 state. No Computer Use was resumed after user stopped it. Unrelated dirty working files/caches preserved.

Files: levels/objects/room/room_wave_spawner.gd now prepares full wave batch with terrain/world collision and separation checks, shared spawn FX, same-frame instantiation, distance check immediately before spawn, and awaits scene-local Executioner introduction when that prefab is in the wave. levels/level_1/basement_story.gd adds per-floor B1/B2 once-only Executioner dialogue, retried if interrupted; dialog/timelines/basement_executioner_intro.dtl supplies the dialogue without changing Castle's timeline. Existing Dark Fairy proximity intro/defeat hooks remain. scenes/player/weapon/floating_blade.gd sets camera-relative held screen-right hand and applies a variable parry rotation/offset; scenes/player/parry.gd drives raise/release and clears pose on every state exit. tests/basement_wave_check.gd checks batch membership/same frame/separation and suppresses already-viewed test dialogues; tests/basement_boss_dialogue_check.gd/.tscn drive actual spawners/Dialogic and B3 proximity; tests/parry_weapon_pose_check.gd/.tscn check actual Player pose through four camera yaws and four facing directions. specs task/validation and cumulative change record hold evidence. These changes preserve enemy AI, wave counts, parry timing/hitbox, existing legacy story/save flags and user save data.

Validation: Godot4.7.2, disposable C:/Users/BaoHo/AppData/Local/Temp/ArcanaWave-N87-20261130 with private ArcanaWaveN87 user directory. n92-boss-final rendered Compatibility fixture:13/13 pass, exit0: B1/B2 real final-wave Executioners wait for real dialogue, distinct flag, interrupted B1 intro retries, then one boss appears/control restores; real B3 Dark Fairy spawns and player proximity triggers existing intro and records flag. B3 defeat hook is unchanged; natural defeat cinematic not replayed in this fixture. n93 headless and n93-rendered:48/48 each, exit0; held sprite stays camera screen-right and parry pose differs/restores for4 camera yaws x4 facing directions. This is screen-side interpretation of right hand; hand-pixel accuracy and weapon visual shape/rotation for every texture require visual art/play review. n92-wave-final headless371/371 exit0: six actual scene wave batches include B1 wave2 2 Warrior/2 Mage in same frame, valid separation and player distance, completion/gates/reward/restoration/teardown. N91 earlier batch test also371/371 before post-FX player-distance recheck; the final test validates current version. No natural combat/manual rendered wave playtest or all equipment/cancel/success regression run. Logs contain vendor UID fallbacks, pre-existing cheat menu anchor warning and shutdown ObjectDB/resource-in-use errors (boss6/1, weapon fixture see log); no final script error observed. git diff --check passes. No save reset on production, commit, push, or reviewer sign-off.

## N94 — Anatomical left-hand attachment correction (2026-11-30)
User clarified that the held weapon must stay on the character’s left hand regardless of facing, rather than staying on screen-right. `scenes/player/weapon/floating_blade.gd` now projects the character’s anatomical left axis onto the camera billboard plane and places the grip along that projected vector; the sword-tip tilt follows the new screen-space hand offset. `tests/parry_weapon_pose_check.gd` changes from asserting screen-right to comparing against the projected anatomical left-hand position. Existing parry raise/rotation/reset logic is unchanged.

Validation: isolated Godot 4.7.2 headless Player/weapon fixture `PARRY_POSE_CHECKS=48 FAILURES=0`, exit0: four facings × four camera yaws check hand attachment, parry weapon motion and pose reset. Existing fixture diagnostics remain: vendor invalid-UID fallback warnings, CheatMenu opposite-anchor warning, 3 ObjectDB instances and 1 resource in use at shutdown. No final script/runtime error. `git diff --check` exited0; Git emitted existing CRLF-to-LF notices. No screenshot/art-pixel alignment, natural combat, attack interruption, all weapon textures, production saves, reviewer agreement, commit or push claimed.

## N95 — Back-worn weapon and increased B2 Skeleton Mages (2026-11-30)
The latest weapon request supersedes N93/N94 placement: the hand-anchored pose/parry animation was removed, the weapon is centered/slanted across the Player’s back, and `place_weapon_fx_behind_body` keeps the Sprite3D behind the character. `parry.gd` is restored to its prior tracked behavior. B2 regular Room1/Room2 resources now use Mage/Warrior counts 1/2, 3/1 and 3/3 (totals3/4/6); the final room uses1/3 and4/2 (totals4/6) then one unchanged Executioner. `tests/parry_weapon_pose_check.gd` checks screen position, depth behind Player and stationary parry state.

Validation: disposable Godot4.7.2 headless weapon fixture `PARRY_POSE_CHECKS=64 FAILURES=0`, exit0 across four facings × four camera yaws, including weapon back position/depth and unchanged parry pose. Existing six-room wave fixture ran with the revised resources: its B2 Room1/2 outputs reveal the configured Wizard-heavy waves (including wave totals13/13 per room), B2 Room3 reveals4/6/1 with one Executioner, and log ends `WAVE_FAILURES=0`. Final captured log: `C:/Users/BaoHo/AppData/Local/Temp/ArcanaWaveN95/basement_wave_check.log`. Existing diagnostics: vendor invalid-UID fallback warnings, CheatMenu anchor warning and fixture shutdown ObjectDB/resource-in-use messages; no final script error in the run log. `git diff --check` exited0; only existing CRLF-to-LF notices. No screenshot of the back-worn art, full gameplay playtest, save modification, independent reviewer acceptance, commit or push claimed.

## N96 — Floating weapon visible over the back-facing sprite (2026-11-30)
Refined N95 after the user clarified the desired Genshin-like presentation. The weapon’s screen anchor now combines the projected world-space back vector with the character’s shoulder vector, so it shifts as the Player turns while staying close to the upper back. A small sinusoidal vertical bob and sway keeps it floating. The weapon is depth-placed slightly in front of the body sprite so it remains visible when the Player faces away; parry behavior is unchanged and the sword does not perform the removed hand-held parry pose. B2 Wizard resources remain as recorded in N95.

Validation: Godot4.7.2 headless fixture `PARRY_POSE_CHECKS=66 FAILURES=0` and rendered Compatibility fixture66/66 across four facings × four camera yaws. Checks cover back/shoulder projection, left/right weapon orientation, visible-side depth, bobbing, and stationary pose during/after parry. Inspected rendered back-facing capture `C:/Users/BaoHo/AppData/Roaming/ArcanaWaveN87/n96_weapon_back_preview.png`: sword is visible beside the shoulder over the back-facing body frame. The isolated fixture has no stage lighting, so the weapon texture appears as a dark silhouette; final color/contrast in the lit game scene is not verified. Existing diagnostics: vendor UID fallbacks, CheatMenu anchor warning, 3 ObjectDB instances and 1 resource still in use at fixture shutdown. No script failure. `git diff --check` exited0; existing CRLF-to-LF notices only.

## N97 — Main Menu route, restored floating weapon, B2 Necromancer and Coming Soon gate (2026-11-30)
Status: implemented; focused fixtures pass. The latest user instruction superseded the center-back visible-over-body weapon request. Repository history provided the exact older floating/sway implementation at `4460ee59`; it was restored, with `update_held_pose()` retained as a compatibility adapter for existing cinematic callers.

Included files and purpose: `scenes/player/weapon/floating_blade.gd` restores the historical bob/sway/tilt and behind-body depth behavior while keeping Player APIs callable; `levels/level_1/b2_final_waves.tres` uses one Necromancer in the final entry (wave totals and earlier B2 waves preserved); `levels/level_1/basement_story.gd`, `levels/objects/room/room_wave_spawner.gd`, and `dialog/timelines/basement_necromancer_intro.dtl` gate that spawn on a once-only B2 intro; `levels/level_1/garden.tscn` enables Coming Soon at Door_to_castle and `levels/level_1/castle.tscn` removes it from the future-floor door; `tests/parry_weapon_pose_check.gd`, `tests/basement_boss_dialogue_check.gd`, `tests/basement_wave_check.gd`, and `tests/basement_route_story_check.gd` cover the restored weapon, boss flow, full wave progression and campaign route/gate placement. Existing New Game code already points at Basement1; no menu/GameManager code change was needed. `tasks.md` and the cumulative change log record this final scope.

Verification: disposable Godot 4.7.2 project with private test saves. Weapon fixture: `PARRY_POSE_CHECKS=34 FAILURES=0`, exit 0, verifying legacy bob/sway, authored mount over four facings and four camera yaws, and no added parry pose. Boss dialogue fixture: `BOSS_DIALOGUE_CHECKS=15 FAILURES=0`, exit 0; B2 intro precedes exactly one configured Necromancer. Six-room wave fixture: `WAVE_FAILURES=0`, exit 0, including B2 counts and boss reveal/completion. Route/story fixture: `STORY_CHECKS=15 FAILURES=0`, exit 0; New Game entry reaches B1 with 3 skill points, B1→B2→B3→Garden story/exit checks pass, Garden Door_to_castle has Coming Soon, Castle’s future-floor door does not. Direct Garden scene launch in the current project exits 0. Route fixture used `_new_game()` directly and a temporary-only headless SceneLoading adaptation that skips `RenderingServer.frame_post_draw`; production `ui/scene_loading.gd` was not changed by this adaptation. The UI click/confirmation fade was not exercised in that headless route fixture; source wiring was inspected (`New Game` button -> `_ask_new_game()` -> `_begin_transition(_new_game)` -> `GameManager.new_game()`) and the destination constant is Basement1.

Diagnostics and limits: runs report vendor invalid-UID fallback warnings, a pre-existing CheatMenu anchor warning and shutdown ObjectDB/resource-in-use diagnostics; no final script error in passing fixtures. One early isolated Garden load failed while its copied supporting scripts were stale; after synchronizing them, the route fixture and direct current-project Garden launch passed. No natural gameplay/art review of the restored weapon was performed. No save reset in the production profile, independent teammate review, commit or push claimed.

## N98 — Restore the original held blade, shrink it and lower its grip (2026-11-30)
Status: implementation and existing fixture update complete; runtime/visual verification pending.

Included files and purpose: `scenes/player/weapon/floating_blade.gd` restores the pre-edit held pose from HEAD, scales legacy blade art to 0.82, and lowers the projected hand anchor by three source pixels; `tests/parry_weapon_pose_check.gd` now expects the held pose, reduced legacy sprite and unchanged parry transform; this task record and cumulative log capture scope and verification state. No Player, parry, camera, menu or weapon attack code changed.

Integration effects: the legacy blade appearance is smaller and sits slightly lower in the existing hand anchor across facings. Non-legacy weapon visuals keep their prior scale. Existing parry state and gameplay timing remain unchanged.

Verification: `git diff --check` passes. Godot fixture and in-game visual checks were not run for this follow-up. No new runtime error has been observed because runtime was not launched.

Limitations and unfinished work: confirm the 82% scale and three-pixel downward offset in a rendered gameplay scene, and run the updated focused weapon fixture when verification is requested. No independent reviewer sign-off, commit or push claimed.

## N99 — Move the held weapon to the left hand side (2026-11-30)
Status: code and existing fixture expectation updated; runtime/visual verification pending.

Included files and purpose: `scenes/player/weapon/floating_blade.gd` flips the horizontal hand offset so the weapon sits on the left side for each facing; `tests/parry_weapon_pose_check.gd` updates its expected left-side position; task and change records document the update.

Integration effects: only the projected hand-side position changes. N98’s 0.82 legacy-blade scale and lowered grip remain. Parry, attack, equipment and save behavior are unchanged.

Verification: `git diff --check` passes after removing a trailing blank line. Godot fixture and in-game visual checks were not run for this follow-up.

Limitations: confirm left-side placement in a rendered game view across facings and run the focused fixture when verification is requested. No new runtime errors were observed because runtime was not launched. No reviewer sign-off, commit or push claimed.

## N100 — Opposite-hand grip, upright sword tip and outward front edge (2026-11-30)
Status: code and existing fixture expectations updated; Godot/render verification pending.

Included files and purpose: `scenes/player/weapon/floating_blade.gd` moves the grip back to the opposite hand, sets the sword tip upright, and chooses a stable flip for front-facing `down`; `tests/parry_weapon_pose_check.gd` updates the expected hand, flip and upright blade basis. Task and cumulative change records capture the latest screenshot correction.

Integration effects: hand placement, blade orientation and Sprite3D horizontal flip change. N98’s 0.82 legacy blade size and lowered hand anchor remain. Parry, attack, inventory, camera and save logic are untouched.

Verification: `git diff --check` passes. No Godot fixture or rendered game view was run for this follow-up.

Limitations: confirm the sharpened edge orientation against the actual pixel asset in game for front and side facings; run the updated focused weapon fixture when verification is requested. No new runtime errors were observed because the game was not launched. No reviewer sign-off, commit or push claimed.

## N101 — Correct the blade tip to render pointing upward (2026-11-30)
Status: source and existing fixture expectation updated; visual/runtime verification pending.

Included files and purpose: `scenes/player/weapon/floating_blade.gd` changes the target tip angle to the value that renders upward with the billboard’s screen-space basis; `tests/parry_weapon_pose_check.gd` expects that updated angle while retaining the horizontal front-facing flip assertion; task and change records capture the screenshot correction.

Integration effects: only blade angle changes. Horizontal `flip_h`, opposite-hand position, N98 legacy scale/lower anchor and parry behavior remain.

Verification: `git diff --check` passes. No Godot run or rendered screenshot was performed for this correction.

Limitations: verify the rendered tip direction and sharpened edge in a front-facing gameplay view; focused pose fixture remains unrun. No new runtime errors were observed because the game was not launched. No reviewer sign-off, commit or push claimed.

## N102 — Lean the upright sword 30 degrees outward (2026-11-30)
Status: source and existing fixture expectation updated; visual/runtime verification pending.

Included files and purpose: `scenes/player/weapon/floating_blade.gd` rotates the tip target 30 degrees outward from the character’s center based on the held-hand side; `tests/parry_weapon_pose_check.gd` updates the target-basis expectation. Task and cumulative change records capture the requested angle.

Integration effects: blade tilt changes from vertical to a 30-degree outward lean; tip remains raised. Horizontal flip, opposite-hand placement, N98 legacy size/lower anchor, parry, attack and save behavior remain unchanged.

Verification: `git diff --check` passes. Godot fixture and rendered gameplay were not run for this follow-up.

Limitations: confirm the visual angle and outward direction in front and side views; focused fixture remains unrun. No new runtime errors were observed because the game was not launched. No reviewer sign-off, commit or push claimed.

## N103 — Reverse the 30-degree lean and switch hands (2026-11-30)
Status: source and existing fixture expectations updated; visual/runtime verification pending.

Included files and purpose: `scenes/player/weapon/floating_blade.gd` switches the hand offset and reverses the outward lean; front-facing horizontal flip is inverted to retain the sharpened-edge-outward rule. `tests/parry_weapon_pose_check.gd` updates hand, flip and angle expectations. Task and cumulative change records capture the screenshot-driven correction.

Integration effects: only held hand, 30-degree lean direction and corresponding sprite flip change. Tip remains raised; legacy size/lower anchor and parry, attack, inventory and save behavior remain unchanged.

Verification: `git diff --check` passes. Godot fixture and rendered gameplay were not run for this follow-up.

Limitations: confirm the opposite-hand grip, reverse lean and front-facing edge in rendered views; focused fixture remains unrun. No new runtime errors were observed because the game was not launched. No reviewer sign-off, commit or push claimed.

## N104 — Keep separate Left/Right hand poses and correct Right grip (2026-11-30)
Status: source and existing fixture expectation updated; visual/runtime verification pending.

Included files and purpose: `scenes/player/weapon/floating_blade.gd` preserves the distinct Left/Right hand offsets and includes the Right-facing view in horizontal flipping so its grip uses the other hand; `tests/parry_weapon_pose_check.gd` updates the expected Right-facing flip. Task and cumulative records capture the screenshot-specific correction.

Integration effects: only Right-facing grip mirroring changes; the known-good Left pose is unchanged. N103 tilt direction/angle, tip-up orientation and N98 blade size/lower anchor remain. Parry, attacks, inventory and saves are unchanged.

Verification: `git diff --check` passes. No Godot fixture or rendered gameplay was run for this correction.

Limitations: confirm the Right hand/grip against the supplied view and rerun the focused pose fixture; visual result remains unverified. No new runtime errors were observed because the game was not launched. No reviewer sign-off, commit or push claimed.

## N105 — Swap Right-facing grip and rotate clockwise (2026-11-30)
Status: source updated; rendered verification pending.

Included files and purpose: scenes/player/weapon/floating_blade.gd changes only the Right-facing grip offset and target angle. Task and cumulative change records document the requested screenshot correction.

Integration effects: only Right-facing weapon pose changes; all other facings, combat, parry, inventory and saves remain unchanged.

Verification: git diff --check passes. Game/rendered gameplay was not run.

Limitations: confirm the Right pose against the screenshot in-game. No reviewer sign-off, commit or push claimed.

## N106 — Reverse Right-facing weapon rotation (2026-11-30)
Status: source updated; rendered verification pending.

Included files and purpose: scenes/player/weapon/floating_blade.gd changes only the Right-facing target rotation by an additional 180 degrees; task and cumulative change records capture the screenshot correction.

Integration effects: only Right-facing weapon orientation changes; grip location, other facings, combat, parry, inventory and saves remain unchanged.

Verification: git diff --check passes. Game/rendered gameplay was not run.

Limitations: confirm the corrected clockwise appearance in-game. No reviewer sign-off, commit or push claimed.

## N107 — Apply the corrected sword angle to Left (2026-11-30)
Status: source updated; rendered verification pending.

Included files and purpose: scenes/player/weapon/floating_blade.gd applies the corrected 300-degree target angle to Left as well as Right. Task and cumulative change records document the requested extension.

Integration effects: Left/Right use the same corrected blade angle; their grip offsets and flips remain facing-specific. Up/Down, combat, parry, inventory and saves are unchanged.

Verification: git diff --check passes. Game/rendered gameplay was not run.

Limitations: visually confirm both facing poses in-game. No reviewer sign-off, commit or push claimed.

## N108 — Package all current changes (2026-11-30)
Status: commit scope recorded before commit; final commit result will be reported separately.

Included paths and per-file purposes: see the complete N108 inventory in `docs/project-changes-2026-11-14.txt`.

Integration effects: combines the existing basement progression/wave/dialogue/HUD work and latest weapon pose changes in one requested commit. Includes the currently tracked Godot cache artifacts and the untracked `.TMP` snapshot, called out explicitly in the inventory.

Verification: `git diff --check` passes. No new tests or playtests were run during commit preparation. N105–N107 weapon poses remain visually unverified.

Limitations: no reviewer sign-off is claimed; no push requested/performed.

## N109 — Swap Left-facing grip as well as angle (2026-11-30)
Status: source and fixture expectations updated; rendered verification pending.

Included files and purpose: `scenes/player/weapon/floating_blade.gd` moves only the Left-facing grip to the opposite hand while preserving the shared Left/Right rotation; `tests/parry_weapon_pose_check.gd` updates expected Left/Right grip offsets and angle.

Integration effects: Left grip moves to the opposite projected hand. Right pose and shared Left/Right angle are unchanged; Up/Down, combat, parry, inventory and saves remain unchanged.

Verification: `git diff --check` passes. Godot fixture and rendered gameplay were not run.

Limitations: visually confirm both side-facing grip positions in-game. No reviewer sign-off, commit or push claimed.

## T094 validation record — optional B1 branch rooms (2026-11-30)
Status: implementation complete at source level; runtime acceptance remains pending.

- PASSED (static, superseded by N111 relocation): initial placement had 923 Floor cells and 296 Wall cells. The updated placement has 975 unique Floor cells (baseline 825) and 383 unique Wall cells (baseline 244); both room footprints, corridor runs, four room/path openings and NPC placements are present, with no duplicate cells.
- PASSED (static): all NPC scene/script, Dialogic character and timeline paths referenced by basement_1 resolve to source files.
- PASSED: `git diff --check`.
- NOT RUN: Godot scene load, visual check, room traversal/return, interaction prompt, dialogue advancement, reward persistence, and repeat interaction. Not run in this implementation pass; runtime claims are withheld.
- Review: Lam / Quan map review and actual teammate agreement have not been recorded.
- Limitation: GridMap placement and wall-cell visual orientation still require Godot review. T094 remains incomplete for runtime acceptance.

### N111 follow-up — screenshot-directed room relocation (2026-11-30)
- Updated layout: recovery room cells x52–58/z24–30, connected east from the existing connector by a corridor on z29; NPC room cells x64–70/z43–49, connected east on z34 then south along x63. NPCs moved with their rooms.
- PASSED (static): all room/path floor cells exist; corridor start/room doorway cells at (37,29), (52,29), (37,34), and (64,46) have no wall cell; path junction floors connect to the original connector; cell keys are unique.
- PASSED: `git diff --check`.
- NOT RUN: Godot render, traversal, collision, dialogue, reward, or save-persistence checks. Quan review remains pending.
- Resource note: generated `.uid` sidecars appeared for the new dialogue and NPC source files, and tracked `.godot/uid_cache.bin` is modified. Neither was hand-edited or removed; preserve for review under the project cache-safety rule.

### N112 validation — left-facing sword rotation (2026-11-30)
- PASSED (static): `floating_blade.gd` uses 120° for Left, which is the existing 300° side-facing pose rotated 180° and normalized; Right remains 300°, and Up/Down keep the prior hand-relative angle calculation.
- PASSED (static): the existing pose fixture expects 120° for Left and 300° for Right.
- PASSED: `git diff --check`.
- NOT RUN: Godot pose fixture and rendered in-game check; visual behavior is not runtime-verified. No Bao reviewer sign-off is recorded.
- Existing B1 side-room changes, generated UID sidecars/cache, and the pre-existing `project.godot` modification were kept untouched by this pose change.

### N113 validation — Traveler art and dialogue (2026-11-30)
- PASSED (static): `assets/npc/Traveler.png` exists and is referenced by the `basement_1` Traveler instance and the Dialogic character's normal portrait.
- PASSED (static): the shared NPC scene/script displays the assigned Sprite3D texture with nearest filtering and hides the placeholder capsule/head for textured NPCs; the caretaker still uses the placeholder meshes.
- PASSED (static): the NPC node and Dialogic speaker display as Traveler; first-time/repeat Vietnamese dialogue is updated; `reward_experience = 1` remains unchanged.
- PASSED: `git diff --check`.
- NOT RUN: Godot texture import, scene load/render, actual conversation/portrait display, and reward checks. No runtime result or reviewer sign-off is claimed.
- Scope note: retained the Traveler node's current transform and the existing B1 layout edits; the supplied PNG was not modified.

### N114 validation — replace first side-room NPC with Foxy-sized Traveler (2026-11-30)
- PASSED (static): B1 scene now contains exactly one instance of the shared side-room NPC, named Traveler; the RecoveryCaretaker/Linh instance is absent.
- PASSED (static): Traveler is at the former first-side-room NPC transform (110, 0, 54); PNG, one-time EXP, first/repeat dialogue references remain assigned.
- PASSED (static dimensions): Foxy sheet is 256×1536 with 4×24 frames, so one Foxy frame is 64×64; Traveler source is 256×256. Local sizing formula yields pixel_size 0.015625 and 4×4 world units, matching Foxy's frame at 0.0625.
- PASSED: `git diff --check`.
- NOT RUN: Godot import/render, interaction, or dialogue playtest. Visual appearance is not runtime-verified; no reviewer sign-off is claimed.
- Scope: removed only the caretaker scene instance. Existing room geometry, Traveler dialogue/reward, image file and unrelated working-tree edits are preserved.

### N115 validation — Traveler gives one healing potion (2026-11-30)
- PASSED (static): `healing_potion` is defined in the item catalog as the existing healing consumable; Traveler's scene instance sets `reward_item = "healing_potion"` and no longer sets an EXP reward.
- PASSED (static): the shared NPC reward path calls `GameManager.grant_item(reward_item)` and retains the existing one-time `b1_side_room_research_reward` flag.
- PASSED (static): first-time and repeat Traveler dialogue both refer to a healing potion; first-time dialogue no longer promises EXP.
- PASSED: `git diff --check`.
- NOT RUN: Godot interaction/inventory runtime check; no runtime result is claimed.
- Save note: a save that already recorded the existing one-time reward flag remains claimed and will not receive a second reward after this change. Fresh/unclaimed interactions receive the potion.

## N116 validation — Arcana room rewards and combat feedback (2026-11-30)
- Implemented: six stage-scoped nonstacking blessings, one claim per cleared wave room, stable three-choice offers, saved flags/reload behavior, responsive deferrable UI, active-wave/remaining-enemy display, melee/parry procs and pixelfx reward burst.
- PASS: Godot 4.7.2 isolated headless 32/32 and final rendered Compatibility/ANGLE 32/32, engine exit 0. Covers actual Player melee/parry hooks, burn/slow, cooldown and resource caps, duplicate claims, persistence, scope, combat/dialogue blocking, UI fit at 480x270/270x480/360x270, defer/teardown pause lifecycle, FX spawn and cleanup.
- PASS: existing basement wave fixture 371 PASS / 0 FAIL (only isolated-directory guard adapted in disposable copy). No production saves/settings or source .godot imports were used for test writes.
- VISUAL: inspected exported pixelfx contact sheet, final reward selection at 960x540 and in-world burst. Final badge text uses a readable parchment tint when no choice is pending.
- PASS: git diff --check. Logs/screenshots: docs/validation/arcana-blessings-2026-11-30/.
- Initial fixture Array type error fixed in fixture; no final script/parse/compile errors. Vendor UID fallbacks, CheatMenu anchors and shutdown ObjectDB/resource-in-use diagnostics remain; see cumulative N116 log.
- NOT VERIFIED: full campaign balancing, natural gameplay/input pacing, every dialogue/transition combination and exported build. Last-room blessings have limited time to be used before stage exit; effects remain deliberately scoped to their stage. User states permissions obtained; independent owner/reviewer acceptance not claimed.

## N117 validation — Progression, Gold and linked skills (2026-12-01)
- PASS: Godot 4.7.2 isolated headless 61/61 and rendered Compatibility/ANGLE 61/61, engine completion 0. Fixture runs only with custom user directory ArcanaN116-review, writes user://n117-fixture.json, and uses a disposable project copy. Production save/settings and source .godot caches were not used for writes.
- Covered: starting-budget constants; EXP/source deduplication and multi-level overflow; sequential unlocks and ultimate dependencies; exact old skill refunds; old commerce refund through actual save/load, checkpoint migration and no repeated refund; invalid/unaffordable trades, stack sale and stale-sale rejection, equipped/starter protection; Gold-only enchantment, stale epoch rejection and persisted Gold quotes; simultaneous Gold/farm/inventory rollback; new save roundtrip.
- Covered using actual Player/HitArea/TrainingDummy: projectile callback primes visible mark; contact modifier puts +50% damage into a single hurt event; mark consumes once; different element rejected; support cast primes melee; pause/expiry; each elemental benefit; fire evolution; low-HP rage rejection; Ma Hoa consumes projectile mark before timeout; respec invalidates mark. Controlled contacts verify outgoing damage/status hooks rather than natural enemy attack timing.
- Covered actual farm controller seed choices and save, inventory trade modal, separate balances, panel bounds at 480x270 logical / 960x540 physical, skill-tree gates and selected named prerequisite/combo description, and menu pause release.
- PASS: existing N116 Arcana fixture 32/32 after shared Player/HitArea changes. No need to repeat unrelated wave/map tests from N116: no wave/map changes in this group. PASS: git diff --check.
- VISUAL: inspected n117-trade.png (purchase list, separate sell actions, stock and balances), n117-skill-tree.png (selected Ice skill description/action), n117-combo.png (combat burst), n117-mark.png (cyan DẤU BĂNG below health bar). Evidence: docs/validation/progression-economy-2026-12-01/.
- During validation, added-stock trade UI initially overflowed its panel and persisted enchant offers still validated old SP costs. Fixed with separate wrapped item names/short sale buttons and Gold quote validation; final 61 checks pass. Target label was repositioned after rendered inspection to avoid the health bar. Initial 53/53 runs were superseded by the expanded final suite.
- Known diagnostics: existing vendor BattleFX invalid UID fallback to text paths; existing CheatMenu anchor warning; exit cleanup reports ObjectDB/resource-in-use (8 instances/3 resources in final headless N117, 4/1 in rendered and N116). No final script parse/compile/runtime errors observed; cleanup diagnostics are not claimed fixed.
- NOT VERIFIED: natural full-campaign economy/difficulty, every scene-transition combination, every enemy type, gamepad flow and exported build. Gold is shown in inventory/merchant UI; buying is an inventory feature rather than a physical general trader. No new bitmap assets; reuse existing pixelfx and skill icons, with code-created elemental markers. User authorization retained; no independent teammate sign-off or commit/push.

## N118 validation — Three-line Arcana book (2026-12-01)
- PASS: Godot 4.7.2 disposable ArcanaN116-review copy/user directory. Book fixture headless 29/29 and rendered Compatibility/ANGLE 29/29; actual Stage/Player/SkillTree and controller are used. Source saves/settings/cache were not test targets.
- Covered: opening with pause, two page turns, separate palette, seal tab replacing floating badge, 3 offers and 3 inscription lines, explicit destination then confirmation, full-slot overwrite with only 3 active effects, room history retained separately, stale submission rejected, actual save serializer roundtrip/controller reconstruction, revisiting with no pending offer, reading inscriptions, restoring ordinary palette, combat opening guard, legacy saves with more than 3 claims, all 3 lines visible and book bounds at 270x480/360x270, pause release.
- Covered: projected combo mark and slow-clock positions above actual TrainingDummy health bar; combo consume no longer shows a toast. Slow-clock subsequently moved farther right along camera basis and higher to avoid the mark text in the rendered inspection.
- PASS: adapted N116 slotted-proc/pause regression 27/27. Replaces obsolete standalone-modal checks; unslotted Fury no longer adds rage, equipped melee and parry procs/caps remain valid. PASS: N117 progression/economy/combo regression 61/61. PASS: git diff --check.
- VISUAL: inspected choice folio, explicit overwrite, three inscribed lines and status placement at 960x540; typography tightened so all 3 inscriptions are visible. Arcana title uses the regular font for clean Vietnamese, normal skill folio keeps serif. Logs/screenshots: docs/validation/arcana-book-2026-12-01/.
- During development, empty offers used an untyped array and a broad font edit briefly introduced an undefined variable; both fixed before final runs. An initial proc fixture expected rage from an unslotted effect; corrected to the three-slot behavior and final checks pass. No final script parse/compile/runtime errors observed.
- Existing diagnostics remain: vendor BattleFX UID path fallbacks, CheatMenu anchor warning, shutdown 4 ObjectDB instances/1 resource. Full natural campaign/gamepad play, every enemy sprite/camera combination and export are not verified. Prior saves with >3 rewards preserve claims but activate only first 3 valid unique effects until overwritten with later rewards. User permission retained; no independent reviewer agreement, commit or push.

## N119/N120 validation — Faster repeated turns and Left mirror (2026-12-01)
- PASS: Godot 4.7.2 disposable ArcanaN116-review copy, rendered Compatibility/ANGLE book fixture 30/30. Five cycles now use 12ms interior/18ms edge frame holds (previous 45/65ms); opening completes by 1.9s, leaving Arcana is still turning at 0.5s and finishes by 1.7s. All existing inscription/save/pause checks pass. Ordinary tab changes retain a single fast cycle.
- PASS: headless weapon pose fixture 80/80 across four facings and four camera yaws. Left flip is inverted from true to false relative to the previous pose; Right/Up/Down flip expectations, grip projection, blade-tip basis, size and parry stability pass.
- Existing pose fixture needed an explicit bool type, committing its queued facing, restoring its camera after Player ready, and invoking the normal blade frame update. Grip check now compares projected positions because intentional sprite depth changes world coordinates while retaining visible grip. These fixture corrections resolve initial parse/stale-state failures; no production camera/direction/depth behavior changed. Only disposable guard adapted from ArcanaWaveN87 to ArcanaN116-review; source guard retained.
- PASS: git diff --check. Evidence: docs/validation/book-speed-weapon-left-2026-12-01/ (n119-rendered.log, n119-rendered-errors.log, n120-pose.log). Existing vendor UID fallback, CheatMenu anchor and shutdown cleanup diagnostics remain (book 4/1, pose 3/1 ObjectDB/resource counts). No final script errors. Natural campaign/export and human visual acceptance remain pending. No production save/settings writes, commit or push.

## N121 validation — First-room dummy tutorial (2026-12-01)
- Static source review: existing B1 practice dialogue introduces the dummy and starting SP; tutorial waits for story_basement_practice and runs in basement_1 only.
- Static source review: uses existing TrainingDummy, filters actual hit target, reads remappable InputMap actions, waits for actual Wind skill allocations and selected skill cooldown. Tutorial can be skipped and stores completion. Dummy label is localized.
- NOT RUN: Godot import/parser, natural tutorial sequence, controller input, small viewport layout, save re-entry. Runtime remains unverified. No tests or production-save writes performed this turn.
- Superseded by user request: popup adapter and scene instance were removed; original Training Dummy label restored. Tutorial is no longer installed.

## N122 validation — Elemental seal labels (2026-12-01)
- Static: Player combo label maps wind/fire/ice/lightning to ẤN PHONG/HỎA/BĂNG/LÔI.
- Colors, form keys, damage, durations, save data, reward system and Arcana book remain unchanged. Runtime render not performed.

## N123 validation — Web-safe menu glyphs (2026-12-01)
- Static: main_menu.gd no longer uses ✦ in the title, arrow symbols in navigation hint, or ▶ as the button focus/hover marker. Replaced with ASCII '&', Vietnamese text, and '>'.
- The settings label itself remains “Cài đặt”; its unexpected leading square was the shared button focus marker. Main menu language, button actions, focus behavior and layout were not otherwise changed.
- NOT RUN: Godot parser/import, browser or itch Web export/render. Actual glyph display on itch remains unverified.

## N124–N128 validation — Mentor gameplay and mobile Web (2026-12-01)
- Final Godot 4.7.2 isolated ArcanaMeleeN124 copy/custom user directory: melee_feel_check rendered 78/78; mentor_gameplay_check headless 68/68 and rendered Compatibility/ANGLE 68/68; mobile_mentor_check rendered 18/18. Progression/economy regression 61/61; final rendered basement_wave_check WAVE_FAILURES=0. Original saves/settings and tracked caches were not validation targets.
- Melee checks cover separate/duplicate/re-entrant target contacts, interruption, actual HP feedback, one local impact hold, dash/buffer responsiveness, pointer projection/real OS cursor and camera yaws, occluded/dead/hidden/distant/other-floor targets, surrounding mobile selection and fallback. Earlier headless mouse checks required correction because synthetic input does not warp the OS cursor; final rendered run verifies actual cursor movement. The inherited full weapon_combo fixture retains obsolete recovery assumptions and is not claimed passing.
- Farm checks cover three timing successes/bonus, timeout/guaranteed produce, close/resume/reload without another seed, legacy crop, duplicate completion, seed/brew integration and responsive panel. Cover checks instantiate actual B1/B2, verify eight colliders/world rays and graph paths, actual Player walking blockage/side lane/dash, and actual Skeleton/Wizard navigating around cover. Wave regression covers spawn/batch/death/room completion/gates/rewards/teardown. These are controlled fixtures, not a natural campaign playthrough.
- Mobile checks cover desktop absence, surrounding target acquisition, sustained ordinary attacks without accidental charge/stamina cost, simultaneous movement, release, pause/dialogue/hide cleanup, independent charge, control bounds, actual texture sizes/centers and separation of all button circles. Existing desktop hotbar/cooldown/stamina/EXP remains visible; context buttons were moved clear of it. Phone controls live in their own CanvasLayer so PlayerHUD scaling does not shrink their geometry.
- Exported-component browser smoke: tests/mobile_web_smoke.cjs copies the real mobile_controls script/scene and two existing Joystick Pack images into a disposable tiny project, supplies clearly scoped Player/CameraRig stubs, imports and exports a no-thread Godot Web PCK, serves only on loopback, and uses headless Edge/Chromium through Playwright. Desktop and touchscreen laptop: zero touch buttons/hidden; Android and iPhone user-agent/touch emulation: 18 buttons, textures loaded, simultaneous two-finger joystick+jump and release pass. Four profiles pass, no pageerrors. This is actual Web engine/component execution with browser emulation, not physical Android/iOS or Safari and not the whole game export. Original project already enables ETC2 import; the initial tiny fixture omitted it and export failed until that fixture setting was corrected. No production export preset changed.
- Visual inspection: combo-mobile-mentor.png (actual Player HUD/control layout), mobile-web-android.png and mobile-web-iphone.png (exported component), mentor-timing.png and mentor-harvest-result.png (timing/result), mentor-cover-b1.png/mentor-cover-b2.png (existing scene assets/lanes); combo-n124-melee.png retained. Evidence under docs/validation/mentor-gameplay-2026-12-01/; earlier melee evidence also under docs/validation/melee-feel-2026-12-01/.
- Development failures retained and superseded: routing-debug.log 66/68 and interim67/68 exposed nearest-cell reversal and a B2 cover spanning cells. Skip route point0 and center B2 Room1 cover on cells; final68/68. Old mobile-headless.log 13/14 charge setup pressed during existing cooldown; fixture waits for idle/cooldown. Interim rendered17/18 found attack/dash hit circles touching; final18/18 after spacing correction. Initial texture sizing and HUD transform defects were fixed before final screenshots. mobile-web-diagnose.log is exploratory export evidence, not final acceptance.
- Known pre-existing diagnostics: vendor BattleFX invalid UID fallback to text paths, CheatMenu opposite-anchor warning, exit ObjectDB/resource-in-use diagnostics (final mentor6/1, mobile4/1; see logs). No final script parse/compile/runtime errors observed. No claim that shutdown cleanup warnings are fixed. Skill creator quick_validate passes; git diff --check passes (existing CRLF normalization warnings only).
- Limits: natural full-campaign balance/traversal and all enemy variants, physical multitouch/browser chrome/safe areas, Safari/WebKit rendering, full-game Web performance/hosting and independent owners/reviewers remain unverified. Existing N116/N117 user-reported cross-owner authorization retained; no new teammate sign-off inferred. No generator, external game art, production save/cache manipulation, commit or push.

## N129 validation — Two-thumb combat (2026-12-01)
- Final source: center ATK hold uses prior repeat/auto-target; dragging beyond 30% button radius selects explicit camera-relative heading, with no automatic target override. Direction is still committed only at strike entry by the existing combat state. Global touch routing retains movement/attack finger IDs outside control bounds. Existing Joystick Pack handle/background reused; pressed texture uses background size to prevent shrink/offset.
- Real Player scene on isolated ArcanaMeleeN124 copy/custom user directory: headless-local-input.log 34/34; final-rendered.log 34/34 using Godot 4.7.2 Compatibility/ANGLE. Tests cover actual viewport touch/drag dispatch, simultaneous fingers, center auto mode, off-circle movement/manual attack, third-finger noninterference, touch cancellation, zero-vector finger reset on dialogue, fresh input after interruption, native carry release on pause, focus cancellation and actual CameraRig direction at four yaws; previous hold-repeat/charge/layout checks remain passing.
- PC/combat regression: melee-windowed.log 78/78, exit0, including actual OS cursor, pointer plane/camera checks, per-strike committed heading, auto-target eligibility, real physics contacts, deduplication and dash/buffer. Initial hidden helper run melee-rendered.log was74/78 with four real-pointer failures; windowed960x540 run of the same unchanged fixture passes all four. This isolates the failure to the hidden/window setup; exact OS focus behavior was not separately instrumented.
- Web: mobile-web-results.json/web-run.log 4/4 Chromium/Edge emulation profiles. Desktop and touch laptop hide controls; Android/iPhone show packaged art. Browser-originated simultaneous movement+jump and movement+attack drag beyond circles pass, touchCancel clears movement/held attack/aim, no page errors. This exports the real touch component with explicit Player/CameraRig stubs, not full combat or physical phones/Safari.
- Visual inspection: combo-mobile-directional.png, combo-mobile-mentor.png and mobile-web-android.png. Final attack background stays centered at full size; direction handle is visible. Native screenshot uses a controlled test scene, not campaign footage.
- Historical evidence: headless.log26/34 used screen-space injection with local coordinates. Fixed fixture via Viewport.push_input(event,true); headless-local-input34/34. rendered.log34/34 precedes pressed-texture fix; final-rendered34/34 includes it. Godot API source: https://docs.godotengine.org/en/stable/classes/class_viewport.html#class-viewport-method-push-input.
- Diagnostics: pre-existing vendor BattleFX UID fallbacks, CheatMenu anchor warning, occasional same-state transition warning and shutdown ObjectDB/resource-in-use reports remain. Final mobile4/1; inspect regression error log for its counts. No final script parse/compile errors. git diff --check passed; node --check passed.
- Limits: no physical phones, Safari/WebKit, full-game Web export/performance, natural campaign/menu usability or independent reviewer acceptance. No art downloads, map/library generators, production-save/settings writes, commit or push. Existing editor may import new evidence PNGs into .import sidecars; those are not runtime game asset changes. Pre-existing tracked cache changes preserved.


## N130 validation — Held melee, shake and death FX (2026-12-01)
Final source checked in disposable ArcanaMeleeN124/custom user directory with fixture-specific saves, Godot4.7.2 Compatibility/ANGLE, rendered960x540. No production save/settings writes or tracked cache cleanup. This is controlled actual-scene evidence, not a natural campaign playthrough.
- feedback-final-rendered.log:47/47, exit0. Actual Player sword/axe/spear/dagger/starter Blade: immediate press; sustained ordinary repeat across complete combos and recovery; no charge/attack stamina cost; release stops and misses do not shake. Tap produces one strike; dash cancels. Real CameraRig translation visibly changes across frames, amplitude<=0.18, unchanged rotation and melee/skill aim within0.005, complete decay, intensity0/pause/dialogue/snap cleanup. Actual physics melee contact produces spark and shake; received damage produces shake. Actual Skeleton HurtArea/death callback produces exactly one external poof, keeps death state, exactly one EXP drop, survives enemy deletion and frees after playback.
- melee-final2-rendered.log:76/76, exit0. Existing actual overlap/contact dedup/re-entry/separate targets/cancel/Arcana/impact hold/buffer/dash/target eligibility and real OS-cursor aim checks pass. Old stationary-charge/dash-charge-only synthetic hold cases removed because those attack branches no longer exist; no contact regression was weakened. Initial melee-rendered.log stopped at old _buffer_released lookup; interim melee-final-rendered.log77/78 failed old charged-contact expectation. Those historical logs are not acceptance.
- mobile-final-rendered.log:33/33, exit0. Actual Player/touch component: hold-repeat, nearby auto aim, concurrent joystick/manual drag, captured fingers beyond circles, cancel/release/dialogue/pause/hide/focus cleanup and fresh-touch re-entry, native carry release, actual textures/layout and four camera yaws. Separate-charge check replaced by button-absence assertion; one removed-button bounds check is obsolete. mobile-rendered.log33/33 is earlier evidence; final run includes the contact spark.
- waves-rendered.log:371 PASS, WAVE_FAILURES=0, exit0. Actual B1/B2/B3 physical entry, complete configured batches, boss count, health-zero and queue_free removal, clear/gates, one chest, save/restore and teardown preserved. Only the existing fixture custom-user guard was adapted in the disposable copy; repository wave fixture unchanged.
- web-final-run.log/mobile-web-results.json:4/4 Chromium/Edge device emulation, no page errors. Desktop/touch laptop hidden; Android/iPhone17 controls, packaged art, simultaneous movement+jump and movement+dragged attack/cancel pass. This exports real touch script with explicit stub Player/CameraRig, not full game combat or real phones/Safari. Initial web-run.log lacked module search path; resolved using bundled Playwright via NODE_PATH, no install/download.
- Visual inspection: bundled poof/hit-spark rendered contact sheets; combat-death-poof.png shows compact poof at dying Skeleton, mobile-controls.png shows17-action layout without CHARGE; mobile-web-android.png/mobile-web-iphone.png exported layout. Poof uses original49 frames/30fps/pivot metadata at2.2 playback; contact spark original16 frames/30fps at1.8. Existing slash and ice shield assets/cast ring untouched.
- Diagnostics: vendor BattleFX UID fallbacks and CheatMenu anchor warning persist. Final feedback9 ObjectDB/1 resource, melee8/1, waves12/1 at shutdown; exact object origins not investigated or claimed fixed. No final script parse/compile/runtime exceptions. Review actual mobile-final-rendered.log for its exit counts. Import log has existing2 ObjectDB exit warning. git diff --check passes with existing CRLF normalization warnings only.
- Limitations: no physical Android/iPhone multitouch, Safari/WebKit, safe areas/orientation/device performance, full-game Web build/hosting, natural campaign feel/balance, all enemy/cinematic variants or independent reviewer acceptance. Existing recorded cross-owner user authorization retained; no invented sign-off. Source worktree already had extensive dirty changes and .godot/uid_cache.bin modified; preserved, no hand-edit/discard. Existing source editor may auto-generate .uid/.import sidecars. No map/library generators, new external art, production saves, commit or push.


## N131 validation — Slash communicates actual hitbox (2026-12-01)
- Final range-final-rendered.log:86/86, engine exit0. Godot4.7.2 Compatibility/ANGLE,960x540 rendered, disposable ArcanaMeleeN124/custom user directory and fixture-specific save. Actual Player sword/axe/spear/dagger/starter Blade at down/right/up/left directions: real active hit window reached, visual active strength1, all four rendered mesh footprint corners match actual transformed BoxShape3D within0.001, and strike heading stays committed. Reach3 enchant expands the real spear box and visual together. Pause freezes atlas frame, dash hides immediately, sustained hold reuses one helper/two meshes without accumulating effects and release/combo end leaves no visible indicator.
- melee-rendered.log:76/76, engine exit0. Existing real physics damage/dedup/separate/re-entrant contacts, interruption, health/Arcana callbacks, impact hold, buffering/dash, aim eligibility and actual OS-cursor direction checks remain passing. No damage/range/input/timing logic changed by N131.
- Visual inspection: final combo-range-sword-down/right/up/left.png, combo-range-axe.png, combo-range-spear.png and combo-range-enchanted-spear.png. Initial ground-only version was hidden by the Player billboard when facing north; upper in-box cut makes that direction readable while lower footprint remains grounded. All art pixels stay inside the plane extents. Existing sword-slash PNG/JSON and authored billboard slash remain unchanged; no generated bitmap or external art.
- Historical range-rendered.log:84/86, first sword-down case missed the short active window while subsequent19 scenarios passed. Initial Player/HUD/shader startup timing is a hypothesis, not an instrumented diagnosis; adding an initial untimed warm-up to the fixture yields86/86. No cold-start performance fix or natural first-attack acceptance is claimed. Original failed log retained; current PNGs are final-render screenshots.
- Diagnostics: no final GDScript/shader parse/compile/runtime exceptions observed. Existing vendor BattleFX UID fallbacks and CheatMenu anchor warning persist; final range25 ObjectDB/1 resource and melee30/3 reported at shutdown, exact object origins not investigated or claimed fixed. Import log retains2 ObjectDB shutdown warning. git diff --check passes with existing CRLF normalization warnings.
- Limits: controlled fixtures, not a natural campaign; no physical phones/Safari/full-game Web GPU/performance or cold-start acceptance, all terrain/cover occlusion scenarios, independent owner/reviewer agreement. Root worktree was already extensively dirty including tracked .godot/uid_cache.bin; preserved, no cache hand-edit/discard, no map/library generator, production-save/settings write, commit or push.


## N132 validation — Single horizontal sword sweep (2026-12-01)
- Godot4.7.2 Compatibility/ANGLE, rendered960x540 disposable ArcanaMeleeN124/custom user and unique fixture save. docs/validation/horizontal-sweep-2026-12-01/sweep-rendered.log:107/107, engine exit0. Existing actual Player fixture expanded to assert exactly one mesh with horizontal normal at five weapons x four directions, matching actual BoxShape3D corners/width/depth/rotation/upper in-box height, active visibility, reach3 enchant, advancing atlas frames, frozen pause, immediate dash hiding, repeated hold without FX accumulation and final release/end cleanup. Untimed fixture render warm-up retained; no cold-start performance acceptance claimed.
- Same source melee-rendered.log:76/76, engine exit0. Actual collision/contact dedup/re-entry/separate targets/interruption, impact hold, callbacks, buffering/dash and real OS-pointer targeting remain passing. N132 changes only normal-attack visual dispatch/helper/shader.
- Final screenshots inspected: combo-range-sword-down/up/right/left.png, axe/spear and enchanted-spear captures. One moving crescent is horizontal and follows attack reach; previous rectangular outline/fill and second duplicate slash are absent. Source sword-slash PNG/JSON unchanged. Sharp from bundled runtime was used read-only to measure visible blade pixels; no bitmap editing/download. Crop UV Rect2(22,16,88,78) is art-specific, while world size is taken from the actual shape.
- Known diagnostics remain: vendor BattleFX UID fallbacks, CheatMenu anchors, exit ObjectDB/resource-in-use reports (sweep25/1, melee30/3). No final script/shader parse/compile/runtime exceptions. git diff --check passes with existing CRLF warnings only. Physical phones/full-game Web GPU, cold-start performance, natural campaign/terrain coverage and independent acceptance not performed. No generators, production-save/settings writes, cache edits, commit or push.


## N133 validation — Arcana to personal matches elemental turn (2026-12-01)
- docs/validation/book-turn-direction-2026-12-01/book-rendered.log:33 checks/0 failures, engine exit0, actual B1 Stage/Arcana/SkillTree in the same disposable Godot4.7.2 Compatibility/ANGLE project/custom user directory. Only fixture custom-user guard was adapted in the disposable copy (ArcanaN116-review -> ArcanaMeleeN124); production guard/source path unchanged.
- During live tween, Arcana -> weapon/elemental observed BOOK_TURN_RIGHT_SHEET; after returning to Arcana, Arcana -> character/personal observed that same sheet at0.5s. Final personal tab completes with normal tint and retained book pause ownership. Existing five-turn timing, pause restoration, claim/inscription/overwrite/slots/save/reload and responsive book checks also pass. arcana-to-personal-turn.png inspected during actual animation.
- Source diff against task baseline: one direction-selection condition changed in skill_tree_layout.gd; all pre-existing dirty UI content preserved. No other page navigation rule was changed.
- Known diagnostics: vendor UID fallback/anchor warnings and shutdown4 ObjectDB/1 resource remain; no final script parse/compile/runtime exceptions. Real touch-device/browser animation and independent visual acceptance remain unverified. No production-save/settings writes, cache edits, commit or push.


## N134 validation — Ground-level width and elemental color (2026-12-01)
- Godot4.7.2 Compatibility/ANGLE rendered960x540, disposable ArcanaMeleeN124/custom user directory, user://ground-element-sweep-n134-fixture.json. sweep-rendered.log147/147, engine exit0; melee-rendered.log76/76, engine exit0. Evidence: docs/validation/ground-element-sweep-2026-12-01/.
- Actual Player five weapons x four directions: one horizontal mesh, plane corners match real box X/Z and lower face+0.025 within0.001 (authored ground-relative height~0.075), committed heading/real hit window and bright active state correct. Reading current sampled source pixels at active frames confirms bright blade spans>=90% of world-width UV range, removing prior padding shrinkage while keeping actual mesh extents. Equipment reach/width, reach3 enchant, changing frames, pause freeze, dash hiding, hold reuse and release/end cleanup remain passing.
- All20 weapon/direction cases verify actual shader palette selected from equipped resonance: sword/lightning yellow, axe/ice blue, spear/fire orange-red, dagger/wind mint, starter Blade neutral pale. Shader replaces source blue body with elemental hue and preserves white highlights. Visual inspection of final right-facing sword/axe/spear/dagger captures confirms distinct colors and low placement; remaining direction/weapon/enchant screenshots retained. Existing source PNG/JSON untouched; bundled Sharp was used read-only to measure source pixels.
- Existing76-case real melee overlap/contact dedup/re-entry/separate targets/cancel, callbacks, impact/buffer/dash, aim eligibility and actual OS cursor all pass. No damage, hitbox size, element rule, input or camera behavior changed.
- Known diagnostics: vendor BattleFX UID fallbacks/CheatMenu anchor warnings and shutdown ObjectDB/resource-in-use remain (sweep25/1, melee30/3). No final GDScript/shader parse/compile/runtime exceptions. git diff --check passes with existing CRLF warnings only.
- Limits: controlled flat-floor fixture, not natural campaign; depth testing intentionally keeps ground slash naturally occluded by actors/terrain (north-facing cut may be partly behind Player). No all-terrain/slope/campaign, physical phones/Safari/full-game Web GPU, cold-start performance or independent reviewer acceptance. Prior extensive dirty changes/cache retained; no production-save/settings writes, generators, art edits/downloads, cache hand-edit/discard, commit or push.


## N135 validation — Garden NPC trade, no backpack shop (2026-12-01)
- Final docs/validation/garden-npc-trade-2026-12-01/trade-final-rendered.log:31/31, engine exit0, actual Garden Stage/Player/Farm/Dialogic/InventoryMenu in disposable ArcanaMeleeN124/custom user directory, Godot4.7.2 Compatibility/ANGLE rendered. Native startup window requested960x540; existing test-user settings/DPI may size captures differently. No physical-device claim.
- Actual near-NPC interact reaches dialogue; seed choice2 and brewing choice3 preserved; new item trade choice4 hands directly to merchant UI with Player interaction lock and no residual timeline. Real purchase buttons spend unchanged40 Gold/potion, merge stacks, sell exactly one at existing quarter price and remove final item; equipped starter absent from sales. Save contains Gold/inventory together. Insufficient Gold/checkpoint conflict/stale sale/closed-shop callbacks cannot mutate. Back returns to dialogue, seeds still cost10 Gold, brewing still opens, close restores movement. Non-Garden merchant rejects signal/panel. Bag rejects old trade entry and shows three ordinary tabs, pauses/closes correctly.
- Final merchant fixed-header screenshot npc-shop-final.png inspected: merchant name and200 Gold remain visible while rows scroll; backpack-final.png shows no trade tab. Earlier npc-shop.png/trade-rendered.log30/30 predate the fixed-header refinement and are retained as history.
- Current economy-final-rendered.log (under normal-element-traits evidence):62/62, exit0; actual existing prices/save/migration/enchant/stack protections and updated backpack expectation pass. Final farm-final-rendered.log:68/68, exit0; existing active harvest timing/save/reload/seed/brew plus integrated cover/route checks pass after header/status changes. Original economics fixture was61 checks; one additional explicit obsolete-trade rejection assertion makes62, no transaction safety test removed. Only its disposable custom-user guard was adapted.
- Limits: controlled actual-scene/UI fixtures, not natural full campaign or real touch/browser shop acceptance. No price/schema/generator/map composition change. Existing vendor UID/anchor and shutdown ObjectDB/resource warnings persist (trade4/1, economy4/1, farm6/1); exact object origins not investigated. No final script/shader runtime exceptions. No production saves/settings/cache manipulation, commit or push; no independent reviewer sign-off.

## N136 validation — Tâm Bão sustained nearby Lightning damage (2026-12-01)
- Final docs/validation/lightning-storm-2026-12-01/storm-final2-rendered.log:19/19, engine exit0, current Player/Enemy source, Godot4.7.2 Compatibility/ANGLE rendered in same disposable custom user project. Earlier storm-rendered.log/storm-final-rendered.log19/19 are prior source snapshots; final2 includes final slow/stun integration.
- Actual cast produces a fractional first hit, consumes rage and unchanged20s cooldown once, rejects overlapping cast. Real near-target HP signals record exactly8 pulses with first at0 and last~1.75 game seconds; both nearby targets receive preserved total scaled damage. Far/other-floor/hidden exclusions pass, active flag ends at2s with no later hits/no self-rage. Repositioning actual Player causes old target to stop and new nearby target to receive later ticks. Pause freezes HP and elapsed game time, resumes correctly; dialogue/death cancel future damage. Actual Skeleton in ordinary hurt state still receives periodic damage and lethal callback/EXP drop; freeing caster leaves no detached damage loop.
- lightning-storm.png inspected: existing ultimate presentation and enemy electrical statuses/sparks. No new bitmap/asset/AI rewrite for storm. Tâm Bão description updated to continuous nearby Lightning damage for2s.
- Limits: no natural campaign balance/all enemy variants/long performance or real phone/browser export, cinematic input playthrough or independent acceptance. Existing vendor UID/anchor and shutdown8 ObjectDB/1 resource warnings persist; import2 ObjectDB. No final parse/compile/runtime exceptions. Unique fixture saves only; no production writes/cache discard/generator/commit/push.

## N137 validation — Selected-element normal attack traits (2026-12-01)
- Final docs/validation/normal-element-traits-2026-12-01/traits-final2-rendered.log:29/29, engine exit0. Actual Player/HitArea/Enemy and real GameManager form purchase (initial3 SP) in isolated custom user directory. Ordinary fixed-element weapon has no passive before selecting; buying chosen form alone works without first active skill. Choosing Fire on Lightning sword applies Fire to every damaged target and updates slash color; rejected duplicate cannot re-damage/refresh. Real DOT applies0.5 HP and expires; held hits refresh one burn rather than stack. Ice real contact slows4->2, pause freezes timer, duplicate refresh preserves base/factor, expiry restores4. Lightning chosen on neutral Blade pauses actual Skeleton physics AI/AnimationPlayer; pause freezes stun clock, animation cannot advance while stunned, expiry restores both. Wind same-weapon swing beat is base/1.25 and combo recovery0.4s; clearing selection restores baseline, Wind->Fire next hit burns with no retained haste.
- Actual controlled status screenshots combo-normal-fire/ice/lightning.png and normal-wind-to-fire.png inspected (plain fixture environment, not campaign art). Reuse existing status effects; skill-tree descriptions include traits/durations and selected-element rule.
- Final melee-final-rendered.log:76/76, exit0 after final slow fix, including actual collision/dedup/separate/re-entrant contacts, callbacks/buffer/dash, target eligibility and real OS-cursor aiming. economy-final-rendered.log62/62, farm-final-rendered.log68/68 and storm-final2-rendered.log19/19 also pass on final shared code.
- Historical failures retained: traits-rendered.log14/27 used manual GameManager.reset without initial SP, so actual form purchases correctly failed; corrected isolated setup to initial3 SP without product pricing changes. traits-final-rendered.log26/27 exposed real slow expiry not restoring movement. Static old implementation had multiple refresh coroutines and mixed Timer/wall-clock deadlines; exact failing callback timing not instrumented. Replaced with one refreshed game-time slow lifecycle, added pause/refresh cases, final29/29 confirms current restoration. Prior baseline lookup found no external direct use of removed slow deadline property/await slow method.
- Known diagnostics: existing vendor BattleFX UID fallback/anchor warnings and shutdown resource reports remain (traits20 ObjectDB/5 resources; final melee counts in log). Categories are known; exact leak origins not audited or claimed fixed. No final GDScript/shader parse/compile/runtime exceptions; git diff --check passes with existing CRLF normalization warnings.
- Limits: controlled fixtures rather than natural campaign balance/all enemy/cinematic/tween variants; no physical phones/Safari/full-game Web performance or independent owner/reviewer acceptance. Tuning is current implementation, not playtester agreement. Prior extensive dirty work and tracked .godot/uid_cache.bin preserved; no production-save/settings writes, cache hand-edit/discard, generators, external art, commit or push.


## N138 validation — Reference-style HUD control guide (2026-12-01)
- Shipped ui/hud.tscn now instantiates independent layer21/control_guide.gd above existing mobile layer20; no combat/input binding changes. Card body/containers/labels use MOUSE_FILTER_IGNORE; only close/reopen buttons capture GUI input and have no keyboard focus. Session static collapse is not saved. Auto-hide uses actual Player health/dialogue/gameplay-menu guards (skill book owns pause). PC labels read current InputMap; mobile labels read actual mobile_controls.
- docs/validation/control-guide-2026-12-01/import.log: disposable editor/import succeeds. guide-rendered.log: CONTROL_GUIDE_RESULT21/21 FAILURES=0, engine exit0. Actual Player/HUD instantiated in tests/control_guide_check.tscn, isolated custom user directory ArcanaMeleeN124 on Godot4.7.2 Compatibility/ANGLE, Dummy audio. Checks initial expanded card, pointer-transparent body, PC movement/held attack/skill text, live remap P and restore, close/reopen via signals, static collapse across HUD recreation, hide/return for dialogue/pause/death; simulated mobile component with real textures/buttons/labels; card viewport bounds and no joystick/action-circle intersections in landscape/portrait. Does not claim physical button pressing from signal checks or physical-device acceptance.
- mobile-regression.log: MOBILE_MENTOR_RESULT33/33 FAILURES=0, engine exit0. Existing actual Player/mobile fixture verifies real viewport touch dispatch for moving while held attacking, release/cancel/pause/focus behavior, target aim and four CameraRig yaws. No mobile control routing/layout changed for N138.
- Inspected desktop.png and mobile-landscape.png (1440x900) and mobile-portrait.png (540x960): dark translucent rounded gold card/title, white/cyan aligned rows, below health and clear of joystick/action buttons, text contained. Gray controlled fixture background rather than campaign art. Startup 960x540 is overridden by test-user settings; portrait size is set by fixture.
- Known diagnostics: pre-existing BattleFX invalid UID path fallbacks and CheatMenu anchor warning; guide shutdown4 ObjectDB/1 resource and mobile8 ObjectDB/3 resources. Exact origins not audited/fixed. No GDScript/shader parse/compile/runtime exception. No production save/settings access, tracked cache hand-edit/discard, generator, external art, commit or push. Physical phone/Safari, natural campaign usability, full-game Web perf and independent owner/reviewer acceptance unverified.

- Final N138 git diff --check exit0; existing CRLF warnings only, output diff-check.log.

## N139 final implementation and verification — 2026-12-01
Implemented:
- Skeleton melee now warns for0.45s and commits its direction before a finite0.18s colliding lunge. At close range it also warns before swinging; sideways/back dodges can miss. Hurt no longer resets attack cooldown. One1.8s maximum retaliation opportunity after hurt resists ordinary stagger during warning/attack while still taking damage; attack completion clears it. Gold warning indicates retaliation, ordinary warning orange. Parry and existing elemental stun still apply; lethal retaliation damage enters death once and clears warning.
- Skeleton Mage and wizard/necromancer move away when close and move sideways between attacks, using world body/floor probes. Skeleton projectile aim is locked at cast start. Arcane casters alternate existing projectile with existing Dark Fairy warned ground spell, maximum2 simultaneous owned zones; death/unload clears zones.
- Wizard2 and Executioner gain warning/lunge at near approach distance; Executioner warning0.65s. Existing boss ordinary-hit armor, summon cap and half-health enrage preserved. Heavy skill recovery1.35x base creates a punish window.
- Dark Fairy phase1 avoids redundant active shields and teleports after close melee. Phase2 responds to close targets with explosion, replaces out-of-range explosion with spells, alternates spell-lane directions using a dedicated cast counter, and has1.25x base recovery after explosion. Zero-offset lane has a fallback direction. Existing intros/transformation/death/reward callbacks retained.
Included source/document files and purposes:
- scenes/enemies/enemy_tactics.gd: per-instance warning/lunge, safe spacing/body/floor checks, cancel and dead-target handling.
- scenes/enemies/enemy_tactics.gd.uid: Godot-generated identity copied from disposable import.
- scenes/enemies/skeleton/skeleton.gd: melee commitment/retaliation, hurt cooldown, ranged spacing/aim lock and freeze/dead/floor guards.
- scenes/enemies/arcane/arcane_enemy.gd: caster hazards/spacing, duelist/boss lunge, cooldown/recovery and cleanup integration.
- scenes/enemies/darkfairy/darkfairy.gd: adaptive boss decisions, alternating lanes and heavy recovery.
- tests/enemy_tactics_check.gd and tests/enemy_tactics_check.tscn: guarded actual-scene rendered physics/damage fixture.
- specs/001-integrate-basement-stage/tasks.md: N139 scope/criteria and final state.
- specs/001-integrate-basement-stage/validation.md: final evidence/diagnostics/limitations.
- specs/002-mobile-controls/validation.md: shared enemy-combat integration note.
- docs/project-changes-2026-11-14.txt: this cumulative implementation/evidence/file record.
Integration: existing PackedScenes automatically use new AI in configured rooms. No wave resource, spawn count, boss count, gate/chest/save schema, player damage/HP, slash/ice-shield asset or input change. Uses existing enemy/projectile/spell art and native warning mesh. User explicitly authorized implementation and boss extension; no Duy/teammate review or acceptance is asserted.

Verification:
Disposable project at %TEMP%/ArcanaMeleeN124 with custom user directory ArcanaMeleeN124; fixture-specific saves only. Godot4.7.2 Compatibility/native OpenGL3 on AMD Radeon760M. Requested960x540, actual screenshot1920x1080 from existing isolated-user settings.
- tactics-final-rendered-current.log:39/39, engine exit0. Actual Skeleton natural approach warning and finite locked-heading movement; pause, wall/floor probes, ordinary interruption/retaliation/parry, real Player HP hit/miss and lethal death; ranged retreat; caster delayed HP-safe warning/dodge/cap/cleanup; Executioner natural warning/armor/parry/enrage/heavy recovery; Dark Fairy decisions/three zones/alternating lanes/cleanup. Some boss choices/impact callbacks invoked directly; not a natural battle or campaign.
- melee-final-rendered.log:76/76, exit0, actual melee overlap/dedup/cancel, buffer/dash, aim eligibility and real viewport mouse regression.
- traits-sequential-rendered.log:29/29, exit0, actual selected-element effects including Skeleton true stun/pause/restore. Earlier final concurrent run traits-final-rendered.log28/29 failed held Fire refresh/DOT-count expectation on training dummy; first traits-rendered.log29/29 and isolated sequential29/29 pass. No Fire/DOT product code or test expectation changed. Timing sensitivity under concurrent rendered load is suspected, not proven; preserve failed evidence.
- waves-final-rendered.log:371 PASS, WAVE_FAILURES=0, exit0. Actual B1/B2/B3 entry/batches/bosses/death/gate/chest/save/restore/teardown. Only disposable fixture's custom-user guard adapted; repository wave fixture untouched.
- enemy-warning.png, caster-zone.png, boss-lanes.png visually inspected: visible ground warnings, existing caster blast and three readable boss zones; controlled plain environment. Screenshots establish presentation only.
Historical fixture diagnostics: first tactics run28/32 exposed horizontal-motion assertion counting floor settling, startup timing threshold and boss damage test running during fallback hurt. Follow-ups32/32 and34/34 passed. Added real melee test initially36/37 because queued wall collider still blocked line of sight until physics deletion; awaited its removal without weakening damage assertion. Final39/39 includes actual HP hit/miss. Static review also corrected lethal retaliation double-application before final run and separated spell counter from action index so natural spell choices rotate.
Known errors/limitations: existing vendor BattleFX invalid UID path fallback and CheatMenu anchor warnings. Console shutdown reports tactics3 ObjectDB/1resource, melee8/1, waves12/1, final sequential traits20/5; exact origins not investigated or claimed fixed. No final script parse/compile/runtime exception found. Natural campaign difficulty/fun, all terrain/enemy variants, real phones/Safari/full-game Web performance and independent owner acceptance remain unverified. Spacing uses local collision/floor probes, not a full tactical navigation planner. Existing wave mixes reused; no new room layout or coordinated squad director.
No production saves/settings access, tracked cache hand-edit/discard, map/library generators, new external assets, commit or push.

## N140–N145 final verification (2026-12-01)
Environment: disposable %TEMP%/ArcanaMeleeN124, separate custom user directory of same name; fixture-specific saves. Godot4.7.2 Compatibility/native OpenGL3, AMD760M. Requested960x540; screenshots1920x1080 from isolated user settings. User authorized all six changes; user clarification confirms planting as before/minigame at harvest. Lam/Bao/Duy/shared progression boundaries identified in tasks; no independent teammate approval or acceptance asserted.

### N140 — Plant and harvest
Implemented90s timestamp growth with age-based seed/sprout/growing/mature art, seed cost once and immediate control release. Three-round minigame runs only on mature harvest. One guaranteed produce,2 for three successes; close/resume, timeout, stale callbacks and atomic final crop-removal/produce save retained. Old version1 rounds are resumed at harvest, old timestamp-only crops grow by age. Merchant dialogue updated.
farm-final2-rendered.log:72/72, exit0. Actual Farm/Player/Timing UI: plant/early-harvest rejection, mature round/input, cancel/recreation/save progress, bonus exactly once, timeout guarantee, old timestamp/active-tending records, brewing, two viewport bounds and checkpoint conflict; existing cover/actual Player movement/enemy navigation checks also pass. Fixture advances planted_at by91s rather than naturally waiting90s. Harvest minigame screenshot inspected.

### N141 — Necromancer hurt volume
Separate radius0.75/height3.0 capsule centeredY1.5; movement shape untouched. changes-final3-rendered.log overall26/26, exit0, includes real HitArea contact at newly covered side/upper torso, outside miss and independent movement shape. Inspected necromancer-hurt.png has a cyan test-only capsule overlay. It is an inspection aid, not gameplay art. No natural combat/all-camera/all-animation acceptance claimed.

### N142 — Mua / Bán
Fixed subtabs above scrolling item list. Default Mua, exclusive content, selected state and tab-specific stale-handler guard; existing prices/equipped protection/one-stack-unit sale and backend checkpoint/save guards retained.
trade-rendered.log:34/34, exit0. Actual Garden NPC F/dialogue handoff, buy/sell subtab signals and contents, hidden-action rejection, scrolling fixed header, prices/stack/depletion/stale sale, saved balance+inventory, insufficient funds/checkpoint conflict, back/seed shop/brewing, bag and non-Garden exclusion. Inspected buy-tab.png and sell-tab.png.

### N143 — Gold only from sales
Removed Gold grant from common EXP award; source scan finds sole gold+= in sell_trade_item. Chest continues existing items/10EXP orbs, never converts EXP to money; initial50 and existing saved Gold unchanged, no retroactive removal.
changes-final3-rendered.log includes actual chest open/animation/burst/homing/persisted complete claims, mob EXP, duplicate/restore and sale income. economy-rendered.log:62 checks/0 failures, exit0, updated EXP-without-Gold expectations, all existing migration/price/stack/equipment/enchant/checkpoint/save guards and actual shared combat/UI checks. Only disposable custom-user guard adapted. No economy/save schema change.

### N144 — Faster projectile flight
Enemy projectile scale now1.4 times existing Stage scale; Skeleton/arcane already use it, Barrel impulse now uses it. Pelican begins downward at3*scale instead of rest. Player magic/outgoing offhand defaults14->19.6, return18->25.2, explicit offhand override18->25.2. Barrel/Pelican rigid bodies now use continuous collision detection; Skeleton already did.
New fixture confirms actual Skeleton launch9.8 without Stage reduction, faster moving hostile flight into melee and player flight defaults. All spell variants/low-FPS/long-range natural combat not separately verified. No damage/range tuning.

### N145 — Melee destroys hostile projectiles
WeaponAttack temporarily includes body layer32 and owns a body_entered callback only while the ordinary state is active. Projectile destroy_by_melee rejects consumed/reflected cases and calls existing synchronous consume/disarm before deferred removal. Existing skill and hurt-area contact paths retained.
New fixture26/26 includes natural unheld ordinary swing destroying a shot in active frames; isolated held-active-window real physics overlaps for all three hostile families; moving9.8-speed interception, reflected survival, inactive rejection, immediate disarm, duplicate idempotence and mask/callback cleanup. melee-rendered.log:76/76, exit0, real contact/dedup/re-entry/separate targets/cancel, callbacks, impact/buffer/dash and mouse/target eligibility regression. This is controlled physics evidence, not natural campaign difficulty or physical touch/browser acceptance.

Historical failures retained:
- changes-rendered.log used exact binary float equality for movement radius, expected a level from110EXP despite current120 threshold, then attempted input while Player physics was disabled and accessed missing active shape. Fixture now uses approximate radius, checks actual EXP advancement and re-enables Player processing; assertions verify natural input before collision. Failed run interrupted; no product behavior weakened.
- farm-final-rendered.log failed parsing an inferred type on dynamic farm.data; fixture annotation corrected to Dictionary. Earlier farm-rendered.log70/70 and final farm-final2-rendered.log72/72 pass.
- Initial whitespace check found retained trailing spaces on two changed Skill speed lines; removed. Final diff check recorded separately.
Diagnostics: existing vendor BattleFX UID fallbacks/CheatMenu anchor warning. Console shutdown: changes4 ObjectDB/1resource, farm6/1, trade4/1, economy4/1, melee30/3. Exact leak origins not audited/fixed. No final exercised script parse/compile/runtime exceptions; resource-in-use shutdown errors remain explicit.
Limitations: controlled fixtures rather than natural full campaign; growth clock changes/offline maturity keep old wall-clock behavior. Local spacing, all enemy/camera/terrain animations, all projectile variants/lowFPS tunneling, natural balance/fun, physical phones/Safari/full-game Web and independent reviewer acceptance remain unverified. Active melee destruction is not a general invulnerability window. No map/library generators, external assets, production saves/settings, source cache hand-edit/discard, commit or push. Incoming N139 changes and .godot/uid_cache.bin/new test UID preserved.

## N146 — Illustrated main menu background (2026-12-01)
User explicitly requests the chosen generated background in main menu. Implemented assets/ui/main_menu/day-night-tower.png and engine-generated .png.import, ui/main_menu.gd preload/centered aspect-preserving cover,28% dark tint, full-root vignette and label shadows. Existing procedural sky/towers/mist and system-clock day tint replaced; particles, menus, input and saved-progress logic retained. No shared gameplay or other-owner interface changed; no reviewer agreement claimed.
Verification: disposable %TEMP%/ArcanaMeleeN124, dedicated custom-user name ArcanaN83MenuArt; actual source menu and existing main_menu_check copied there. Source project never launched and production save/settings untouched. Existing layout-only fixture final42/42, headless exit0, five requested aspect ratios (logical sizes may differ due to existing stretch settings). Rendered Godot4.7.2 Compatibility/ANGLE D3D11 AMD Radeon780M preview6/6, process exited: exact1672x941 texture loaded; no-save focus; existing settings opens and closes; synthetic {} save makes New Game request confirmation; Back closes it. Signals emitted directly, not physical clicks. Inspected actual1280x720 landscape,540x960 portrait and confirmation PNGs. Asset SHA256 matches original. Fixture snapshot and exact logs/captures in docs/validation/menu-background-2026-12-01/.
Historical failures retained: import.log/import-console.log show initial swapped draw_texture_rect_region arguments (fixed before runtime). Initial preview-initial.log4/6: did not wait for settings close tween and expected confirmation without a save. Temporary fixture now waits0.5s and creates isolated {} save; product logic unchanged. Final preview has no script/runtime errors. Existing vendor BattleFX invalid UID text-path fallback and CheatMenu anchor warning remain. Initial editor import also reported2 ObjectDB leaks; final preview stderr has no leak report. Python alias unavailable during first edit attempt; PowerShell used successfully.
Limits: no physical devices, browser/full-game export, natural campaign or independent reviewer acceptance. Portrait uses centered crop, so tower can leave view; menu remains existing compact two-column composition. Existing footer hint/status crowding visible in screenshot remains outside background scope. Source tracked cache and pre-existing five import sidecars preserved. No generators, commit or push.

## N147 — Unified upper-right buff area (2026-12-01)
Implemented presentation-only ui/player_hud.gd: reparent ActiveStatusStrip into PotionHUD below potion badges, HFlowContainer rows/right alignment,10px status labels, bounded width and fixed right offsets. Existing potion icon/countdown/shield-meter source, skill status source/countdowns, parent skill-tree visibility and mouse-ignore retained. No gameplay, map/save or other-owner interfaces changed. Prior N146 changes/source cache/import sidecars preserved; no reviewer agreement.
Verification: Godot4.7.2 Compatibility/ANGLE D3D11 AMD780M, existing disposable %TEMP%/ArcanaMeleeN124 configured with dedicated ArcanaN83MenuArt custom user; source HUD and existing quick-item fixture copied in, production project/user data never launched. buffs.log32/32, rendered exit0. Actual Player/HUD, real apply_potion protection/strength; _apply_timed_buff(2,1,6), seeded ice_shield=1 with existing _track_hud_status API. Player physics/process disabled to hold fixture stable; countdown/expiry explicitly advance existing Player._process and potion tick APIs. Bounds/right-side/HP clearance/status-row clearance/all-label onscreen at1280x720,720x720,540x960,800x300; actual viewport may be project-stretched. Skill-tree visibility via HUD API, mouse-ignore fields, countdown changes and expired visibility checked. No physical click/device claim. buffs-0.png and buffs-2.png visually inspected: shared top-right corner, HP area clear. Four captured ratios retained. No natural combat, poisoned/healing badges under simultaneous maximum load, physical phones/Web or independent review claim.
quick-hud.log201/201, rendered exit0: unchanged existing tests/quick_item_hud_check.gd covers reference HUD bounds/scaling, Q item assignment/use/consumption, menus, pause/input guards and inventory interactions. Exact fixture snapshot and logs under docs/validation/unified-buffs-2026-12-01/.
Historical buffs-initial.log: initial layout failed bounds in all four sizes because manual width expanded right edge; fixed product offsets. Initial temporary fixture then called nonexistent _tick_hud_statuses; stopped only its process, corrected to actual _process API and used get_global_transform_with_canvas bounds helper; no product behavior weakened. Final32/32. Known existing BattleFX UID text fallback and CheatMenu anchor warnings; both final runs report3 ObjectDB/1resource shutdown diagnostics, exact origin uninvestigated. No final script parse/runtime errors. No generators, commit/push or reviewer acceptance.

## N148 — Generated UI preview set (2026-12-01)
Built-in imagegen, five calls with consistent prompt direction: original pixel-art-inspired fantasy RPG, dark plum stone, antique-gold bevels, amethyst accents, front view, no text/no watermark. Specific prompts: empty panel with title recess;4-state button sheet normal/hover/pressed/disabled;3-state tabs inactive/selected/hover; quiet16:9 stone background;4x3 icon grid inventory/book/swords/shield/potion/purse/settings/trophy/map/crafting/day-night/exit. Visually inspected all outputs, shown inline; prior request preferred chat display, no project resource integration performed. Designs require slicing/nine-patch/contrast/scale validation before use; generated uniform state dimensions are not proven.
Built-in outputs in C:/Users/BaoHo/.codex/generated_images/01a231b1-b956-73a0-b702-811a1bdde7ad/:
- exec-89f6b239-de31-44d5-a5cf-926649d449b8.png: panel.
- exec-c8b81387-5492-478e-9946-bf5975b39a37.png: buttons.
- exec-2cf732ae-6fda-4c26-849e-7454394af428.png: tabs.
- exec-d9b424a1-a3f6-4d2d-847a-1494af8320cd.png: background.
- exec-8666c0f8-01e7-4fee-a6ee-c8f0f2fd1595.png:12 icons.
No global menu reskin implementation, engine acceptance or reviewer agreement claimed.

## N149 — Apply Arcana image-backed menu theme (2026-12-01)
User explicitly authorizes applying N148 artwork. Shared presentation boundary: Bao UI, Garden merchant/brewing shell reused via shared InventoryMenu theme; no Lam/Duy/independent reviewer agreement claimed. Exact generated originals copied into assets/ui/arcana/source; SHA256 matches all5 originals (source-hashes.txt). tools/prepare_arcana_ui.gd performs deterministic crop/resize only, writes21 project-local PNG slices including a quiet body frame assembled from the existing panel lower body/border. No new image generation, map/library generator or runtime image processing. PNG import metadata and two new GDScript UID sidecars are Godot-generated.
Implementation: ui/arcana_theme.gd caches StyleBoxTexture/textures, nine-patch panel/button/tab mappings, focus edge overlay, active-gold-tab dark text, icons and input-transparent backgrounds. InventoryMenu adapts existing _skin names, uses dark detail/body frames and readable light detail text, bitmap equipment placeholders and header icon. Main menu removes flat button overrides in favor of bitmap states; existing tower background remains. Pause/settings reuse shared image skin and new backdrop; settings tab selection keeps native state. Garden only adds matching Mua/Ban icons/styles to existing tabs; all merchant/brewing panels/buttons inherit theme. Skill-book keeps authored opening/closing/page transitions, parchment and node art; uses new button/tab/Arcana-card skins and backdrop. Existing item/spell art, menu signals, save/economy/skill rules and N146/N147 work preserved.

### Verification
Disposable %TEMP%/ArcanaMeleeN124 configured custom-user ArcanaN83MenuArt, actual changed scripts/assets copied in. Source project not launched; production saves/settings not accessed. Godot4.7.2 Compatibility/ANGLE D3D11 AMD780M. Final isolated import has no parse/compile failure. Direct button signals/API plus existing input-event fixtures, not physical-device acceptance.
- main-layout.log42/42 headless layout after final theme.
- quick_item_hud_check.log201/201 rendered: existing HUD sizing/quick-use/equipment/inventory/input guards.
- garden_trade_check.log34/34 rendered: actual Garden merchant/dialogue, Mua/Ban switching, purchases/sales, list/scroll header, backend guards, save/persistence, seed shop/brewing and non-Garden exclusion.
- skill_tree_menu_check.log65/65 rendered with --pause-only: real book open/close, paused gameplay, ultimate/cinematic interactions and teardown. This intentionally omits unrelated regeneration-duration branch. Wrapper45s wait timed out while child kept running; final log confirms completion65/65 and process ended, not a failed test.
- arcana_art_gallery.log3/3 resource assertions plus actual rendered captures of main/settings/audio/inventory/consumables/skill-book at1280x720 and portrait540x960. Inspected main-menu, inventory, inventory-portrait, settings, settings-portrait, skill-book and trade-sell images. Nine-patch body refinement removes stretched button texture from detail column and header overlap in stat card. Final gallery log/files supersede initial gallery.log resource pass (initial screenshots overwritten with final renders).

### Existing fixture failures and baseline
inventory_check.log156/171,15 failures. Reran identical isolated fixture with ui/inventory_menu.gd restored from pre-art HEAD (temporary copy only), inventory-baseline.log also156/171; all15 failing labels identical. Examples: obsolete SP/enchant expectations, catalog count, expected TRANG BI badge versus current DANG DUNG, old cheat key, current EXP amount. Full list in baseline-comparison.txt. No product changes made to force old expectations to pass.
settings_menu_check.log41/53,12 failures. Initial unmodified fixture looked for ContentScroll directly under _body despite current intermediate frame; it raised a null assignment and hung. Stopped only its launched wrapper/child; corrected the lookup to existing PauseMenu._scroll only in disposable test copy, preserving assertions. Repeated with original HEAD inventory/pause/skill-tree UI scripts in the same isolated setup; settings-baseline.log also41/53 with all12 failing labels identical (binding display/cancel/confirmation/display/write-failure/pause expectations). baseline-comparison.txt establishes equal failing labels, not proof these existing behaviors are correct. Source test files were not edited. Both broad suites remain failing; no full acceptance claim.

### Diagnostics and limits
Existing vendor BattleFX UID text-path fallback, CheatMenu anchor and isolated legacy basement controller warnings remain. Final rendered runs report ObjectDB/resource-in-use shutdown diagnostics; exact origins not investigated. Initial editor import2 ObjectDB; gallery3/1, final gallery3/1, inventory5/1, settings3/1, trade and skill logs retain their exact counts. No new final parse/compile/runtime exception found; resource-in-use shutdown errors remain explicit.
Portrait keeps pre-existing multi-column inventory/compact centered settings, not a new mobile layout; tiny controls need physical-device usability review. Main footer crowding remains pre-existing. Full-game export/Web/physical devices, natural campaign and independent owner review not tested. Existing15 inventory/12 settings failures remain open. No generators of map/library resources, source cache hand-edit/discard, commit or push. Incoming .godot/uid_cache.bin and harvest evidence sidecars preserved; any editor-generated imports remain recorded rather than cleaned.

## N150 — Screenshot-reported menu/loading corrections (2026-12-01)
Owner Bao/UI, user's3 screenshots authorize5 specific visual fixes. Source scope only ui/main_menu.gd, ui/arcana_theme.gd and ui/scene_loading.gd; no image regeneration, gameplay/input bindings/save semantics/threaded loading/pause-state-machine changes. Prior N146-N149, dirty cache and Traveler.png preserved. No teammate agreement/reviewer acceptance asserted.

### Main menu text and frame
Outer main/confirmation frames use existing quiet body bitmap; main heading is a real framed row sampling the existing authored header region. Save summary/date and status moved inside same VBox so they cannot overlap footer. Main button labels no longer acquire leading spaces/arrow prefixes, hover x-offset tween or press scaling. Appropriate existing pointer/focus border and UI audio retained. Rendered geometry checks at requested1920x1080,960x540,720x720,540x960 (logical sizes follow existing project stretch): all primary buttons/save/status inside panel, main header centered, save/status/footer clear. Main-save/no-save and portrait images inspected. Existing main layout-only fixture42/42, headless exit0, five logical aspect-ratio requests including tiny confirmation sizes.

### Continue visibility
Removed legacy brown font overrides and set image-button font_focus_color explicitly to light text; tab focus color also follows its selected/inactive contrast. Real GameManager.save_game in isolated fixture creates B2 checkpoint, enables Continue and focuses it; luminance and stable unpadded text checked. No-save Continue disabled and New Game initially focused. Inspected both captures. The original N149 gallery primarily showed no-save, which did not exercise the dark focused-Continue override; this task adds that state explicitly.

### Element orbit
Four quarter-turn phases, equal112x72 ellipse, center derived each frame from actual floating portrait position/size. TextureRect pivot_offset at each icon center; bounded small tilt no longer rotates around top-left. Across7 elapsed samples0..17s, all4 actual transformed icon centers remain on the ellipse and opposite pairs sum to zero. This is controlled frame sampling, not subjective player acceptance.

### Border-only Back selection
Confirmation Back uses normal purple bitmap button rather than selected gold tab. Focus overlay draw_center=false; light focused text. Direct button signal closes modal and preserves isolated checkpoint save. Loading error Back uses same image-button states. Inspected confirmation-focused.png/loading-error.png.

### Loading text alignment and lifecycle
Quiet body card with its own framed heading layout row, centered vertically/horizontally; destination/status left-align to same column, destination wraps, portrait shrinks/centers vertically, percent label centered in its row. Geometry checked3 sizes, progress held23% only for deterministic presentation captures. Then used actual loader.start with simple disposable destination PackedScene: immediately covers previous real menu, completes real scene swap and restores pause. Valid SVG deliberately supplied as invalid PackedScene triggers actual failure path; focused Back returns and clears cover/pause; actual retry loads res://ui/main_menu.tscn. No production loading logic edited. Expected warning Scene loading failed:res://icon.svg is fixture evidence, not unexplained runtime error.

Verification: menu-alignment-2026-12-01/rendered.log78/78, process finished; layout.log42/42. Godot4.7.2 Compatibility/ANGLE D3D11 AMD Radeon780M, disposable %TEMP%/ArcanaMeleeN124, dedicated custom-user ArcanaN83MenuArt and fixture-only save. Source project/prod user data never launched. Temporary fixture persists outside replaced current_scene; source test files untouched. Exact fixture/destination snapshots retained as.txt. No final script parse/compile/runtime exception or shutdown leak diagnostic in focused rendered stderr; existing vendor BattleFX UID fallback/CheatMenu anchor warnings remain. Prior unrelated N149 inventory/settings baseline failures remain unresolved and were not reclassified. Physical devices/Web/full campaign, all languages and independent reviewer acceptance unverified. No map/library generators, source cache hand-edit/discard, commit or push.

## N151 — Nearest auto aim, eight slash directions and enemy pressure (2026-12-02)

### Normal attacks and eight directions
Implemented continuous X/Z facing at strike start: nearest eligible enemy takes priority over mouse/facing/movement. Existing manual mobile attack-stick drag remains explicit directional aim. Eligibility still excludes dead, hidden, disabled, out-of-range, other-floor and world-occluded targets. Normal hitbox width/depth and forward offset scale1.5x after weapon/enchant modifiers; existing ground slash follows the real shape. Auto aim radius also follows increased reach. Direction is committed within a strike and reacquired on the next strike.
Final rendered actual Player/Enemy fixture `n151-combat-final.log`:64/64. Eight compass directions each select an initially opposite-facing target, update the existing body animation, use enlarged dimensions and deal actual physics damage at2.9m. Nearest-behind beats farther-in-front; moving targets reacquire next strike, committed swing stays stable. A reproduced animation bug in non-CameraRig views was fixed by deriving fallback body facing from the committed world vector rather than deferred cardinal state. Fox sheet has only four body drawings: no new diagonal body artwork is claimed. Weapons/slash/hit volume support continuous angles, including all eight directions.

### Tap and held skills
Tap commits nearest eligible enemy within12m; existing0.3s hold enters manual camera aim. Auto mode bypasses the old third-person camera-forward correction, allowing targets behind Player. Skill state faces the committed aim. Focused rendered64/64 includes tap/release commitment, manual hold threshold, hidden/floor/range selection, and actual auto-aimed thrown weapon damage behind Player with matching body facing. Not every individual active/ultimate variant was replayed.

### Aggressive enemies and red offscreen arrows
Detection-based enemies duplicate their own shape before expanding sphere/capsule radius or box X/Z1.75x; movement1.1x, attack/initial cooldown0.8x. Stage modifiers still apply. Unrelated body-enter/exit events cannot steal/clear Player target. DarkFairy engagement18m, cooldown1.1s. Actual warrior detects/pursues from13m;15.75m sphere,4.4m/s and0.4s interval verified; a fresh scene still has authored9m shape.
Enemy HUD adapter reuses chest edge projection/clamping in red with an exclamation marker. Live same-floor enemies only; practice target excluded. Marker hides onscreen and on death/disabled/hidden; removes stale targets. Pause/dialogue hide the adapter. Stage's duplicate fallback HUD is suppressed for markers, leaving Player HUD ownership. Focused and actual-B1 fixtures cover onscreen/offscreen/opposite edge/death cleanup, color/bounds/gold chest defaults and single active manager. No clustering of same-bearing markers is implemented.

### Regression evidence
Godot4.7.2 Compatibility, native OpenGL3/AMD Radeon760M. Disposable `%TEMP%/ArcanaMeleeN124`; all successful tests explicitly use custom user directory `ArcanaAccessibleN151` and fixture save paths. Source project was never launched by this task. Existing fixture copies changed only their isolation guard to this user name; original regression sources unchanged.
- `n151-melee.log`: rendered76/76, including real cursor fallback without a target, contact dedup/re-entry/cancel, combo/hold/dash and eligibility.
- `n151-mobile.log`: headless actual Player/touch adapter33/33, two-finger move/attack, auto/manual drag, cancellation/cleanup. Physical device/browser acceptance not claimed.
- `n151-tactics.log`: headless39 assertions,0 failures, warnings/lunges/ranged/boss behavior.
- `n151-range.log`: rendered147/147, all five weapon families/four facings, enchant, real shape/visual corners and cleanup.
- `n151-n152-waves.log`: headless371 PASS, WAVE_FAILURES=0, actual three basement scenes, finite batches/spacing/deaths/gates/rewards/teardown.
- `n151-n152-import-final.log`: isolated final editor import exits0, no final new script parse/compile error. Source cache not edited by hand.

Historical evidence retained: first disposable headless launch aborted on isolation guard because source config lacked custom-user keys (replacement did not insert missing keys); no fixture reset/assertions ran. Explicit custom-user keys were inserted before successful runs. Autoload startup of the aborted launch may have read default-user settings; no fixture operation wrote production saves/settings, and zero startup-side IO is not asserted. `n151-focused-headless2.log` preserves54/62 with eight real stale-facing failures, subsequently reproduced/rendered and corrected; final64/64 supersedes it. Console reports existing shutdown resource-in-use errors (1resource focused/melee/mobile/range,3tactics) and ObjectDB warnings; origins not audited. Vendor BattleFX UID fallback and CheatMenu anchor warnings persist. Natural campaign/balance, physical phones/Safari/full-game Web export, all skill variants and independent owner/reviewer acceptance remain unverified.

## N152 — Opening-room boards, practice route and 3D dummy (2026-12-02)

### Arrival and objective clarity
Scene-local optional world boards replace vague guidance: first board near spawn progresses real dummy hit -> real dash -> open skill book -> green exit route. Existing reference card starts collapsed behind its ? button in this scene. Board hints read current InputMap/mobile button labels and current available SP. Skill/room survival board explains auto/manual cast, EXP/SP; exit board explains rooms/gates/rewards/rage. Gold floor chevrons lead to practice, green to exit; pulsing ring marks the current destination. Boards face camera and hide during dialogue/death/pause or when far away. Opening story lines now point to the board/route. No modal, forced movement, mandatory steps, reward or save schema addition. Optional steps are session-local; existing cleared Room2 flag skips basic practice on progressed arrival.

### Room composition and thin barrel
B1-only TrainingDummy override hides inherited sprite and uses existing KayKit 3D barrel plus layered circular bullseye. Its1000HP, damage callbacks and zero EXP remain. Other barrels/enemies unchanged. Existing table/chair and two storage prop clusters fill the practice room, with real collision/path_blockers. Existing spawn/checkpoint, main gate, room IDs, waves and generators retained. Boards/chevrons/posts have no blocking collision.

### Actual B1 validation
`n152-opening-complete.log`: rendered22/22 with actual basement_1.tscn, Player, CameraRig, dummy and skill book. Welcome board visible/projected inside spawn camera; three boards and volumetric model; four props have colliders/path membership. Actual Player walks spawn->practice, auto melee deals real damage and changes board; actual dash advances; real book open/pause is observed, close restores control. Player then physically walks from practice through the open exit, proving no new prop obstruction along that route. Optional tutorial never closes gate. Pause/resume/dialogue, stable node count, single active enemy marker manager, progressed arrival and teardown covered. Book.set_open API used directly; not a physical button/device usability test. Existing story flags were seeded to bypass cinematics for controlled checks; revised practice dialogue's natural presentation was not replayed. Screenshots arrival/practice/exit inspected; final visual correction moved target layers in front of barrel and added wooden board supports. `n152-opening-rendered.log` retains first fixture's20 passing checks followed by invalid test-only unlocked_doors access; corrected to existing flags before final22/22.
No natural new-player campaign/phone/Safari or independent owner review. All successful runs use isolated fixture saves. Source .godot/uid_cache.bin unexpectedly changed during work; this task never launched source Godot, hand-edited/discarded cache or inferred its exact external cause. Preserved for review. No generators, external asset download, commit or push.

Evidence folder: `docs/validation/accessible-combat-opening-2026-12-02/`. Images show controlled fixtures, not a natural campaign playthrough. Final `git diff --check` result recorded in cumulative log.

## N153 — Proximity visibility (2026-12-02)
User explicitly asks information to appear when approaching and disappear when leaving. Implemented5m horizontal reveal, beyond6m hide, stable5–6m hysteresis band and re-entry. N153 actual B1 rendered28/28 in n153-proximity-final.log, including original real hit/dash/book/physical exit path. Source records appear in tasks before implementation. N154 below supersedes physical sign presentation, preserving these proximity semantics.

## N154 — One complete information box, without legs (2026-12-02)
User then explicitly removes wooden sign legs and asks for one box containing complete player information. Final adapter creates one plain gold-bordered dark world-space box with no posts/physical sign trim, reuses it at the nearest of three guidance locations and retains5m reveal/6m hide. Same box includes current optional practice objective, movement/jump, held ordinary attack/nearest auto aim/eight directions, tap-vs-held spell aim, actual active-slot bindings, dash/parry, rage ultimate, skill-book/SP/HP, EXP/SP, inventory/quick item, interact/checkpoint/carry/weapon throw/pause, room clearing/chest/Arcana/Garden trading and next green route. Labels derive actual InputMap/mobile controls; current SP is dynamic. No new input capture, gate, reward, save field or NPC mechanics. First point adjusted near spawn. This supersedes N152's three physical boards and later wooden-support screenshots.
Final n154-information-box-final.log: rendered31/31 with actual B1/Player/CameraRig/skill book. One box at three anchors; full key-topic text; same instance reused; near/5.5m band/6.2m far/re-entry; welcome camera projection; actual walk->hit->dash->book pause->physical exit, hide/resume/dialogue and progressed arrival. Updated info-box-arrival/practice/exit screenshots inspected, no wooden legs and all text inside frame. Prior N15222/22 and N15328/28 remain historical controlled evidence, not current independent sign-off. Physical phones/Safari/Web/natural new-player usability and all language/remap-width combinations remain unverified; dense guide text can occupy a substantial part of the nearby view. Existing known shutdown resource warning remains. No new combat changes after N151 regressions.

Ledger integrity follow-up: a late in-place PowerShell rewrite of the5.4MB cumulative text stalled; stopped that exact writer. Partial file was a prefix of HEAD. Baseline was clean before this task. Restored all original HEAD bytes using atomic temp+replace, then re-appended current task states and full implementation manifest. Verified final file starts with every baseline byte. Existing source/task/validation/evidence remained intact; no prior cumulative entry or unrelated change removed. Future final addenda here use append-only writes. This corrects any earlier inference about cache provenance: source .godot/uid_cache.bin origin remains unknown, preserved and not hand-edited/discarded. No production project launch, generators, commit/push or owner/reviewer acceptance.


## N155 — Distinct welcome/dummy placement and short core text (2026-12-02)
Latest user correction supersedes N154 dense guide. Welcome anchor remains near spawn at(15,3.7,10.5); combat anchor is derived from actual dummy position plus3.6m UP, matching its X/Z exactly; exit has its own anchor. One visible reused card selects nearest location, with distinct titles BẮT ĐẦU HÀNH TRÌNH / TẬP CHIẾN ĐẤU / LỐI ĐI TIẾP and contextual body. At most6 lines including current objective. Welcome: move/jump, held auto attack, dodge/parry/spell, book/interact, gold/green route. Dummy: auto8-way attack, tap-vs-held spell aim, dodge/parry/ultimate, SP learning and safe optional practice. Exit: corridor, room clear/chest/Arcana, item/checkpoint/bag/pause. Actual InputMap/mobile labels preserved; welcome movement uses primary bindings only. No legs, modal, input remap, rewards/save or gate changes.5m reveal/6m hide retained.
Final actual B1 rendered n155-concise-context-final.log33/33: exact dummy X/Z/height anchor, distinct combat title/body and <=6-line text, arrival/proximity/reuse/hysteresis/re-entry, actual Player spawn->practice->exit walk, real auto hit/dash/book pause, dialogue, progressed arrival and teardown. First render revealed practice health bar/label overlapping card text: this B1 adapter disables/hides practice-only health overlay and hides dummy label only while combat card is shown; HP/combat callbacks unchanged, all other enemy health bars untouched. Rerun33/33 and welcome/dummy screenshots inspected with clear text. Final images concise-welcome/dummy/exit.png supersede earlier physical/dense guide visuals. Earlier N151 combat/regression results remain current; no further combat edits. Physical phones/Safari/Web, all remaps/languages, natural onboarding/balance and independent owner review remain unverified. Existing shutdown1resource-in-use diagnostic persists; no final new script exception. No commit/push.

N155 final concurrent-work note: after final checks, previously-clean paths appeared modified without this task writing them: .godot/scene_groups_cache.cfg; levels/level_1/basement_2.tscn; levels/level_1/castle.tscn; scenes/enemies/arcane/executioner_summon.tscn; scenes/enemies/arcane/necromancer.tscn; scenes/enemies/arcane/undead_executioner.tscn. Existing .godot/uid_cache.bin remains modified. Preserved all of them; no revert or cache hand-edit. Inspected diff includes editor UID/unique_id/property serialization/default omission and resource reordering; exact external origin/complete behavioral equivalence not asserted. Excluded from authored file manifest/acceptance. Earlier wave/tactics regression evidence predates these concurrent scene revisions and is not verification of those revisions. Current focused B1/guide source changes passed33/33 in the disposable copy. No commit/push.


## N156 — Another50% normal melee reach
Current NORMAL_MELEE_RANGE_SCALE1.5->2.25, exactly1.5x current width/depth/forward offset after existing weapon/enchant multipliers; auto-acquisition clamp3.75..8.25 follows increased reach. Existing ground slash inherits actual shape; no art/damage/timing change. Updated actual Player combat fixture places each compass target4m away (previous2.9m) and asserts real damage,2.25x shape dimensions, auto-facing/animation, committed strike/reacquisition, skill tap/hold/actual throw, eligibility and marker lifecycle: rendered64/64 in n156-combat-rendered.log. Contact beyond previous3.25m sword+dummy envelope observed in eight directions.

## N156 — Whole authored combat-room awareness
EnemyCharacter binds nearest ancestor BasementRoom only when it has authored BoxShape Trigger/CollisionShape3D. Every0.15s game time, visible living enemies acquire live Player within that trigger's transformed bounds, including body-edge0.8m and jump-height1.5m tolerance. In-room local-detector exit retains target; outside-room entry callbacks cannot acquire it; room exit/other floor clears target. Existing navigation/attack LOS still decides how enemies approach/strike. Non-room/custom non-Box encounters retain previous detection/leash behavior. DarkFairy uses the same room predicate when bound, otherwise keeps prior18m fallback. Spawn/gate/wave scripts/scenes, HP/damage/intro/stun/cooldown unchanged by this group.
Rendered actual B1 Room2 fixture n156-room-rendered.log15/15: real warrior and mage at authored spawn markers Point4/Point2, player at Point1 (opposite-corner distance25.61m, outside15.75m sphere); target acquisition and walk states, real physics distance closure, actual local detector entry/exit without losing room target, pause freezes awareness, corridor/different-floor exclusion/re-entry and late-exit retention. Actual DarkFairy instantiated under the same authored room for a controlled predicate check: >18m target accepted in-room, rejected outside/other floor. Its physics/cinematic deliberately disabled for this check; this is not an authored B1 roster change/natural boss playthrough. Wave scheduler was held completed in this focused fixture; separate real-wave regression below covers scheduling.
Historical n156-room-initial.log14/15 retained: first fixture incorrectly assumed room center(64,50) and placed warrior at(75,59), beyond actual trigger south edgez56. Awareness assertions passed but physics chase hit geometry. Corrected fixture to existing authored Point1/Point4/Point2 markers, kept product navigation unchanged; final15/15 supersedes. No acceptance criterion weakened.

## N156 — Half-size red enemy indicators
Reusable marker_scale defaults1.0 for gold chest; manager sets red enemy markers0.5. Whole draw (frame/icon/exclamation/arrow/outline) scales around existing edge anchor; projection/on-screen rules/margins unchanged. Focused rendered64/64 asserts red half scale and gold default1.0; red screenshot inspected. No chest loot/range/icon behavior change or imported art edit.

## N156 — Regression and scope limits
Disposable %TEMP%/ArcanaMeleeN124, explicit custom user dir ArcanaRoomAggroN156 set before first import/run; dedicated fixture save paths. Godot4.7.2 Compatibility/OpenGL3 AMD760M. Source project never launched by this task; original regression fixtures unchanged, copy-only isolation guards adapted. Source snapshot includes incoming concurrent B2/Castle/arcane scene reserializations from previous task; preserved all incoming dirty files/caches. Results: rendered melee76/76, ground slash147/147 over five weapons/four facings/enchant/cancel; headless actual touch+Player33/33, tactics39/0fail, actual three-basement waves371PASS/WAVE_FAILURES=0. Final exercised source has no new script parse/compile/runtime exception. Known vendor BattleFX UID fallback, CheatMenu anchor and shutdown ObjectDB/resources-in-use diagnostics persist (1resource most runs,5mobile); leak origins not audited/fixed. Import exits0, engine-generated UID sidecar copied for new room fixture.
Controlled evidence is not full natural campaign/balance or all platform acceptance. Whole-room awareness covers BasementRoom Box triggers; Castle/non-room scenes retain local detection/leashes. Authored DarkFairy room combat patterns and all room-edge/jump variants not separately naturally replayed. Physical phones/Safari/Web/readability and independent owner review unverified. Larger melee also enlarges existing hostile-projectile interception volume; no damage/HP/speed/cooldown tuning beyond prior group. No map/library generators, cache hand-edit/discard, external assets, commit or push. All exact file purposes/results/unfinished scope in cumulative ledger.


## N157 — Trim non-gameplay Web package (2026-12-02)
Implemented Web preset exclusions and reusable PCK audit; no source asset deletion or gameplay/input/map/save changes. Current user directly authorizes removing non-gameplay package content. Other platform presets unchanged. Generated output is excluded from Web, ignored by Git and protected by exported/.gdignore. Incoming dirty source/cache work and deleted basement_full.tscn preserved; no original project launch, source cache hand-edit, generators, commit/push or independent reviewer agreement.

Measured baseline D:/Gametest/mobi/index.pck227738132bytes/5753entries -> delivered exported/web-gameplay-2026-12-02/index.pck100171484bytes/4327entries:127566648bytes saved (56.0146%). Removed docs/validation payload99699049bytes, vendor pixelfx authoring source, test/tool/spec resources, unused Ravenmore preview/256/512 variants, unused waterfall/river/footstep/torch audio. Chopping/mining axe sound, all referenced maps/mesh libraries, dynamic icon/VFX/JSON/dialogue resources preserved. Baseline comparison finds1426removed entries and zero unexpected gameplay sources or still-packed excluded paths. Static603literal reference audit reports six already-absent paths: one save-system comment example, legacy checkpoint aliases/FIRST_STAGE, unused basement_b3 exit and old floor-exit default. These are not removed by N157; no broad legacy cleanup attempted.

Fresh isolated Godot4.7.2 Web export exit0. Shipped pack full game tested in fresh loopback Edge/Chromium Android844x390 emulation: browser-originated tap on Choi moi enters real B1, Player/mobile joystick visible; before/after screenshots inspected. Zero JS pageerrors and zero console errors; requestFullscreen user-gesture warning remains. This establishes local exported menu touch in emulation, not the user's hosted itch build or a physical phone. Historical browser tests initially used an incorrect #status hidden expectation; Godot removes that DOM element. Corrected and final smoke succeeds. Direct-scene browser CLI tests were stopped after stock template explicitly rejected scene path overrides; associated timeout/error screenshots are harness failures, not map validation.

To verify remaining maps without unsupported Web overrides, exported temporary QA PCK with isolated user-dir config and18-check fixture. Both exports exit0; final native headless execution from an empty physical directory passes18/18: load all5current maps (B1/B2/B3/Castle/Garden), main menu/touch scene, actual joystick images, item icon, axe/spell audio, venom-zone/orb resource, VFX JSON and real dialogue; test-script absence. Native load is not rendered campaign/transition acceptance. QA-vs-shipped source+size+MD5 signature comparison retains every shipped gameplay payload; only project.binary and generated UID/global-class caches differ, plus4fixture entries.

Delivered ZIP exported/Tower-of-Arcana-web-gameplay-2026-12-02.zip89856976bytes (~89.9MB), nine Web files at ZIP root including index.html. SHA25648da86abc437010edf0b1a17451979ab9057e5a3881dedf5b9eb8184a0bdbca7. Final exported/* exclusion added after measurement; snapshot/output were separate and no exported entries existed in either measured PCK, so this additional future-output guard does not remove any measured gameplay content.

Known diagnostics/limits: release export shutdown2DummyTexture RID/55ObjectDB/2resources-in-use warnings; QA export2ObjectDB warning; native QA existing CheatMenu anchor warning. No parse/resource-load failure in final exercised checks. Physical phones/Safari/itch iframe/fullscreen, natural full campaign/performance and independent owner/reviewer acceptance remain unverified. Package trimming is not a confirmed fix for the reported hosted menu bug. No upload/publish performed. Node syntax and git diff --check pass; full file purposes in docs/validation/web-pack-trim-2026-12-02/manifest.json and cumulative record.


### N157 follow-up final observed/implemented state (2026-12-02)
Initial report confirmed233MB current mobi PCK (232969360bytes) and source/live Export Resources exclude field empty. Earlier100MB build remained in a separate exported/ directory, so earlier task delivery did not establish the user's default mobi output was reduced. Exact writer/reset actor is unknown. Restored Web filter in source and added7source .gdignore guards to docs, pixelfx authoring source, unused Ravenmore256/512 folders and unused river/waterfall/footstep/torch audio; source assets retained. All-platform Godot scanning of these non-gameplay folders changes; other export preset options and gameplay/map/input/save interfaces unchanged. Tests/tools are not ignored by .gdignore.

Computer-use helper inspected the empty live Export field but input/focus on owned modal was unreliable; text insertion was not visibly successful. A PCK/ZIP save dialog was opened unintentionally and no export action submitted by the task. Do not claim live editor close/reopen persistence. Source restoration/guards completed before interrupted shell attempt; no followup-snapshot-path.txt or followup-export.log exists, so that attempted fresh rebuild is NOT claimed completed. No task-owned replacement or backup of external mobi artifacts was recorded.

After interruption, read-only inspection observed external mobi output already updated (writer unknown): D:/Gametest/mobi/index.pck100171484bytes/4327entries, SHA25610ccada4ce0ae6a3b439696532443feaa645705d8a20025038d25461f2322cfb; D:/Gametest/mobi/index.zip89336191bytes (~89.3MB). ZIP contains exactly9Web files at root; packed PCK SHA matches external file and index.html advertises100171484-byte PCK/39514754-byte WASM. Current-vs-prior inventory has no missing source identities; compiled scene/global-cache/UID payload signatures differ, so these are not asserted byte-identical builds. No gameplay resource was deliberately modified by this follow-up.

Actual current mobi files served only loopback and tested in fresh Android844x390 Chromium context: NewGame touch reaches actual B1, Player/mobile joystick; screenshot inspected. Browser exit0, no page errors; fullscreen user-gesture warning persists. Native five-map18/18 evidence remains scoped to earlier QA PCK; it is not represented as new acceptance of every current compiled payload. Node syntax/diff check pass. Source Web filter still nonempty at final observation. Physical phone/Safari/itch hosting, natural campaign/performance, independent review, live editor preset persistence and fresh export with only source guards (blank preset) remain unverified. No original project launch by shell, source cache hand-edit/generator, upload, commit/push or teammate sign-off. Existing source editor/concurrent changes preserved.

## N158 — Basement visual trial (2026-12-02)
Opt-in presentation experiment, not normal campaign rollout. Complete tools/run_visual_trial.ps1 -Capture on a fresh disposable copy exited0; unique custom user directory configured before startup. Actual Godot4.7.2 Compatibility/ANGLE D3D11 AMD780M rendered fixture21/21 PASS. Original/trial resource references and original ambient energy, unchanged authored floor cells/collision shape resources+transforms, real floor/airborne/missing-ground shadow, actual health change, pressed/cooldown presentation, three repeated A/B restorations, actual F6 input routing, native844x390/540x960 HUD bounds, real movement and jump/landing exercised. Final log no script/parse/runtime exception. Same grounded player/camera composition and paused pose captured before/after; paired and two screen-ratio images visually inspected. Portrait retains native scale; no responsive/mobile redesign claim.
Candidate implements muted cool stone, copied blue-violet environment, warm Room2 lights/two unshadowed fills, local player tint/contact shadow, purple/gold HUD and smaller encounter heading only in the preview instance. Existing HUD/menu/mobile hit areas, map/mesh resources, source gameplay/camera/collision, slash/ice shield and production entrypoint unchanged. Private HUD fields intentionally used only by experimental adapter. Source .godot cache only read for copying; tracked .godot/uid_cache.bin later changed while original editor was open, actor unproven, left intact. Three new script UID sidecars copied from engine-generated isolated import, not invented.
Known historical errors: initial cacheless UID autoload failure/import exit1; stopped editor import attempts; hidden-window/root-scene fixture issue; initial13/16 due float/cooldown/landing observation expectations; expanded fixture viewport type inference; intermediate low capture pose. Corrected in snapshot launcher/preview/fixture, final21/21. Existing vendor BattleFX UID fallbacks, CheatMenu anchor and repeated-state warnings remain. No source fixes claimed for those diagnostics.
Physical phone/touch/Web/Safari/exported release, all terrain/full traversal, natural campaign/balance/performance and independent owners/reviewer acceptance NOT RUN. Existing201-check HUD regression not rerun because no production HUD source change; focused actual-scene adapter checks performed. No map/library generators, source cache hand-edit/discard, external image/assets, commit/push. Evidence and exact manifest: docs/validation/visual-trial-2026-12-02/; temporary paths in trial-paths.json. Task record and cumulative ledger synchronized.

## N159 — Three floor appearance/layout proposals (2026-12-02)
User explicitly selects only appearance/layout, not new route/reward/random-run rules. Actual B1/B2/B3 private instances replace Decor before readiness with5hand-authored .tscn resources (two room clusters, three floor overlays). Three distinct palettes and static visual landmarks;7rooms total. Production authored maps/mesh libraries/room IDs/cells/anchors/waves/combat/save/entrypoint untouched. Native DecorProp collision/path-blockers retained; private footprint markers cover large props. Local tour uses cleared flags/invincibility/story/reward/indicator suppression and removes its restored chests, so it is not natural campaign acceptance.
Final actual Godot4.7.2 Compatibility/ANGLE D3D11 AMD780M gallery38/38 PASS, no final script/parse/runtime errors. Verifies cell/transform/resource preservation, full-floor lighting/shadows, player-width capsule main-lane sweeps in7rooms, adapted native graph routes to all authored markers/gates, real movement in representative aisle per floor, landscapeHUD and actualF1/F2/F3/F6 reload/singlePlayer checks.6paired images inspected. Native graph connectivity does not prove every path segment physical clearance. N15821/21 actual rendered regression passes after common adapter parameterization; screenshots not copied as new N159 art evidence.
Important pre-existing source issue: B2/B3 original finder0points logged before adaptation. Same MVP uppercaseFloor_ library, but default lowercase prefixes; B1 already allows Floor_. Only both gallery modes append Floor_ and reset their private cache. This is NOT a production pathfinder/map/enemy fix or owner agreement. Initial story/finder fixture error corrected; historical36/38 and detailed missing-route logs retained. Final tests ran directly from same fresh launcher-created snapshot after fixes; complete final fresh launcher-Capture exit0 not claimed. Source hashes match tested snapshot at handoff.
Known vendorUID/anchor/repeated-state warnings remain. Physical phone/touch/Web/export, all terrain/corners/full traversal/balance/performance, production map rollout/Lam-Quan review and independent owners/reviewer acceptance unverified. Incoming N158 work and tracked UID cache retained intact; no generators/cache hand-edit/discard/commit/push. User later asks day/night suggestions; no cycle gameplay implemented by this group. Full file purposes/evidence in docs/validation/floor-diversity-2026-12-02/README.md and manifest.json plus cumulative ledger.


## N160 — Main gameplay/live five-minute cycle (2026-12-02)
Implemented under user-confirmed all required authority, not independent named-peer acceptance. Accepted150sday+150snight active-time clock supersedes2room scheduling. Common natural material/light palette, no per-floor filter. All source remains uncommitted.
Godot4.7.2 Compatibility/ANGLE D3D11 AMD780M, disposable project and distinct custom user directory:
- gameplay-preserved-final.log:61/61 PASS exit0.150/300boundaries, large-delta wrap/malformed migration, actual frame clock, pause/talk/real inventory freeze+resume, save/load/checkpoint world time, Knight/Mage/heavy/no heal/slow preservation, active room/later-wave lock while live world phase/light change, unique persisted night herb/pickup/reload, actual Garden rest/sale/atomic brew. All3native maps positive A*, main-lane capsule sweeps across7rooms, real Player aisle motion, shared lighting.
- main-entry-final.log:4/4 PASS exit0. Actual main_menu.tscn NewGame button/native loading into actual B1, integrated Decor, cycle badge, uncleared real encounters. No gallery clear-state bootstrap. Screenshot includes real opening dialogue.
- layout-combat-initial.log:10/10 PASS exit0 (first focused run, not failed history). Actual B2 warrior detours shelves, distance20.51->2.935m and lateral detour4.998m. Native GameManager respawn to B1 with one Player/layout and persisted177sNight; actual motion/jump/landing; badge fits844x390/540x960 clear ofHP.
- Regressions: rendered opening33/33, HUD201/201, Garden34/34; headless waves371PASS/0fail, tactics39/0fail. Existing regression source unchanged; custom-user guards adapted only in temp copy, wave baseline clock frozen only there. Final B1-only practice preservation reran33/61/4; other checks preceded that correction.
Static map-invariants.json: all3Floor/Wall node blocks and protected trigger/gate/marker/player/camera blocks identical to HEAD. Source SHA256 matches tested snapshot (source-snapshot-hashes.json). New engine-generated script UID sidecars copied identically. Source editor tracked uid_cache.bin modified with unproven origin, preserved without hand edit/discard.
History: initialcore60/61 rest correctly blocked during Garden dialogue; fixture used wrong arrival flag, corrected exact actual story flag and final61/61. Opening fixture then exposed four practice props missing after Decor replacement and errored/hung. Restored table/chair/crates/barrels at original global positions/collisions; stopped only matching task-owned snapshot process; unchanged opening33/33 plus core61/menu4 passed. No acceptance weakened.
Visual inspection: real mainNewGame, B1night, B2day/night, B3night, badge landscape/portrait and brewing. Traversal images use controlled restored clear flags, may show native chest markers; not natural campaign evidence. Brewing image shows top of scrollable panel; atomic recipe outcome verified in assertions, bottom recipe not visible in that capture. Existing portrait onboarding clipping remains outside this change, badge fits.
Known vendor BattleFX UID fallback, CheatMenu anchor/repeated-state warnings persist. Final listed runs no script exceptions; initial opening error retained. Initial startup shutdown diagnostics are not final acceptance. Clock boundaries seeded/accelerated plus real frame progression, not uninterrupted5minute stopwatch playthrough. Natural fullcampaign/balance/allcorners, physical phones/touch/Safari/Web, frame-time budget and independent review unverified. Web export NOT rebuilt. Engaged non-room actors keep profile until later phase/clear signal after disengagement; requested basement encounters room-locked. No generator/upload/commit/push/teammate acceptance. Complete files/conditions in evidence README/manifest.


## N161 — Generated mark/status icon images (2026-12-02)
Image-only request, no runtime integration. Eleven separate1254squareRGBA proposals generated by built-inimage_gen with transparent_background=true; copiedbyte-identically to assets/ui/element_status_v1. Fourelementalmarks,5positivebuffs; instanthealingfeedback and poisondebuff distinguished. Inspected all inline for subject/style/silhouette/colors/no bakedtext; no user aesthetic acceptance inferred. Exactprompts/outputpaths/fullalpha/hashreport/gallery in docs/art/element-status-icons-2026-12-02.
11/11 PNGdecoded/truealpha/copyhashpassed. Strictzero-alpha-edge audit initially failed: some pixels alpha1/255 touch edges; additionalvisibilityaudit shows maxedgealpha<=1,0edgepixelsalpha>=128, visibleartfullyinset. Preservedunmodified. InitialPowerShellSystem.Drawing.Commonauditfailedtocompile; completedread-onlyNodePNGdecode/zlibunfilter audit instead. No generatedimageediting, resizeorcropping. SourceHUD/gameplay/oldart/slash/ice-shieldVFX/saves/maps unchanged; existingdirtywork/cache preserved. No runtimefixture rerun because assetsunbound. Gallerylinks staticallychecked; browserrender/in-gamereadability/physicaldevices/uniformpixelgrid/optimizedexport/runtimeintegration/userapproval unverified. No generators/commit/push.


## N162 — B2 bench removal and production status icons (2026-12-02)
Under existing user-confirmed allrequired authority; no independently obtained named-peer approval. Sharedarchivechamber loses ShelfWest/East only (bench-like long shapes identified from actualB2render), repeated3rooms. Remainingdesk/chair/supplies/banner/runner and sourcefloor/wall/anchors intact. StatusIconsRefCounted maps all11generatedPNG; Player uses billboard Sprite3D child under nativeComboMarkLabelemptyanchor, HUD uses icons beside preservedlabels/countdowns/potionshieldbar. No effect/stat/ownership/timer/reward/save/slash/ice-shieldVFX change.11PNGbytesunchanged, size_limit128sidecars.
FinalGodot4.7.2Compatibility/ANGLE D3D11AMD780M isolated actualrender: statusicons44/44, B2physicalpursuit/respawn/move/jump/badge11/11, HUD201/201, combo/economy62/0fail, livecycle61/61, normalmenuNewGame4/4. Headlesswaves371PASS0fail. All7exit0/noSCRIPT ERRORorERRORlines,754assertions. RealB2warrior distance19.6067->2.9599m with0lateral detour through removedbench route. Markrefresh/no duplicates/owner/pause/consume/expiry/cleanup plus native skillcasts/inventorypotions/HUDexpires tested; poisondeadline seeded to isolatebinding. Nativeviewport844x390/540x960bounds and screenshots, not physicaldeviceacceptance. Source-snapshot20/20hashes; originalPNG11/11unchanged.
History: initial fixture nullFSM assumption forwarrior stoppedfixture, correctedfixtureonly. Diagnostic33/44 exposed11cached1254px textures despite editedimportsettings; timestampscan didnotrebuild. Temporaryeditorplugin usedofficialEditorFileSystem.reimport_files in snapshotonly, finalall128px/44checks. Sourceeditorcache leftintact; currentcachedimportstate unverified/freshreimportsettings verified. Firstwave371passes included2detached-stageclockerrors due missedintendedbaselinefreeze; appliedGameManager.set_process(false) in tempfixtureonly, final371clean. Existingregressionguards tempadapted; nativeN160layoutfixture source intentionally changed to openroute acceptance.
Inspected clean4mark/B2andactiveHUDdesktop/viewportcaptures. Controlledclearedrooms/addedenemies/invincibility/nativechestmarkers, realguideclose/fixturetoast suppression; not naturalcampaignacceptance. KnownvendorUIDfallback/anchor/repeatedstatewarnings persist. Fullcampaign/allcorners/balance/framerate/physicaltouch/Safari/Web/export/independentreviewunverified; Webnotrebuilt. No generators/cachehandedit/discard/commit/push. Detailedlogs/hashes/helpertext/manifest: docs/validation/status-icons-b2-2026-12-02/README.md.


## N163 — Original-derived evolution and armor (2026-12-02)
Implemented under user-reported allrequired authority. User confirms character-based reversible0/1/2ultimate tiers and+1/+2damage; armor art/secondary stats. Further steering explicitly requires original weapon references. Final8weaponPNG use exact32pxcatalogglow-atlas references for TierI and original+TierI for TierII;3armor generated separately. Generic earlier8weapon drafts never integrated. All11RGBA1254pximages truealpha, no visiblealpha>=128clippededges; sourceimages unprocessed, imported128px via isolatedengine reimport.
NativeGodot4.7.2Compatibility/ANGLE D3D11AMD780M focused109/109 exit0: actual purchases, immediate held art/damage, unchanged UID/enchant/count/baseIDs, future acquisitions, selected/out-of-order ultimates, respec, realsave/load/checkpoint, restored floor weapon and native pickup, real ordinary hit/critical delivery on four evolved families; Kiếm cũ unchanged; three real armor shopbutton purchases with visible stats, HP/speed/CD/noheal/stack/unequip and inventoryviews. Mainmenu4/4, Garden34/34, melee76/76, lowthrow10/10, combo62/0fail, HUD201/201. These7acceptedlogs496assertions allpass and0SCRIPT ERROR/ERROR. Garden/melee/throw before final text-only shortcaption/resonancedescription edit; focused109 rerun after final source.
Legacyinventory fixture155/174,19fails retained. Temporarycontrol removes newarmor types and guardianCD/newart (no ultimate learned), reproduces same19failurelabels,153/172; no newlabels. This is NOT a full historicalsource checkout. Old expectations include SP-enchant versus currentGold, totalcatalog10, priorreach/resonance/EXP andmenu/hotkeys. Sourcefixture untouched, temporaryguard and preexistingmaterial-slotcount adaptation documented. Do not claim fullinventorysuitepassed. Focusednewgear/save/rollback109passes.
Firstfocusedfixture nullGardenpath(FarmController vsFarm) and AtlasTextureidentitycomparison corrected in fixture only; exacthistory retained. NewTierCount notserialized intoitems, GameManager syncs after skill changes/load/checkpoint; armorhealth nativeformula preserved. Cosmeticpixel_size normalization prevents1254/128px art enlarging weapon hitboxes; existing body/slash/ice-shield unchanged. Armor is equipmenticons/stats, no newFoxybodyanimation set.
Actualimages controlledclearedrooms/grantedbudgets/items/invincibility/guideclosed andfixturetoast suppression, notnaturalcampaign. Duplicates ininventoryimages include explicitfuture-item andnativepurchase grants. FourSwordFacing/fourstrikecaptures retained; sampled front/back/defaultheld/inventory/merchant visualreview, not all-facingindependent acceptance.35/35source/snapshot code/test/assets/import hashes; engine-generatedfixtureUID retained. Sourceeditorcache/saves/settings not test-mutated or hand-edited; cachedsourceimportstateunforced, freshsnapshot128confirmed. KnownvendorUID/anchor/repeatedstatewarningsremain. Balance/chestdistribution/allfacingreview/performance/physicaltouch/Safari/Web/export/independentreviewunverified; Webnotrebuilt. No generators/upload/commit/push. Fullfilepurposes, logs, prompts, comparison andlimits: docs/art/equipment-evolution-2026-12-02/README.md and docs/validation/equipment-evolution-2026-12-02/README.md.

## N164 — Main-game floor merchants (2026-12-02)
One actual B1/B2/B3 trade-only merchant under prior user-reported allrequired coordination authority. Native Garden UI/prices/Gold+inventory pipeline/current-tier art reused; no extra collider/stock/farm/crafting. Final placements(18,1,10),(-5,1,13),(23,1,-7). Actual rendered local movement/F/Escape/Buy/Sell/armor stats/save roundtrip/protection/stalecallback/roomlock+realAIengagement/contextcleanup/clockfreeze+resume/aspectbounds129/129. Normal mainmenu5/5, Garden34/34, equipment109/109, headlesswaves371PASS/0fail; five final gameplay logs0SCRIPT ERROR/ERROR. Equipment regression covers checkpoint rollback; merchant-specific natural death journey and full spawn-to-NPC routes not driven. Controlled story-seen flags, grantedGold/SP/invincibility and teleport-to-local approach explicit in fixture.
Initial112/114 exposed B2old(-7,1,15)insidewall strip; native read-only probe identifies traversablez13, authoredNPCmoved(-5,1,13), no collision geometry change. Later129/129, then current-final129/129 after centered fixture offsets. Historical logs retained. Static protectedgeometry/anchors compare HEAD; source/snapshot hashes and tempfixture adaptations in evidence. N165 later frontal sharedsprite edit reruns129/34 and replaces finalcaptures there. KnownvendorUID/anchor/statewarnings and editor-shutdownObjectDBleaks remain; no finalgameplayexceptions. Legacyinventory19oldfailures documentedN163/not rerun. Naturalcampaign/allroutes/balance/performance/physicaldevices/Web/independentacceptance unverified, Webnotrebuilt; caches/settings/real-saves preserved, no generators/commit/push. Fullfilepurposes/history: docs/validation/floor-merchants-2026-12-02/README.md.

## N165 — Frontal mushroom and original mini-boss portraits (2026-12-02)
Sharedmerchantframe0 and mushroomatlas(8,8,32,36). Add normaldefault portraits for UndeadExecutioner/Necromancer via originalsprite AtlasTexture crops; Executioner-only inheritednativeportrait scene selfmodulate2.8 improves actual observed darktextbox readability. No generatedimages/sourcePNG edit, globaldialoguelayout/text/timeline/AI/combat changes. Focusednative18/18: realGardenworld/conversation and realfinalwaveintros beforeboss spawn, resource/crop/actualvisibletextboxtexture and viewportscale. Initial17/17 passedfunctionally butdarkportraitobserved, final18 adds localbrightnesscheck; beforecapture retained.
Finalposteditmerchants129/Garden34/bossdialogue15 pass, nativeexit0, fouracceptedgameplaylogs196assertions0SCRIPT ERROR/ERROR. Bossregressioninterruption/retry/flags/configuredbossspawn/control andDarkFairyintro preserved. Newfixtureinterruptsafterportraitcapture; completionvalidatedbyseparatebaselinefixture. Exacttempbossguard/savepath/clockfreeze adaptations retained, sourcebaselinefixtureunchanged. SourcePNGpixels andmovingmushroomenemyanimations unchanged. Actualimagesinspected, no independentaestheticacceptance/physicaltouch/Web/fullcampaignclaim. Inheritedwarnings/editorleaks/legacyinventory19limits retained. Sourceeditorcache/importfreshnessunforced; no generators/cachehandedit/commit/push. Fullfiles/evidence: docs/validation/dialogue-portraits-2026-12-02/README.md.

## N166 — Remaining brown bench-like assemblies across basements (2026-12-02)
EarlierproductionB2cleanup left oldpreviewarchive independent. Nativebefore1/1 reproduces6target shelves.gltf assemblies across3previewB2rooms matching suppliedbrownlongbenches. Replace onlyscenes/previews/floor_layouts/archive_chamber.tscn with inheritedcleanproductionarchive; no sourcePNG/library/productionmap/gameplay changes. Nativeafter10/10 auditsproductionB1/B2/B3+legacyB3+previewB1/B3, zero targets; realphysicsrays atoldcentersclear and realPlayerinput traversesx38->beyond54. Existinglayoutfixture unchanged11/11: realB2AI19.67999->2.95992m detour0, actualrespawnB1/onePlayer/worldclock/move/jump/land/HUDbounds. Bothfinalruns21assertionsnativeexit0/0SCRIPT ERROR/ERROR/FAIL; beforediagnostic1/1exit0. KnownvendorUID/anchor/same-statewarningspersist. IsolatedfreshN166customsave/settings, controlledstoryflags/invincibility/localteleport; no naturalfullcampaignclaim. Fullsourcehashes/incomingproductionmapcomparison and exacttemporaryfixtures retained. Onlyremainingtargetassetreference inlevels/previewscanisCastle,outsidebasementscope. Existing sourceeditoropeninstances unforced; scene reopenmayrefresholdview, freshloadverified. No generators/cachehandedit/real-savetests/Webrebuild/commit/push. Physicaldevices/Web/Safari/performance/independentreviewunverified; allfiles/purposes in evidenceREADME/manifest/cumulativeledger.

## N167 — Remove B1 merchant (2026-12-02)
Directuserinstruction supersedes earlier3floormerchantplacement onlyB1. RemoveFloorMerchantinstance/unusedPackedScene reference frombasement_1; allremainingB1text unchangedagainst incomingstrippedbaseline. Existingmainentryassertion nowB1absence; floorfixtureB1absenceplusunchanged43assertions eachB2/B3=87. ActualGodot4.7.2Compatibility/ANGLE isolatedfreshN164-N167customuserdir: mainentry5/5+trade87/87, bothexit0/92assertions/0SCRIPT ERROR/ERROR/FAIL. B2/B3nativeopen/close/shop/armor/evolution/save/contextguards/clock remaincovered; no productiontrade/AI/collision/camera change.8/8source-snapshothashes/mainentrycapture retained. Knownvendor/anchor/statewarningsremain; fullcampaign/physicaltouch/Web/export/performance/independentreview outsidecheckscope. Sourceeditorinstances unforced/caches/realsaves preserved; no generators/commit/push. Exactfiles/evidence in docs/validation/remove-b1-merchant-2026-12-02/README.md andmanifest.

## N168 — Eight sun-to-moon assets and illustrated cycle HUD (2026-12-02)
Built-inimagegen8separatePNG, references forcenter/palette/rightsidecrescent continuity, raw1254RGBA retained byte-identical8/8; engine128import8/8;0visiblealpha>=128edgeclips, faintedgealpha1 first3retained. Exactprompts/outputmapping/interactivegallery/art-audit in docs/art/day-night-morph-2026-12-02. ReplaceoldDayNightBadgePanel/Label with44logicalpxDayNightIndicator; alphacorrectadjacentframeShaderblend6active secondsatphasechanges, reversecurrentstate/exactendpoints, correctinitialphase, sameGameManagerworldclockpausegate. Hoverphase/countdown/roomlockdetailsretained. Existing300cycle/lightpalette/encounter/save/rewardrules unchanged.
FinalactualGodot4.7.2Compatibility/ANGLE D3D11AMD780M disposablecopy/freshN168userdir: indicator52/52(all8alpha/import/framebindings, actual150boundary/all8frames/nativeblend, talk/inventory/treepause, skilltreehide,1920x1080/844x390/540x960bounds/HP/helpbutton); currentcycle61/61(save/phase/menus/rest/rewards/threefloorrealroutes); layout11/11(realAI/respawn/move/jump/HUD); normalmenu5/5 includingB1noMerchant.129assertions/all4exit0/0SCRIPT ERROR/ERROR/FAIL. Indicator52postalphafix; cycle61/layout11postnavigationrepair; main5precededfinallocalshader/defaultedit. Imagesinspected,somehavecontrolledclear-chestmarkers/nativeArcanafeedback, notcleanmarketing/naturalcampaign.
Historyretained: firsteditorimportpreload-before-newPNGimport errors despiteexit0, temporaryofficialreimport8files128 thenfinaleditor no newscript errors. Firstfixturetypeinferenceparsefailure correctedVector2i; second50/52premature0.999endcondition, fixduration-drivenendpoint/testrequires1 then52pass. SourcefixtureUID independentlycreatedbysourceeditor andB3reserializedexternally produced26/28hash mismatch; preserveincomingUID+B3/copytoisolated. CurrentB359/61failedonlynavigation becauseFloor_ override disappeared anddefaultlowercase-only. AddFloor_ tosharedGridPathfinderdefault,preserveB3checkpoint/title/IDs/scene bytes; final61/61+11/11. Final29/29hashes,B1/B2unchangedvsN167,B3externalbyte-preserved; historicalmapcomparison2/3notallunchanged. FirstJSONaggregate returnednullonordereddictionaries, fixedexplicitsum, native logsunchanged.
KnownvendorUIDfallback/anchor/statewarnings+editorObjectDB2leaksremain, nofinalgameplayexceptions. SourcePNGnotprocessed/sourcecachehandeditnotperformed, originaleditorimports unforced; freshsnapshot128verified. No uninterrupted5minutecampaign/device/Web/Safari/performance/independentreviewclaim; legacyinventory19oldexpectationsoutside. No floorfilters/slash/ice-shieldedits/generators/Webrebuild/upload/commit/push. PrioruserallrequiredauthoritycoversHUD/sharednavigation, no namedpeeragreement. Exactfiles/purposes/history: docs/validation/day-night-morph-2026-12-02/README.md andmanifest.


## N169/N170 final state — implemented, controlled-runtime verified (2026-12-02)
N169: all forms use activeLv1/3/5/8 and ultimateLv5/10; player-level eligibility replaces earned-SP gates throughout tree. Existing other thresholds retained numerically as levels with minimum1. SP costs/prerequisites/form/max-rank, learned legacy skills and respec ledger preserved; UI locks and level descriptions agree.
N170: evolved-only shared catalog size multiplied1.25 for both tiers/all four families; normalized width1.12->1.40. Existing held/thrown/floor consumers use it, no reach/hitbox/damage edits. Base/legacy size unchanged.
Verification: focused headless167/167; native rendered economy/combo65/65; native equipment109/109; all exit0, total341 assertions and zero final FAIL/SCRIPT ERROR/ERROR. Source/trial6/6 hashes equal; git diff --check passes. Skill-book and sword tier2 screenshots visually inspected. Initial fixture helper-name parse error preserved and corrected; existing vendor UID/anchor warnings remain. Floor merchant full-tree fixture level10 setup updated but not rerun.
Disposable project/fresh N169 save/settings only; guard adaptations recorded. No independent reviewer acceptance inferred. Natural campaign balance, physical touch/Web/Safari/performance remain unverified; no Web rebuild/generators/cache hand-edit/real-save tests/commit/push. Exact logs/history/paths/limitations: docs/validation/skill-tree-levels-2026-12-02/README.md.


## N171 final — implemented and controlled-runtime verified (2026-12-02)
Each crossed character level now awards3SP, character-page title/description updated. Initial3SP and previous level gates/evolved-size edits retained; no retroactive compensation/save-format change. Existing HUD reward notice uses same constant. Godot4.7.2 rendered economy/combo65/65,0failures,exit0; verifies two-level gain->9SP from3SP and single-level gain->6totalSP, actual commerce/combo/save/menu integration. Final log0SCRIPT ERROR/ERROR/FAIL; source/trial2/2 equal, git diff --check passes. Existing vendor UID/anchor warnings remain; natural campaign balance/Web/mobile/independent review not performed. No generators/real-save tests/source-cache edits/commit/push. Incoming generated tests/skill_tree_level_check.gd.uid preserved without alteration. Full evidence: docs/validation/three-sp-per-level-2026-12-02/README.md.


## N172 final — left-facing held weapon rotated clockwise90 degrees (2026-12-03)
Implemented within Bao scope; only left held camera-plane angle120->30 and explanatory comment changed. Existing grip/flip/size and three other facing branches untouched; parry fixture expected left angle updated. Native Godot4.7.2 rendered pose45/45 +parry80/80=125passing assertions, bothexit0, zero final SCRIPT ERROR/ERROR/FAIL. Tests cover5weapon families/four facings projectedtip+grip and four-yaw parry orientation; source/trial production hash equal, git diff --check passes. Before/after sword screenshots visually confirm lower-left->upper-left silhouette (clockwise90), controlled gray fixture/guide overlay, not natural campaign animation. Initial old full-presentation baseline throw assertions failed before source sync, diagnostic preserved/stopped; final pose-only check does not claim throw-flight acceptance. Existing vendor/anchor warnings remain; fullcampaign/device/Web/independentreview unverified. Concurrent external necromancer summon-limit/cooldown edit preserved/out of scope. No generators/cache hand-edit/real-save tests/Web rebuild/commit/push. Evidence and exact fixtures: docs/validation/left-weapon-rotation-2026-12-03/README.md.

N172 final status additionally observes external evil_wizard_1.tscn and .godot/uid_cache.bin changes; preserved untouched and outside this task's verification, alongside necromancer changes.


## N174/N175 final verification (2026-12-03)
N174: rendered actual Player progression/HUD10/10; max-HP upgrades preserve current fractional/full/zero HP, spawn-full and capacity clamp retained. N175: rendered actual Garden death/reload20/20; exact equipped-at-death Brimstone works after checkpoint, revives2HP once, snapshot/save-load cannot recreate spent rune, other runes retained. Source/trial and package hashes/evidence in docs/validation/max-health-upgrade-2026-12-03/README.md and docs/validation/brimstone-respawn-2026-12-03/README.md. Existing vendor/anchor/shutdown diagnostics persist (HP3/1, Brimstone14/1 ObjectDB/resources). No physical device/independent review, production saves, map/enemy/schema changes, generators, commit/push or itch.io publication.

Final N173/N174/N175 local ZIP90361101bytes and production startup checked; SHA256s recorded in mobile-controls release-hashes.json. Seven production source/trial files equal. Final package includes the existing incoming gameplay changes as copied at trial setup; acceptance applies only to the recorded task checks, not those unrelated changes. No independent agreement or publication claimed.

## N177/N178 final verification (2026-12-03)
User final direction: Brimstone revives at death location with2HP, selected cyan-white spawn/respawn-beam is large and rises beyond viewport top. Implemented in same Player/Stage after authored death; exact death-equipped rune consumed, removed from checkpoint snapshot and saved without inventory/progress/world rollback.1.5s independent damage grace, then normal movement/damage resume. Uncharmed death retains ordinary checkpoint reload. Spawn arrival waits for floor settling, emits once at actual destination and does not replay on in-place resurrection.
Final rendered Godot4.7.2 Compatibility/ANGLE fixture63/63,0fail,exit0: three in-place death cases, two ordinary reloads, initial arrival/respawn placement and cleanup, six top-bound assertions, post-checkpoint loot/gold, exact rune/save-load anti-duplication, restored movement and damage/protection. Actual final tall-beam screenshots inspected. Final asset128x450,76frames30fps,pivot64,436,width23,world half extent2.8m,1.15x; floor rings retain proportions, stock preview humanoid excluded, upstream untouched. Existing configurable small camera impulse is timed to slam. pixelfx check of source effect passes; project variant is rendered/inspected and runtime-checked.
History: initial --script bootstrap fixture failed because static Player loaded before singleton registration; corrected dynamic lookup. Intermediate52/57 identified portal floor-settling and too-short effect cleanup wait; intermediate55/57 only new beam cleanup wait too short; final waits cover actual lifetime. Historical logs retained, not acceptance. Previous gold pillar/violet portal assets were removed from production; preview/export evidence remains historical. No runtime script exceptions in final native/Web checks. Existing vendor UID fallbacks/anchor and exit resource/RID diagnostics remain (exact final logs). Physical phones/Safari, natural campaign/balance/performance/safe-area and independent reviewer agreement unverified. No generators, production-save tests, map/enemy/schema/slash/ice-shield changes, commit/push or itch.io publication. Final evidence/provenance/file inventory: docs/validation/brimstone-in-place-2026-12-03/README.md and manifest.json; cumulative change record updated.
### N179 final state — implemented and native-runtime verified
- [x] Footer status shares available width; shortcut and feedback vertically centered. Actual baseline status1px caused footer207/186/333/627px for potion/enchant messages. Final status438px/footer20px, compact hints and924x508 landscape panel.
- [x] Same real Player/menu viewport mouse fixture: corrected baseline30/59 (29failures); final59/59 (0failures,exit0). Potion success/full-HP rejection/repeated use; actual cheat-to-enchant transition/three gold purchases/stale choice; landscape/square/portrait native resize and Esc pause release. Final screenshots inspected; source/trial3/3 hashes equal; git diff --check passes.
- [ ] Physical device/touch/Safari/Web and full campaign/independent review remain unverified. Existing vendor UID/anchor warnings and3 ObjectDB/1 resource shutdown diagnostics persist. Initial fixture input-coordinate error is documented separately from reproduced bug failures. No Web rebuild/publication, production-save/cache/generator changes or commit/push.
Evidence, included-file purposes and exact diagnostics: docs/validation/inventory-footer-2026-12-03/README.md, manifest.json and retained logs/screenshots.

### N180 final state — implemented and controlled native-runtime verified
- [x] Basement B1/B2/B3 automatic floor checkpoint after successful arrival; fractional HP/inventory/progression preserved, live Garden return refreshes snapshot; death/Continue do not resnapshot. All3 floors' actual death recovery and B3 Continue verified.
- [x] Playable Garden–Castle route; original9 GridMaps and2 boss instance blocks unchanged. F1 boss lock/stair access; F2 three native3-wave rooms, gates/HUD/chests/inscription rewards, C waits for existing Necromancer and all rooms unlock old future-door flag. Castle contact checkpoint rules unchanged; old whole-F2-clear compatibility.
- [x] Rendered main132/132 +edge13/13 +story15/15 =160passing assertions, accepted runsexit0. Physical gate sweeps, real automatic stairs, actual HurtArea lethal deaths, partial-wave reset/reload and saved rewards. Screenshots inspected; source/trial hashes and diff check recorded.
- [ ] Natural fullcampaign/difficulty/performance, physicaldevices/touch/Web/Safari/export and independent review unverified. Future-floor target remains empty. Legacy checkpoint fixture cannot load absent pre-existing basement_full.tscn; not accepted. Existing UID/anchor warnings and exit leak diagnostics remain (main25/1,edge13/1,story17/1). Historical fixture/setup failures separated in README.
- [ ] Incoming UID cache and N179 work preserved. Open source editor later reordered scene_groups_cache sections; retained without hand edit/revert or reviewer agreement. No generators/production saves/Web rebuild/publication/commit/push. Exact files/purposes, integration effects and limitations: docs/validation/castle-basement-gameplay-2026-12-03/README.md and manifest.json.


### N181 final state — new Castle bosses implemented and native-runtime verified
- [x] Bringer of Death replaces Castle Executioner; scythe/targeted warned pillars, second pillar under halfHP. NightBorne replaces Castle Necromancer; warned collision-aware dash/slash/3-impact combo and faster enraged recovery. Both150HP, complete supplied animation sets, native room awareness/approach, HUD/phase, status/parry, recovery and once-only death/effect cleanup.
- [x] Stable Castle encounter/clear/seen/checkpoint/chest IDs and transforms retained. New Castle-only names/portraits/intros; unchanged old shared enemy/Basement definitions and9 Castle GridMaps. N180 auto Basement checkpoints/room waves/gates/rewards preserved. Direct user integration authorization recorded; no independent reviewer/teammate sign-off inferred.
- [x] Accepted rendered mechanics69/69 +naturalAI12/12 +intro/portrait14/14 +N180Castle regression132/132 =227native passing assertions, all accepted runsexit0. Final69 uses visible-arc Night impact frames and live timed Player parry. Static64/64 Bringer cells match individual source sprites; Night9/6/12/5/23 GIF counts verified. Final screenshots inspected; source/trial hashes and diff check recorded.
- [ ] Natural fullcampaign/balance/performance/allterrain, devices/touch/Web/Safari/export and independent acceptance unverified. Existing vendor UID/anchor notices and shutdown leaks persist (mechanics9/1,AI9/1,intro9/1,route26/1). Historical fixture parry and speaker-portrait API errors are retained separately, not accepted; no final SCRIPT ERROR. Source editor-managed caches preserved; no hand edit/discard, generators, production saves, publication, commit/push.
Evidence, exact file purposes, integration effects, history and limitations: docs/validation/castle-bosses-2026-12-03/README.md, manifest.json, invariants.json and hashes.json.


### N182 final state — facing and outlined warnings implemented/native verified (2026-12-03)
- [x] NightBorne right-native art now flips for left targets, including committed swing frames; Bringer facing/pivot retained. Supersedes N181 shared-native-facing assumption.
- [x] Hollow0.09m warning borders: native melee cone, unchanged2x5.5dash lane, target/pillar radius rings; smooth0.65s bright/dim pulse held by freeze/pause. Cast ring marks locked target. No damage/timing/range/AI/save/scene/assets/slash/ice-shield edits.
- [x] Actual rendered baseline12/24 reproduces12 failures; final presentation24/24 +mechanics70/70 =94passing native assertions, accepted runsexit0. Final directional swing and bright/dim/shape images inspected. Static hit/state/physics invariants and4source/trial hashes verified; diff check passes.
- [ ] Fullcampaign/device/Web/Safari/export/balance/performance and independent review unverified. Initial fixed-frame dash fixture68/69 failed one displacement assertion; final physically clear/phase-driven lane passes with separate real wall blocking. Baseline/presentation shutdown get_global_transform cleanup diagnostic and existing UID/anchor/ObjectDB/resource warnings retained; no final SCRIPT ERROR. Managed source caches/incoming N179-N181 preserved; no hand edit/discard, generators, production saves, publication, commit/push.
Evidence and exact files/purposes/limits: docs/validation/boss-facing-outline-2026-12-03/README.md, manifest.json, invariants.json, hashes.json and original/final logs/screenshots.


### N183 final state — Castle B2 and open30-second stairs (2026-12-03)
- [x] Existing Castle clear-locked exit reaches real Castle B2 and returns through stable IDs. Safe entry contact/F checkpoint;5 connected native2-wave chambers with cover/loop,4 concealed F vaults with unique native loot. All5 real clears open tower. Native disk save/load/death and reward persistence verified; no new global checkpoint policy/save schema.
- [x] F physical ascent/resume, F/movement cancellation, six visible northward flights/landings and288 treads. User steering applied: removed inter-floor height masking, opened sightlines/camera-facing balustrade. Default ascent30.0167s, descent30.2500s, upgraded/pause/cancel/resume30.0333active game seconds. Normal stats retained. Separate summit arrival/return scaffold works; summit final content explicitly awaits user description.
- [x] Final rendered controlled gameplay203/203 +stairs24/24 +existing Castle/Basement regression132/132 =359passing native assertions. Regression captured exit0. Final source/trial hashes and7static preservation invariants match; diff check passes. Inspected final room/vault/open-stair camera images. Preserve incoming N179-N182 work, libraries/assets and editor-managed caches; no source generator or production-save writes.
- [ ] Natural full-campaign/difficulty/performance, controllers/touch/physical devices/Web/Safari/export and independent teammate/reviewer acceptance unverified. Summit final design intentionally unfinished pending user's later description. Existing vendor UID/anchor and shutdown13/1(stairs),15/1(rooms),25/1(regression) leak/resource diagnostics remain. Historical product/fixture failures are separately documented; no final SCRIPT ERROR. No publication/commit/push.
Evidence, included file purposes, results/history/integration limits: docs/validation/castle-b2-2026-12-03/README.md, manifest.json, timing.json, hashes.json and invariants.json.


### N184 final state — editable Castle B2 GridMaps (2026-12-04)
- [x] Complete B2 saved as a native editable scene: main/secret floors and2m walls,12 stair/landing GridMap modules, visible secret authoring spaces, stable room/door/checkpoint/reward nodes, ordered route Marker3D nodes. Runtime layout builder removed; saved paint is retained. Wall safety and B2-only navigation read painted cells on load. User guide: docs/castle-b2-editing.txt.
- [x] Godot Editor actual paint/save/reopen works; rendered native editing40/40 +room/gameplay203/203 +stair24/24 =267passing assertions with captured exit0. Default ascent30.0167s, descent30.2500s, upgraded/pause/cancel/resume30.0333active game seconds. Corrected headless MultiMesh visual-conversion defect; final stair image inspected,12 local bounds and unchanged stair collision verified. Source/trial raw hashes and8static checks match; diff check passes.
- [ ] Natural campaign/balance/performance, arbitrary redesigns, devices/touch/Web/Safari/export and independent review unverified. Stair modules are whole flights/landings; moving geometry requires corresponding route markers/room anchors. Summit final design remains deferred. Existing unrelated world_vfx_anchor_check preload parse error appears in Editor scanning; final B2 fixture logs have no SCRIPT ERROR. Existing UID/anchor and shutdown leak/resource diagnostics remain. No shared Player/combat/save/AI/camera/library changes, source-cache hand edit/discard, old generators, production saves, publication/commit/push. Direct user authorization recorded; no teammate sign-off invented.
Evidence and exact included file purposes/history/limits: docs/validation/castle-b2-gridmap-2026-12-03/README.md, manifest.json, results.json, timing-final.json, hashes.json and invariants.json.


### N185/N186 final state — cloud sky stairs, reflected lighting and confirmed mist travel (2026-12-04)
- [x] Three real Quaternius per-model CC0 cloud assets downloaded with source/license/hash records. Editable cloud GridMaps/beds, pearl/gold stair variant and cloud-ring/mist nodes saved in B2. Original41 GridMap cells/poses/colliders, route markers and room IDs preserved. Local scenery only; no shared Player/AI/save/camera/WorldCycle/library changes or old generators.
- [x] Polished stair PBR plus bounded on-demand ReflectionProbe/cloud sky radiance; actual glossy/sky-on versus matte/off render difference verified, local sky/reflection state restores on return. Cloud/mist drift pauses. Default ascent30.0167s, descent30.2500s, upgraded/pause/cancel/resume30.0333active seconds.
- [x] User's exact "Bạn có muốn vượt qua màn sương ko" shown by native Dialogic at the summit cloud ring. Có alone transfers to existing summit destination; Không stays/releases movement, no repeat until exit/re-entry. Reaching the top no longer auto-transfers. Native arrival/return and progress preserved.
- [x] Final rendered scenery/reflection41/41 +gate16/16 +stairs28/28 +rooms203/203 =288passing assertions, all captured exit0. Source/trial hashes match; native invariant comparison and diff check pass. Final reflection/stair/dialogue images inspected. User guide updated.
- [ ] Summit final content, natural full campaign/balance/performance, arbitrary redesigns, physical devices/controllers/touch/Web/Safari/export and independent review unverified. Reflections are environmental cubemap/probe approximations. Existing UID/anchor and shutdown leak/resource diagnostics remain; no final fixture SCRIPT ERROR. Historical enum/setup/viewport-coordinate/helper failures recorded separately. Managed caches preserved; no production saves, publication/commit/push; no teammate sign-off invented.
Evidence, asset sources, exact file purposes, results/history/limits: docs/validation/castle-sky-stairs-2026-12-04/README.md, manifest.json, hashes.json, results.json, invariants.log and timing.json. Editing guide: docs/castle-b2-editing.txt.


## N187 — Basement B1/B2 connected dungeon annexes (2026-12-04, before implementation)
Direct user requests expanded B1/B2 similarly to Castle and explicitly chooses interconnected rooms/secrets while retaining dungeon style. Lam/Quan map-local scope; user authorizes this extension, no independent named owner approval inferred. Preserve all incoming N179–N186 dirty work, caches, production saves and existing Basement room/boss/story/loot/checkpoint IDs. Add two optional native two-wave side rooms and two concealed F-open treasure rooms per floor, a loop with two doors per combat room, crypt art in B1 and archive/ritual art in B2. Existing main-route bosses and exit requirements remain; new side rooms are optional and independently persistent. No shared Player/AI/GameManager/Conversation/pathfinder changes; existing combat configs unchanged, new bounded two-wave resources use existing enemies. No Basement/library generator execution, no library edits, runtime map generation or runtime overwrite of authored cells. Only direct cell/node edits in the two saved native GridMap scenes; editable shared room/secret prefabs and local secret interaction.
AC before implementation: additional connected walkable branch and loop without bypassing existing main-route locks; all room doorways close on actual entry, finite two waves native enemies clear/reward exactly once; 4 secrets each require host clear, actual F reveals physical opening and saved state, concealed chests have no offscreen leak; floors/collisions/navigation/camera usable, existing spawn/auto-checkpoint/fall rescue and B1->B2->B3 progression remain. Save/reload/partial-wave death cannot duplicate rewards or false-clear unfinished rooms; old completed saves retain progress and can explore optional additions.
Checks: direct diff/cell invariants, isolated distinct-user rendered Godot actual movement/gate sweeps/native fights/F secrets/save/death/scene transition, screenshot inspection at both themed rooms, native baseline regressions where compatible. Unverified checks and diagnostics explicitly retained; no natural campaign/device/performance or independent acceptance implied. Planned included files: basement_1/2.tscn; levels/level_1/basement_expansion/{room.tscn,secret.tscn,hidden_passage.gd,b1_waves.tres,b2_waves.tres}; focused tests/basement_expansion_check.gd; docs/basement-expansion-editing.txt; task/validation/cumulative records and docs/validation/basement-expansion-2026-12-04 evidence. Status: layout/API inspection complete; implementation pending.


## N188 — One secret boss chamber in the expanded Basement B2 (2026-12-04, before implementation)
User adds one secret boss room to N187. Place a sealed optional arena west of the B2 annex loop; F passage requires RitualStudy clear. Reveal leads to native locked arena, one guard wave then one existing Undead Executioner boss, independent completion/discovery/reward IDs. Reuse existing boss mechanics/stats/intro support; no new enemy AI or edits to old bosses/B3 requirements. Boss door is separate from the arena's combat gate, so discovery never bypasses battle containment. Authored hidden arena floor/walls/decor and saved native room nodes; add floor to native safety boundary. A B2-local GridPathfinder subclass may read union floor maps to include the concealed arena, with no shared pathfinder/AI or runtime floor-cell rewrite.
AC: unreachable/unopenable before host clear; F opens actual persistent passage, no pre-reveal chest indicator/active encounter; walk into arena starts finite guards then exactly one boss, physically locks entrance, boss defeated once -> opens and spawns one unique chest/native Arcana reward. Damage/death/reload/save retain discovery and completed reward, partial boss fight resets, main exit unchanged. Verify rendered overlap/F/movement/gates/guard+boss actual lethal/unique loot/disk save and focused regressions; preserve N187 checkpoints/loops and all incoming work. Files added to planned manifest: basement_expansion/{boss_room.tscn,boss_waves.tres,navigation.gd}, B2 scene/test/guide/records/evidence. No map/library generators, caches/production saves, commit/push or independent reviewer acceptance.


## N189 — Two-phase Demon Slime secret boss in Basement B1 (2026-12-04, before implementation)
Direct user supplies assets/monsters/boss_demon_slime_FREE_v1.0, requests a complete secret boss for floor1 with every asset skill and Dark Fairy-style boss HP bar, then explicitly requires2phases. Keep N187 expansion and N188 B2 Executioner arena; add a separate concealed optional B1 arena west of its loop, F discovery after WardenStores clear. Duy/Bao new boss-only AI/scene/animations/HUD and Lam/Quan local arena/wave/nav integration directly authorized by user; no independent owner agreement inferred. Existing Player/enemy base/old bosses/shared HUD, save format and map libraries remain unchanged.
Asset inspection: Aseprite header288x160,60frames all100ms; tags d_idle0..5, d_walk6..17, d_cleave18..32, d_take_hit33..37, death38..59. Supplied sheet6336x800 uses22columns x5animation rows, not a single60frame linear strip. One attack is authored: Cleave; full6idle/12walk/15cleave/5hurt/22death frames retained. Phase2 is a local gameplay variant using two separately warned Cleaves, not a claim of additional supplied animations. Missing referenced assets/sprites/ANIMATION_GUIDE.md was searched and not found; use parsed Aseprite tags/timing and supplied images as source of truth.
AC before implementation: all supplied frames crop/anchor/face correctly; grounded native chase respects room walls/floor; warning hollow/blinking before locked-heading cone hit at visible blade impact; miss behind/out of range/wall/other floor, dodge/parry/source attribution/status behavior work.2phases, chosen reversible threshold50percent, one-way/no healing; phase2 moves1.2x and cooldown0.7x, two Cleaves each with its own >=0.45s tell; crossing threshold never silently changes an in-progress tell. Native HP texture bar like Dark Fairy, centered/readable with name/phase/current values, only while alive and fighting this room; hidden on death/leave/unload. Native damage, slow/freeze/stun/burn/parry; no normal-hit stun lock, death animation/defeated/loot exactly once and no stale effects/timers.
B1 sealed arena has independent discovery/clear/chest flags, boundary and local union navigation; actual F/physical entry locks gate, one guard wave then one Demon Slime; partial death resets encounter while retaining discovery, completed reward persists disk reload, no main-route unlock or Castle changes. Rendered isolated mechanics/animation/HUD and actual room/wave/death/save/regressions required. No source cache hand edits/discard, production saves, external asset download, generators, Web export/publication/commit/push or independent acceptance. Planned files: scenes/enemies/demon_slime/{demon_slime.gd,.tscn,animations.gd,hud.gd}; basement_expansion/{slime_room.tscn,slime_waves.tres}; B1 map/nav wiring; focused boss fixture and existing map/wave expectations, guide/task/validation/cumulative records plus evidence in this directory.


### N187/N188/N189 final state — implemented and controlled native-runtime verified (2026-12-04)
- [x] B1/B2 each gain two optional two-wave rooms and two F-concealed treasure rooms, connected loops and editable saved GridMaps; crypt/archive dungeon style retained. Native rewards, stable old main-route IDs/bosses and automatic floor checkpoints preserved.
- [x] B2 concealed native guard+Executioner arena with independent discovery/completion/loot; B1 user-supplied Demon Slime arena, all60animation frames, explicitly2phases at50percent HP, individually warned Cleave combo and Dark Fairy-texture centered boss HP. Full death animation before once-only reward; partial death/disk save/reload preserved. No independent owner/reviewer agreement inferred.
- [x] Final rendered expansion264/264 +editing/safety19/19 +all native waves597/597 +story15/15 +Slime71/71 =966/966; accepted exits0/zeroSCRIPT ERROR. Actual final screenshots inspected. Runtime/test/raw-sheet23/23 source/trial hashes equal. Existing floor cells/item/orientation retained; old wall changes only declared branch openings; original gameplay nodes preserved except local navigation/boundary wiring. Native edit/save/reopen, physical loops/gates/secret F/fall rescue/checkpoints/actual deaths and native transitions checked.
- [ ] Natural campaign/difficulty/performance, arbitrary redesigns, real phones/controllers/touch/Safari/Web/export and independent acceptance unverified. Additional optional XP/reward balance not accepted by a reviewer. Existing UID/anchor warnings and shutdown leak/resource diagnostics retained: map22/1, editing5/1, waves12/1, story17/1, Slime12/1. Historical fixture/setup failures separated in READMEs.
- [x] Normal Editor .uid/.import files retained; managed uid_cache199269->206456bytes observed during indexing, scene_groups_cache297bytes retained, no hand edit/discard or fabricated review. No shared Player/enemy-base/GameManager/old boss/camera/HUD implementation edits, existing library changes, Basement/library generator execution, production saves, export/publication/commit/push.
Evidence and every included file purpose: docs/validation/basement-expansion-2026-12-04/README.md, manifest.json, results.json, invariants-final.json, hashes.json and docs/validation/demon-slime-boss-2026-12-04/README.md/asset-inventory.json. User editing guide: docs/basement-expansion-editing.txt.


## N190 — Compact purposeful Basement progression (2026-12-04, before implementation)
User reports new Basement rooms too long/repetitive/disorienting, requests Guardian Tales reference, then approves the proposed compact main route/short meaningful exploration design. Apply mentor-gameplay skill. Lam/Quan map/local interaction/navigation/presentation scope directly user-authorized; no independent owner/reviewer approval inferred. Preserve incoming B1 painted connector, project.godot/enemy scene/NPC art changes, managed caches, all native bosses/IDs/loot/checkpoints and previous Castle work.
Static diagnosis: large optional east/west corridor loop and two similar2wave rooms separated40m, secret boss enabled remotely without an explicit clue; prior966checks validated mechanics, not natural pacing/readability. Primary design reference https://www.guardiantales.com/?lang=en (environment interaction leading to hidden paths/rewards), https://www.nintendo.com/us/store/products/guardian-tales-switch/; exact local spatial/time targets are proposed ProjectVNG tuning, not Guardian Tales specifications.
Implementation: directly edit saved Basement GridMap cells/nodes, remove old optional loop and cluster one shortened finite-wave combat chamber +one compact mechanism chamber near the existing main-route junction; B1 lever, B2 two nearby seals. Keep old main rooms/bosses/transitions/checkpoint/NPC/tutorial/story nodes and persistent IDs. Existing b1/b2_annex_2 becomes the mechanism-completion flag and retains its unique reward ID; existing completed saves remain completed with no extra loot. Other optional combat becomes one differentiated wave, not two repeated waves. Secrets move adjacent to their host, with clue/eligibility feedback; arena west of compact cluster preserves Slime2phases/B2Executioner. Explicit fast return after secret-boss victory and local next-objective guidance/cues, no auto-solving or secret spoilers/minimap feature. Preserve current incoming B1 hand-painted floor/wall delta exactly and document its reused connector purpose.
AC before implementation: optional travel/junction->room reduced by>=40percent vs before from actual geometry; connectors normally2–4s at default8speed, any retained longer incoming connector has an explicit return purpose/cues; no main boss bypass, optional fight/puzzle/secret distinguishable, one interaction goal at a time, clear label/physical gold next-door cue after main clear. Actual F lever/seals immediately animate/open their nearby reward/secret prerequisite; no early/double/dead/busy solve; persistence/old completed flags/partial death/save-load exact loot once. Secret/boss discovery remains optional; physical collision/walls/bounds/navigation/AI gates hold, shortened rooms grounded, both secret bosses unchanged; nearby secret clue triggers when its condition changes, return only after bossclear and after native loot available.
Checks: isolated distinct-user rendered actual main+optional physical movement/gates/fights/F mechanism/vault/boss/return/checkpoint/death/disk save and native scene edit-save; source diff/save-ID/incoming-cell invariants, actual screenshots main objective/lever/seals/door cues; existing wave/story/boss regression adapted only for obsolete positions/counts. Need human newcomer playtest to establish5s next-door recognition and fun; agent fixtures/metrics cannot claim it. Natural balance/campaign/devices/independent review remain unverified. No existing Basement/library generators, new map generator runs, original libraries/shared Player/AI/GameManager/HUD edits, production saves, cache hand edits/discard, commit/push/publication. Planned files: basement_1/2.tscn; new local basement_compact scripts/resources/scenes for mechanism room, interactive controls, route objective, return passage and one-wave optional configs; local secret clue API; affected focused fixtures and docs/basement-expansion-editing.txt, task/validation/cumulative records/evidence.

N190 review steering before additional map edits: user supplies first-room playtest review and authorizes all remaining issues after Basement. Add bounded B1 first-combat Room2 usable floor reduction from old rectangle to24x16m enclosure (about half old32x24 footprint), connected existing gate vestibules, tighter20x12 trigger, repositioned spawn markers and instance-only0.65scale crypt decor/torches. Preserve room2 reward/clear IDs, existing incoming painted connector outside this rectangle and other main rooms. Verify native first-room spawn/spacing/locking/clear/path/story with rendered fixture; subjective enjoyment still needs newcomer review.


## N191/N192 — Remaining first-room playtest review (2026-12-04, before implementation)
User explicitly chooses all remaining issues after Basement. N190 smaller first-combat enclosure/objective/layout verified separately. N191 Bao UI: current inventory equip/use actions appended after long descriptions in ScrollContainer; fixed5column grid may force overflow, Q label lacks gameplay context. Reproduce baseline then pin primary equip/use actions above a separately scrolling description, responsive grid/wrapping, explain assigned quick-item Q and close/Esc, retain potion/enchant/old footer rules. Official Google Fonts Noto Serif heading and Noto Sans body, OFL1.1/Vietnamese coverage verified at google/fonts ofl/notoserif and ofl/notosans (METADATA.pb/OFL.txt); preserve licenses/provenance.
N192 Bao presentation/controls: rightmouse is parry, currently bakes in default sword; nonlegacy use idle body/equipped guard pose, unchanged parry timing/source/status/cleanup. HoldingJ/leftmouse and keyboard target-assist already implemented; verify actual input and improve explicit help, no redundant remap. Investigate Foxy prop/head clipping with actual collider/visual/render evidence and local geometry fix; preserve existing foot-anchored player sprite. Audit enemy tactics/contact feedback before tuning; incoming enemy scene edits preserved.
AC: real menu equip/use visible without scrolling long text, no overflow at landscape/square/portrait, Vietnamese glyphs/readable themed UI, actual buttons/keyboard close/pause and potion/enchant regressions pass. Five weapon forms actual rightclick guard uses equipped art, no default sword baked into nonlegacy, correct parry/cooldown and clean pose restoration; real heldJ repeats without clicking, native contact/dodge and collision/occlusion checked. Identify static findings vs runtime observations and subjective fun still requiring human review. Direct user authorization covers Bao/Duy/Lam-Quan integration; no independent named owner agreement claimed. No map/library generators, production saves/cache hand edit/discard, Web export/publication/commit/push. Exact files/results/limits appended cumulatively.


### N190 final map state — implemented and controlled-runtime verified (2026-12-04)
Compact main-preserving exploration: one mixed optional wave +nearby B1 lever/B2 two seals, adjacent vault clues/boss walls, explicit post-victory F shortcut, next-main-objective/gold cue. First B1 combat footprint768->384m2 with tighter trigger/spawns/decor. Existing main story/room/boss/checkpoint/reward IDs retained. Incoming181painted floor/64wall changes and7wall removals compare exactly true.
Final native assertions: 788passing, all final lanes0failure/0SCRIPT ERROR; compact182, edit/safety19, Slime71, waves501, story15. Native default8speed measured junction->room2.2s B1/3.5s B2; fight-to-mechanism connector1s each, including fixture overhead. These are local measured routes, not a human next-door-recognition or fun study. Disk-save/death/partial seals/unique loot/shortcuts/main exits checked.
Historical parse/helper/blocked endcap/incorrect secret-gate-open assertion/fixed-step timing units, interrupted D: disconnection, old stun timing/late spawn-spacing observations and Dialogic synthetic interruption race recorded separately. Final source behavior has not been accepted by independent reviewer; natural fullcampaign/difficulty/performance/devices/Web remain unverified. Existing UID/anchor/shutdown diagnostics remain. No shared Player/AI/GameManager/inventory/save-format edits for N190; no original library/generator/cache hand edit, production saves/export/commit/push. N191/N192 review UI/combat work remains pending and authorized separately.


## N193 — Meaningful compact crate puzzles (2026-12-04, before implementation)
User reports N190 lever/seals still too simple and asks for additional references. Investigated primary Guardian Tales support (green reset switch for box puzzles), Nintendo Echoes of Wisdom developer interview (consistent world interaction and experimentation), GDC Clara Fernandez-Vara Puzzle Writing Best Practices (provide needed information/feedback). Local design: B1 one crate, central obstacle, pressure seal reached by routing around the obstruction; B2 two crates through shared upper passage, farther seal must be served before blocking the nearer seal. Fixed5x5 room-local board, F pushes from the adjacent side, visible crate/stone/goal state, explicit Undo/Reset/hint controls and no item/HP costs. Same compact chamber bounds/main route/old clear+chest/boss prerequisites. No arbitrary timed button order or long backtracking.
AC: saved authored board/box anchors editable, logical push validated against board/walls/other crates and live actual player side; real static body moves with crate, no double input during tween, clear only all targets covered, visible target state immediately changes. Undo/restart recover corner mistakes, restore prior whole board not rewards; partial board persists across native death/disk reload, completed old b1/b2_annex_2 saves migrate to solved with no duplicated chest. B1 solvable >=4pushes and B2>=9pushes using independent BFS reference, invalid/blocked push/greedy order/undo/reset/actual F solved route and native collision rendered. Clues teach local rules; hints requested not auto-solution. Human difficulty/fun still unverified. Preserve N190 condensed geometry/two secret bosses/checkpoints, existing ownership/user edits and N191/N192 work. No map/library generators, shared combat/input/save-schema changes, production saves/cache hand edit/commit/push/publication.
Sources: https://gdtsasia.zendesk.com/hc/en-us/articles/54680037320601-Stuck-on-a-level-or-quest-now-what ; https://gdcvault.com/play/1013851/Puzzle-Writing-Best ; https://www.nintendo.com/en-gb/News/2024/September/Ask-the-Developer-Vol-13-The-Legend-of-Zelda-Echoes-of-Wisdom-Chapter-2-2659795.html . Exact boards and push counts are local design, not copied game levels or claimed Nintendo metrics.


## N194 — Reward chest art review (2026-12-04, before implementation)
User supplies screenshot and reports chest looks poor. Replace shared floor-clear reward chest presentation with existing KayKit Dungeon chest_gold glTF (local CC0 License.txt), a native hinged lid, restrained warm light/contact shadow and existing licensed pack chest-open sound. Same chest ID/unique roll/pending drops/save-before-animation/open duration; no loot/balance change or new blocking collider. Keep old Sprite3D node hidden for compatible callers; visual-only helper/prefab and narrow animation hooks. Applies native floor-clear chests wherever reused, including Basement/secret rewards and Castle: document integration. AC: rendered closed/open matches dungeon geometry and has grounded footprint, actual F opens once, lid physically changes, source/legacy save and pending rewards cannot reroll. Re-run native loot/wave/compact fixtures; aesthetic acceptance remains user review. No external assets/generator/cache edits/production saves/commit/push. Planned files: floor_clear_chest.gd/.tscn, dungeon_chest.gd/.tscn, chest visual fixture plus cumulative task/validation/evidence records.


## N195 — Room/area names in lower-left HUD (2026-12-04, before implementation)
User asks all room/area names to appear at the lower-left screen corner instead of world tags. Add a local presentation-only CanvasLayer prefab and editable named regions to Basement B1/B2/B3, Castle, Castle B2 and summit; use existing combat Trigger bounds where available, saved local bounds for puzzle/secret/sky areas, and actual visibility/floor height to prevent naming hidden secrets or wrong floors. Remove world nameplate/area-name tags from Basement and Castle B2 while retaining F/action/puzzle instructions. No encounter/AI/save/input/geometry or shared Stage API change. Boundaries: Lam/Quan local scene wiring and Bao UI, directly user-authorized; no independent owner sign-off inferred. AC before implementation: current name changes on entering/leaving actual region, lower-left HUD stays above hotbar/XP and within landscape/square/portrait viewport; hidden secret names do not leak, secret reveal enables actual name; dialogue/death/loading/menu hide name; one HUD per loaded stage, no stale previous-stage name. Inspect rendered screenshots and run focused region/HUD/native transition checks plus native Castle room regression. Records/every included file purposes/results/limits must be appended. No generators, production saves, cache hand edit/discard, commit/push.


## N190–N195 final implementation and selected native validation (2026-12-04)
[x] Compact Basement complete before remaining UI/combat work: first combat footprint768->384m2, compact differentiated optional encounter/puzzle/secrets/nearby existing bosses, explicit return and main next-objective cue. N193 supersedes N190 lever/two-seal interaction with crate boards (B1minimum4pushes, B2minimum9), facing-aware real F, native colliders, undo/green reset/requested hints, native death/disk persistence and completed-save unique reward migration.
[x] N191 review UI: official OFL Noto fonts/Vietnamese glyph coverage, fixed visible equip/use/quick-slot actions, separately scrolling descriptions, responsive columns, container-size feedback fix, explicit Close/Esc and contextual Q.
[x] N192 review control/presentation: right-click parry uses nonlegacy equipped weapon with neutral body and restores ordinary pose; J selects keyboard aim context and held-J real contacts verified. Existing repeat/contact feedback retained. Measured undersized beds/desk/boxes colliders fixed in two shared layout prefabs. Player pivot, core attack timings/damage/slash/ice shield, AI base and incoming enemy tuning preserved.
[x] N194 screenshot-driven chest replacement: existing local CC0 KayKit wood/iron model with smooth hinged lid, shadow/light and existing TomMusic sound;0.45s presentation/save-before-animation roll/pending loot/reward IDs retained in shared FloorClearChest (Basement/Castle users). Sound primary royalty-free game-use terms recorded; no new model/audio download.
[x] N195 latest request: names now stage-local lower-left HUD above hotbar in Basement B1/B2/B3, Castle two physical floors, Castle B2 and separate summit. Room/area tags removed, F/puzzle/mist action hints retained. Existing room bounds or saved custom regions, editable names, hidden-secret visibility/floor checks, pause/talk/death/loading suppression and correct Stage lifetime. Packed cell arrays in Castle/B3 compare unchanged.
[x] Selected isolated native rendered checks: compact213; crate/death/save/chest127; editing/safety19; Slime71; native waves501; story15; inventory actions/glyph14; native parry/heldJ/props65; potion/enchant/footer59; legacy grip/parry80; hinged chest4; six-stage area HUD45; Castle B2 rooms203; native timed stairs28. Total1444passing, selected exits0/zero failed assertions/zero SCRIPT ERROR/zero non-shutdown ERROR. Read-only BFS confirms4/9pushes;55runtime/test/asset source/trial hashes equal. GUI theme is the only declared source project-settings change; test custom-user isolation differs intentionally. No full campaign/human acceptance inferred.
[x] Incoming181floor and64wall additions/changes plus7wall removals preserved exactly. Incoming enemy scenes/NPC art/docs/output retained. Normal .uid/.import and managed source-editor cache changes retained without manual cache edits/discard; source Editor PID9212 remains open. No Basement/library generator, original mesh-library edit, production-save/settings test, export/publication/commit/push.
[ ] Human newcomer recognition, subjective combat enjoyment/puzzle difficulty, natural campaign/balance/performance, arbitrary future prop/map edits, real devices/controllers/touch/Web/Safari/export and independent owner/reviewer acceptance unverified. User authorization defines implementation scope, not teammate sign-off. Final summit content remains deferred.
Known diagnostics/history: BattleFX UID path fallbacks, cheat-menu anchor warning and existing shutdown ObjectDB/resource diagnostics remain (lane counts results.json). Historical fixture/import/timing/blocked path/D: disconnection and obsolete runner errors archived. Legacy weapon-combo-final produced131/157 (26fail) and called a private API already absent in unchanged HEAD weapon_attack.gd; it expects superseded hold-to-charge/aerial behavior. This is excluded from acceptance, temporary guard widening reverted; legacy suite still needs synchronization, not claimed passed. Focused current native input/contact/guard and80legacy grip checks passed. Inventory baseline4fail reproduced; source UI corrected, geometry expectations adapted for intentionally pinned actions. Old incomplete simple-seal state has no matching new board, while completed/save/loot IDs migrate intact.
Integration boundary: directly user-authorized Lam/Quan map and Bao UI/Player presentation; shared theme/furniture/reward-chest effects declared above. No independent named reviewer agreement invented. See docs/validation/review-usability-2026-12-04/README.md, results.json, hashes.json, incoming-invariants-final.json, asset-provenance.json, manifest.json and current editing guides.


### N196 final — inventory frames, icons and text aligned (2026-12-04)
[x] Header decorative strip is a real padded row; title/balance/Close contained, Close readable. Grid occupied/empty/farm cells use uniform88x88 bounds; anchored centered artwork and caption/count insets replace fixed coordinates. Names use ellipsis when needed; detail retains full name. Actions/tabs centered, redundant tooltips removed; key chips padded/centered, equal-height loadout headings preserve alignment beside Q. Loadout96px cells and tighter spacing retain complete stats without scrolling.
[x] Native rendered final alignment134/134 at1280x720,1836x935(user screenshot aspect),720x720,720x1280 across consumables/equipment/farm; real potion/enchant/footer59/59 and stage equip/use/Close/glyph14/14. Total207passing assertions, three final exits0, no failed assertions or SCRIPT ERROR. Inspected full-size final landscape and portrait/equipment/farm captures. Baseline reproduced84failed/98assertions; historical116/122 run used overly strict identical row widths; actual odd-width allocation differs0.5logical pixels and final test allows<=1 while requiring exact row height/top. This tolerance applies only loadout columns; inventory squares remain identical. Later complete-loadout visibility check also passes.
Files/purposes: ui/inventory_menu.gd — local inventory frame/layout/text repair preserving incoming N191; tests/inventory_alignment_check.gd and .tscn — guarded disposable native geometry/capture fixture; specs/001-integrate-basement-stage/tasks.md and validation.md — scoped task/evidence state; docs/project-changes-2026-11-14.txt — cumulative file/effects/results/limits record; docs/validation/inventory-alignment-2026-12-04/* — before-source snapshot, baseline/history/final raw logs and exits, before/final captures, source/trial hashes, results, README and manifest with per-artifact purpose.
Integration: Bao local InventoryMenu presentation only; existing shared ART API/textures/fonts, other menus, item/save/action handlers and incoming map/combat/NPC/cache changes preserved. User authorization recorded; no independent owner/reviewer or aesthetic acceptance inferred. No generators, production saves/settings, manual cache edit/discard, publication, commit/push.
Known diagnostics/limits: existing BattleFX invalid-UID path fallbacks and cheat-menu anchor warning remain in all lanes; exact diagnostics in results.json. Temporary D: disconnect delayed preparation/apply_patch (OS433), recovered; source matched initial snapshot before copy, three changed runtime/test files match tested hashes. The first interrupted new trial was not used for acceptance. Controlled desktop renders/clicks only; real mobile/touch/controller/Web/export, natural campaign and independent visual acceptance unverified. Existing already-running game must restart to load changed autoload code.
Evidence: docs/validation/inventory-alignment-2026-12-04/README.md and results.json.

### N197 final — required native practice and one sample wave (2026-12-04)
[x] Eight result-based basics replace the optional proximity board: actual3m movement, jump/land,3native melee hitbox contacts (spell/burn HP ticks excluded),>=1m dash, native guard stance, book/form/first skill/close, successful first spell cast, real F at existing start checkpoint. Persistent nonmodal HUD uses live bindings and progress; old main objective/arrows hidden only during incomplete B1 practice. Existing ? reference retained. Existing gate physically blocks walking/jumping; all packed B1 GridMap cells unchanged.
[x] After F only:1native finite wave with2existing Warriors+1Mage (incoming source5HP preserved), warning rings/5m safe batch positions, no training XP/loot. Actors belong to existing Room1/Enemies for native whole-room aggro/navigation; scene-local Onboarding owns start/completion, shared RoomWaveSpawner/AI/Room scripts unchanged. Hide dummy from autoaim during fight, restore after all native defeats, persist completion/open exit/resume normal route. A randomized retry originally exposed missing room ownership/idle actors; final actual room-membership/spawn and AI-motion checks pass twice.
[x] New flags dictionary resumes finished steps and retries sample wave on native death, checkpoint F captures learned skills, completed/old downstream saves bypass without relocking. Missing learned skill after pre-F rollback returns to book. Fresh3SP unchanged; only unprogressed legacy missing learning budget gets deficit to2total SP, no accumulating grant; allocated SP uses existing refund UI. No new input/AI/gameplay balance/save schema/global checkpoint rule.
[x] Selected native rendered evidence: practice66/66, edge8/8, existing native room-waves512/512, story15/15 =601passing assertions; selected exits0/no failed assertion/no SCRIPT ERROR/non-shutdown ERROR. Actual inputs/native book confirmation/skills/F, pause, gate jump collision, native death/rollback, disk load, no duplicate wave/reward, advanced-save bypass and live E remap verified. Landscape1280x720,square720x720,portrait720x1280 HUD bounds/captures. Sample actor defeats are controlled native lethal damage; not human combat balance acceptance. Source/trial8changed files +25dependencies match SHA256. Source Mage5HP synchronized into trial before final sample/wave runs; source prefab retained.
[ ] Compact map suite216/217,exit1 has prior Ossuary expected1/actual2wave mismatch; archived-before/current native probe confirms identical2wave resource +no puzzle spawner. This suite is NOT accepted as a full pass; incoming authored configuration preserved. Legacy opening_onboarding_check expects intentionally superseded optional3step/world-board/open-exit behavior and is not accepted/run. Natural campaign/balance/performance, physicalmobile/touch/controllers/Web/Safari/export, novice recognition/subjective fun and independent owner/reviewer acceptance unverified.
Files/purposes in this group: levels/level_1/basement_onboarding.gd — scene-local result-based tutorial state/HUD/step persistence/checkpoint/encounter/gate adapter; levels/level_1/basement_1.tscn — editable sample markers/provider/config referencing existing Room1/Enemies, all incoming paint preserved; levels/level_1/practice_wave.tres — one finite2Warrior+1Mage native composition; ui/practice_hud.gd — padded responsive one-task progress card, no pause/input ownership; levels/level_1/basement_compact/route_guide.gd — narrow B1 tutorial objective suppression atop incoming N190 file; tests/practice_wave_check.gd — full controlled input/state/save/death/wave fixture; tests/practice_edges_check.gd — physical jump barrier/menu/dialogue/rollback/remap fixture; tests/basement_wave_check.gd — two provider-enumeration filters for reward rooms, incoming checks preserved. specs/001-integrate-basement-stage/tasks.md +validation.md — task/AC/state/evidence record; docs/project-changes-2026-11-14.txt — cumulative required record. docs/validation/practice-wave-2026-12-04/* — README, source snapshots, native logs/exits, before/current invariant probe+fixture, UI/wave/gate captures, hashes/invariants/results, fixture history and per-file manifest.
Integration/ownership: direct user-authorized Bao local controls/tutorial presentation and Lam/Quan B1 gate/encounter integration, native Duy scenes reused without source AI/enemy edits. Shared Player/skill/input/checkpoint/save/RoomWaveSpawner/art/other menus preserved. User authorization is not named teammate/reviewer agreement. Existing managed caches/UIDs and incoming N190–N196 map/combat/NPC/UI work retained; no source generator/cache hand edit/discard, production save/settings, publication/commit/push.
Diagnostics/history: existing BattleFX UID fallback and cheat-menu anchor warning, native same-state FSM prints retained; exact final diagnostics in results.json. Fixture-only early eager-Player/autoload compile cascade, hardcoded E versus default U/throw E, invalid duplicate remap, pre-filter provider-parent nil assumption and missing sample room-aggro failure archived separately in fixture-history.txt/raw logs and excluded from acceptance. New distinct custom-user dir ArcanaWaveN87CompactN190PracticeN197. Evidence: docs/validation/practice-wave-2026-12-04/README.md,results.json,hashes.json,dependency-hashes.json,invariants.json,baseline-compact-invariant.json,manifest.json. Already-running game needs restart; New Game shows full flow, old progressed save bypasses.

### N198 final — damage accepted during hurt/stun; processing/death repaired (2026-12-04)
[x] Corrected native baseline63/76 reproduced13failures: Skeleton/Arcane/hurt-FSM/fallback discard independent hits, and stun can hold that hurt immunity. Actual native Player hitbox contact into hurt+stunned Skeleton had no HP loss. Further hits now apply HP damage without replaying/restarting flinch or removing stun; native DOT and explicit invincible/appear/dead guards preserved. Existing retaliation/no-stagger/committed boss attacks remain.
[x] Shared fallback/stun logical resume state prevents early physics release and permanently disabled physics in both orderings. Lethal stun hit restores original processing so queued native FSM Dead enters/completes. Newly reachable crab Dead cleanup repaired only actual CollisionShape3D paths and disabled property; existing animation/1s timer retained. No source Player hitbox/range/damage/animation/timing/input/map/save/asset/slash/ice-shield edits.
[x] Native rendered final reception130/130 +tactics39/39 +current combat65/65 +opening practice66/66 =300passing assertions, all selected exits0, no failed assertion/SCRIPT ERROR/non-shutdown ERROR. Verified actual first-click HP/contact, once-per-strike contacts, repeated hurt/stun damage, no flinch restart, status order/expiry, lethal/dead cleanup, invincible/appear/dead guards, native dash cancellation, burn, retaliation/boss/parry/input, tutorial sample wave/checkpoint/death/disk restore. Nine changed runtime/test files and21dependencies match source/trial SHA256. Player weapon_attack.gd and hit_area_3d.gd match exact before snapshots.
[x] First-contact distinction: all40ready first-click cases(5existing weapons×8directions,1.8mflat-floor target, prior recovery complete) pass before and after. Initial alternating misses were fixture clicks before prior combo-end cooldown; no first-hit geometry defect established. Timing retained, not claimed redesigned. Final native fixture checks first damage plus at-most-one contact per native strike rather than assuming every click maps to exactly one strike.
Files/purposes: scripts/enemy.gd — accept damage during fallback, share fallback/stun processing/animation resume ownership, release stun processing on lethal for native death; scenes/enemies/skeleton/skeleton.gd — accept hurt-state hits without flinch reset, preserve retaliation/death; scenes/enemies/arcane/arcane_enemy.gd — accept hurt/fallback hits, preserve invincible/appear/dead/commitment/enrage; scenes/enemies/crab/hurt.gd — additional HP damage with unchanged hurt timer and lethal transition; scenes/enemies/crab/dead.gd — three existing collision path/property typos corrected for actual death cleanup. tests/enemy_hit_reception_check.gd +.tscn — guarded rendered native input/damage/state fixture; tests/enemy_hit_tactics_check.gd +.tscn — isolated-user wrapper reusing unchanged tactics/weapon helper body. Normal Godot-generated UID sidecars, if present, are identifiers only and retained. specs/001-integrate-basement-stage/tasks.md +validation.md — scope/AC/status/evidence; docs/project-changes-2026-11-14.txt — required cumulative record. docs/validation/enemy-hit-reception-2026-12-04/* — before snapshots, raw baseline/history/final logs/exits, native stunned-melee image,40first-hit metrics, source/trial hashes/invariants/results, fixture-history, README and per-artifact manifest.
Shared-system effects/review boundary: directly user-authorized Bao contact diagnosis and Duy enemy receiver/status/death repair. Applies shared EnemyCharacter fallback/stun users, Skeleton Warriors/Mages, Arcane Wizards/Necromancer/legacy Executioner and legacy crab state users across stages; no new AI attack rule or prefab tuning. Existing native boss commitment/retaliation/parry and tutorial verification passed. User authorization does not imply teammate/independent reviewer agreement. Incoming N190–N197 maps/UI/tutorial/NPC/enemy scene work and managed source caches/UIDs retained; no generators/cache hand edits/discard, production save/settings/export/publication/commit/push.
Known diagnostics/history/limits: existing vendor BattleFX UID fallbacks/cheat-menu anchor warning and occasional FSM same-state prints retained; exact final diagnostics in results.json. Initial fixture paused uninitialized enemy FSM/current-animation getter, clicked before cooldown, overly strict contacts-per-click/cancelled pending state incorrectly, and one inferred WeakRef warning were corrected; full historical runs not accepted. Final cancellation uses native dash after Attack entry. Prior trial helper had unused widened guard; source copied into trial and final tactics39rerun, all dependency hashes equal. Controlled missing-hurt fallback uses only local animation-library duplicate. Legacy full weapon_combo suite not run/claimed passed. Natural campaign/human balance/performance/allterrain/range-occlusion combinations, physical controllers/mobile/touch/Web/export and independent review unverified. Existing combo recovery persists. See docs/validation/enemy-hit-reception-2026-12-04/README.md/results.json/hashes.json/dependency-hashes.json/invariants.json/manifest.json. Already-running game needs restart.


## N199 — Boss presentation, Castle B2 clearance and chest scope (2026-12-04; before implementation)
User explicitly requests: cleared room gates open; unified boss HP bars; camera focuses/zooms onto boss and shows one full native attack animation before combat; remove only ordinary combat-clear chests, retaining secret/puzzle chests (explicit user answer). Scope: shared BasementRoom reward classification, six existing boss scene identities, shared optional boss presentation attached by EnemyCharacter in actual Stage context, existing HUD adapters, Castle B2 tower gate/status and focused fixtures. Preserve all5 chamber requirement for summit; distinguish that global lock from Sanctum room gates, whose cleared flag must open physical colliders on clear/reload. Hypothesis: visually adjacent independent TowerGate at z=-2 versus Sanctum north gate z=0 makes completed-room exit appear locked; verify actual-scene state and traversal. No generator/painted floor changes, player timing/damage/slash/ice shield, encounter composition, secret/puzzle reward changes or production save/cache edits.
AC: normal room clear/reload produces zero combat chest; boss room exactly one using stable saved ID; authored secret/puzzle rewards and already-rolled pending loot retained. All six boss profiles use identical padded centered HUD and actual HP, no generic duplicate. Native intro zoom visibly frames boss, full attack sprite animation executes with damage/method tracks suppressed, no gameplay attack before completion, camera/control/pause restored on completion or teardown, existing dialogues and Fairy defeat retained. Test real native rendered B2 clear/reload/closed/open collision, six boss animations/zoom/damage safety, representative actual stage story integration and HUD responsive bounds, relevant existing boss/wave regressions. Ownership boundary: directly user-authorized Bao UI/camera integration, Duy boss lifecycle and Lam/Quan room/gate/reward adapters; independent named owner/reviewer agreement remains unverified. Preserve incoming N190–N198 changes.
State: implementation/verification pending; no commit/push/publication.


## N200 — Enemy dash/attack warning art (2026-12-04; before implementation)
User explicitly asks to improve Warrior dash warnings and similar indicators because they resemble debug graphics. Preserve existing0.45s/0.65s anticipation, direction commitment, lane dimensions, dash speed/duration, attack/hitbox/damage/stun/cancel rules. Replace solid BoxMesh warning with shared styled hollow lane, directional chevrons, dim interior and progressing warm rim; add restrained nearest-filtered existing pixelfx rune-circle charge at actor pivot. Polish shared boss ring/sector/lane edging while retaining extent. Preserve slash and existing ice shield. Direct user-authorized Duy presentation/Bao readability integration; no named reviewer sign-off inferred. AC: native before/after Warrior/boss captures; locked direction, owner windup progression/status/pause freeze, expiry/cancel without orphan VFX, existing timing/physical movement/damage checks pass. Installed pixelfx skill/catalog inspected and existing candidates rendered; warm rune-circle export with MIT retained, no upstream source edits. Planned files: enemy_tactics.gd,boss_telegraph.gd,assets/effects/pixelfx/arcane/rune-circle exports/license/provenance, focused fixture and required task/validation/cumulative records. Implementation/verification pending.


### N199/N200 implemented and selected native validation — 2026-12-04
[x] Cổng trong ảnh được tái hiện: Sanctum đã clear, ba cổng phòng mở; TowerGate độc lập vẫn khóa do chưa đủ5 phòng và chỉ cách Gate_N2m. Dời TowerGate ra z=-10/cách10m, hiện số phòng/tên còn thiếu và trạng thái mở; giữ điều kiện clear cả5 phòng. Native probes xác nhận cửa phòng thông, khóa toàn tầng còn chặn khi thiếu và thông khi đủ, reload/death/route vẫn đúng.55 mảng painted GridMap giữ nguyên từng giá trị.
[x] Sáu boss hiện có chung frame HP vàng/tím, tên/phase/HP thật, tránh trùng thanh mob. Intro đợi hội thoại/phòng đủ điều kiện, cho native gravity hạ boss xuống sàn trong khi giữ AI; zoom vào alpha-bounds của toàn hoạt ảnh đánh, che HUD/player khi trình diễn, chạy đủ attack sprite frames nhưng vô hiệu non-value tracks của bản clone; trả chính xác camera/control/pause/visibility/invincible rồi mới giao chiến. Animation/callback gốc không bị sửa. Fairy không lặp intro cũ, giữ nguyên defeat/story/chest. Abort khi actor bị tháo dỡ nhả đầy đủ pause/camera.
[x] Không tạo rương thưởng clear ở phòng quái thường, kể cả restore; boss vẫn một chest cho mỗi stable reward ID. Giữ secret/puzzle/direct authored chests. Static ClearPortal áp dụng cùng chính sách; legacy integrated EnemyZone floor chỉ thưởng nếu chứa scene boss. Native save đã roll của phòng thường vẫn phục hồi item chưa nhặt, không reroll/nhân bản. Không sửa schema hay loot/balance.
[x] N200: bỏ solid dash BoxMesh; lane có viền vát, nền mờ, ba mũi hướng sáng dần, charge rune pixel ấm; ring/sector thêm nét khắc/lớp sáng. Pixelfx existing rune-circle exported with palette/seed/light only; MIT/frame timing/pivot retained, no upstream authoring. Giữ nguyên hướng cam kết,0.45/0.65s anticipation, dash speed/duration, native collision/damage/parry/stun/cancel. Slash/ice shield không đổi.
[x] Selected native rendered tests: six-boss presentation99, gate/legacy loot18, actual Castle+B3 story20, Slime71, Castle boss70, B2 waves/secrets/traversal/death198, Basement waves/reload512, crate puzzles/loot/death127, native enemy tactics39, actual-floor cue visuals10 =1164passing;10selected exits0,0failed assertion,0SCRIPT ERROR/Parse Error/ERROR. Landscape/square/portrait HUD bounds; actual native camera/physics/input checks and full attack pose/time metrics.32changed runtime/test/art/license/metadata files match trial SHA256; source/trial +painted-cell invariants recorded.
[ ] Natural full-campaign balance/performance, physical phones/controllers/Web/export, human aesthetic/newcomer acceptance and independent owner/reviewer agreement remain unverified. Legacy integrated EnemyZone reward path parsed/classified but not a natural full legacy-floor run. Direct user authorization covers Duy enemy/boss, Bao UI/camera and Lam/Quan map/reward adapters, not teammate sign-off.
Known history/diagnostics: existing BattleFX UID path fallbacks, cheat-menu anchor warning and native same-state prints retained, listed per selected lane in results.json. Early camera crop corrected by native opaque attack-frame bounds; original Nightborne above-floor spawn now lands without AI. Two failed story probes placed Player outside RoomC; in-bounds approach corrected and explicitly checked, no authored boss transform changed. Historical failed logs are not accepted. Existing source Editor/caches/UIDs and incoming N190–N198 changes retained; no generators, manual cache edit/discard, production saves/settings test, export/publication/commit/push. Existing running game must restart to load changed scripts.


## N201 — Original Dark Fairy boss style, visible melee reach, hidden parry weapon (2026-12-04; before implementation)
Explicit user screenshot/review asks to redesign boss entrance name/HP like original Dark Fairy, repair apparent slash-animation/hitbox mismatch and hide weapon during parry. Direct user-authorized Bao combat/UI and Duy boss presentation adapter; no named independent reviewer agreement. Preserve N190–N200 ownership/incoming work, boss full native attack showcase/dialogue/defeat/room rewards, native attack window/range/damage/input/status balance. Inspect original DarkFairy cinematic/scene from HEAD: centered health texture plus plain name, purple BOSS ENCOUNTER subtitle/large dark title and cinematic accents. Replace menu-like gold/purple panels with that boss-specific style; keep responsive safe positioning. Hypothesis from source: melee VFX adjusts transparent rows for width but fixed crop X leaves opaque blade shorter than true depth during active frames. Measure original bitmap core coverage before implementation; tighten both opaque blade axes through UV crop only, without editing slash bitmaps/scenes or ice shield. Use paired existing blade suppression for all parry phases and restore safely on exit/cancel/death; retain neutral body for equipped weapons to avoid baked unrelated starter sword.
AC: native rendered before/after all six bosses share original Fairy health textures/name treatment and readable purple cinematic title, no decorative menu frame/numeric clutter; full intro/combat/camera restore unchanged. Actual five weapons/eight aim directions and enchanted reach: bright visible slash width/depth reach true box edges within small transparent fringe across active animation samples; edge targets receive native damage, outside broadphase do not, one contact per strike/cancel/pause preserved. Actual right-click parry hides held weapon in window/recovery/success, restores on ordinary exit/attack transition/death and respects other suppression owners; mechanics/damage/parry timing unchanged. Standalone disposable Godot/custom-user directory only; no source cache edits, production saves, generators, commit/push. Planned files: common boss HUD/presentation +new title control, melee_range_vfx.gd UV mapping, parry.gd and focused fixtures/expected intentional UI updates, required cumulative docs. Implementation/runtime verification pending.


## N202 and N201 color clarification — 2026-12-04; before implementation
User adds: current floor/room plaque smaller and flush to lower-left, left of skill bar; boss title/health colors should follow each boss. N202 presentation-only ui/area_name_hud.gd: compact96logical-pixel maximum, smaller6/8font, tight padding, actual MenuShortcuts/SkillBar screen bounds for bottom alignment and available width, ellipsis for long labels instead of growing into controls. Preserve all discovery/region/name selection/hide and Stage lifecycle rules. Verify six-stage original area semantics plus actual nonoverlap/left margin/bottom alignment and landscape/square/portrait screenshots. N201 palette data in BossCatalog: Fairy lavender, Bringer muted violet, Nightborne blue-violet, Slime amber-red, Executioner blood-red, Necromancer green. Same palette for entrance accent and HP fill; retain original native HP frame/empty texture. Recolor only red fill pixels with a local CanvasItem shader so gold border is preserved; no source art edits. Files added: ui/area_name_hud.gd, scripts/boss_catalog.gd, ui/boss_health_fill.gdshader, targeted fixtures and docs. Direct user-authorized Bao local HUD/Duy boss art integration; independent reviewer/human appearance acceptance not inferred.


### N201/N202 final implementation and selected native verification — 2026-12-04
[x] Boss entrance redesigned from original Dark Fairy typography/palette: large dark name, BOSS ENCOUNTER subtitle, angled accent banner with fade; menu-style panel removed. Shared HP uses original healthbar_full/empty assets with plain white name/phase and no extra numeric block. Explicit latest user color clarification: Fairy lavender, Bringer muted violet, Nightborne blue-violet, Slime amber, Executioner red, Necromancer green; each entrance/HP pair shares BossCatalog color. Native gold rim/black empty retained. Actual rendered GPU hue checked on all6bosses; original full native attack showcase, dialogue/defeat/control/camera lifecycle preserved.
[x] Screenshot reach discrepancy reproduced: fixed crop left bright blade occupying62.5–84.1% of physical hitbox depth in frames1–11. Added per-frame X crop alongside existing Y crop; final bright depth93.2–94.9%, width>=90% across40actual5weapon×8direction cases, enchanted reach, all11bright frame samples. Native B1 far-edge targets damage exactly once and outside targets remain undamaged for all5weapons. Core weapon_attack.gd and melee shader byte-identical to before; original slash scenes/bitmaps clean against Git; no geometry/range/window/damage balance change.
[x] Parry now uses neutral body (no starter sword baked into sprite) and existing balanced suppress_blade owner through window/recovery/success. Actual right-click5weapons, success protects HP, timeout restores weapon, independent hide owner survives cancellation, success->attack restores held weapon, native lethal recovery exit releases suppression. Mechanics/timing/cooldown unchanged.
[x] Current floor/room plaque smaller: max96logical px, fonts6/8, tight padding/ellipsis,4px from left. Aligns bottom with actual Player/Hud/MenuShortcuts and stays left of all skill/menu controls; deferred resize and existing HUD scaling handled. Original six-stage region/floor/secret/talk/pause/lifetime rules retained. Native1280x720,720x720,720x1280 bounds/nonoverlap/captures inspected.
[x] Final selected native rendered checks: boss presentation/palette129; width/depth/range/pause/cancel338; current combat/parry70; physical edge/parry lifecycle31; six-stage area51; Castle+B3 dialogue/showcase/defeat20; native Slime71 =710passing assertions,7exits0,0failed assertion,0SCRIPT ERROR/Parse Error/ERROR.15changed runtime/test source files match disposable trial SHA256. Distinct ArcanaWaveN87CompactN190BossN199CombatN198N201 user dir/fixture saves; no production saves/settings used. No generator/cache hand edit/discard, export/publication/commit/push.
[ ] Human visual/newcomer acceptance, natural full campaign/balance/performance, physical mobile/touch/controllers/Web/export and independent named reviewer/owner sign-off remain unverified. User directly authorizes Bao combat/HUD and Duy boss presentation integration; no teammate agreement inferred.
History/known diagnostics: existing BattleFX UID path fallbacks/cheat-menu anchor warning/native same-state messages retained; selected per-lane diagnostics in results.json. Historical new-fixture duplicate mesh declaration, Stage/Hud lookup despite native Player-owned HUD, first camera read after normal follow, and discarded actor feedback callbacks are archived; final corrected lanes pass. First fill shader sampled red twice; visual inspection exposed red-only output, vertex modulation fixed and all6GPU hue checks added. No production callback/timing changes to hide fixture diagnostics. Current source Editor/cache/UID and all incoming N190–N200 work retained. Existing running game needs restart to load changed scripts.


## N203 — Dark Fairy unlocks Basement annexes and reverse exploration route (2026-12-04; before implementation)
Direct user requests new B1/B2 map regions inaccessible until defeating Dark Fairy, dungeon-change announcement after victory, new B3 -> B2 annex and B2 annex -> B1 annex passages. Lam/Quan map-local implementation plus existing BasementStory presentation interface authorized directly; no independent named owner/reviewer approval inferred. Preserve all incoming dirty work, original main route, bosses/combat/reward/save IDs, source caches and painted GridMap arrays. Use actual bsm3_boss completion, not early defeat dialogue flag (cinematic still pending). Add independent physical ten-metre-high connector seals, reveal F stair passages only after completion, reciprocal returns and stable spawn IDs. No shared GameManager/Player/enemy/save schema edits. New local authored stairs and scene adapters, no map/library generator execution or runtime cell rewrite.
AC before implementation: main B1/B2 progression remains playable; main-room clear cannot open annex seal; walk/dash/jump cannot cross sealed connector; no stair visual/prompt/F transition before actual Fairy completion. Native Fairy defeat/cinematic then persistent announcement: dungeon changed and B3 -> B2 -> B1 exploration opened; announcement once only, interrupted dialogue retry. All four F passage directions load correct scene/safe annex spawn, preserve HP/progress/checkpoints, no automatic bounce; old completed bsm3_boss saves unlock without replaying fight, intro-only/early defeat flag insufficient. Existing annex fights/puzzles/secrets/loot unchanged; correct main exit/story route preserved. Checks planned: source diffs/painted arrays/source-trial hashes; isolated custom-user rendered native collision/movement/F/scene transition/Fairy terminal damage/cinematic/announcement/disk reload and selected story/annex regression. Natural campaign/newcomer readability/devices/performance and independent acceptance remain unverified. Implementation pending.


### N203 final implementation and selected native validation — 2026-12-04
[x] New B1/B2 annex connectors remain physically sealed until actual bsm3_boss completion, independent of ordinary room gates. Early story_dark_fairy_defeat/main-room completion cannot unlock them. B1 widened12m seal covers incoming painted approach; inherited10m barrier blocks elevated-body traversal.
[x] Native terminal Fairy damage -> original defeat story/cinematic -> completed room and single boss chest -> Vietnamese dungeon-change announcement. Seen flag persists only after story_done; interrupted dialogue stays unseen and retries. Four hidden-until-victory F stairs implement B3 -> B2 annex -> B1 annex and both returns. Safe spawns3m off trigger; native health/floor checkpoint preserved, no automatic bounce. Existing completed bsm3_boss saves unlock immediately. Postboss guide describes exploration/new stairs instead of obsolete main exit.
[x] Selected Godot4.7.2 rendered checks52focused +19edit/safety +127native puzzle/loot/death +512main-route waves/reload/teardown =710passing,4exits0,0failed assertions/SCRIPT ERROR/Parse Error/ERROR. Final stairs fit corridor; actual F approach/announcement images inspected. Native linear collision/elevated-body sweeps checked; no natural manual jump/dash playthrough implied.14runtime/test source/trial SHA256 pairs match. All20incoming painted GridMap arrays across B1/B2/B3 retain exact values; original room/boss/reward IDs preserved.
[ ] Natural full campaign/newcomer understanding/performance, physical devices/controllers/Web/export, full Slime/legacy compact suites, independent named owner/reviewer agreement and dedicated death immediately after Fairy unlock remain unverified/not rerun. Existing puzzle suite covers native death/reload. Human aesthetic acceptance not inferred.
History/diagnostics:9existing warnings per selected lane (BattleFX UID path fallbacks and cheat-menu anchors); no selected script errors. Wrong --script launch of Node wave fixture failed before tests; corrected .tscn run passed512; historical log retained/excluded. Initial oversized stairs corrected after image inspection. D drive I/O/disconnection interrupted final sync; user reconnected, final files recopied and hashes matched. Documentation helper syntax corrected before record generation, no runtime change. No generators/library edits, source cache hand edits/discard, production saves/settings, shared GameManager/Player/enemy/save-format implementation edits, export/publication/commit/push. Running game needs restart to load changed scripts.
Direct user authorization covers map-local progression and existing story/guide adapters; no independent owner approval invented. Exact files/purposes/evidence: docs/validation/dark-fairy-annex-2026-12-04/{README.md,file-purposes.json,manifest.json,results.json,hashes.json,invariants.json}.

## N204 — Evolved skeleton art and readable player parry (2026-12-04, before implementation)
Direct user requests skeleton_grandwarrior and skeleton_grandmage based on the two native skeletons, bigger/more imposing equipment, and a rebuilt player parry animation. Duy enemy art/variant scenes and Bao player presentation directly user-authorized; no independent teammate review claimed. Preserve all incoming dirty changes including N203, base skeleton stats/AI, source caches and production saves. Scope: two transparent generated animation sheets with five native states, separate reusable variant scenes using existing skeleton AI; introduce limited variants into the optional B2 encounter if compatible. No auto-evolution/progression system or new combat rules inferred. Player parry uses equipped weapon with animated raise/block/deflect/recover and neutral unarmed body, preserving current timing/damage/invulnerability/cooldown and independent visibility owners.
AC: both named assets visibly distinct, larger native silhouette, heavy Warrior armor/weapon and layered Mage robes/pauldrons/staff; valid idle/walk/attack/hurt/death frames, foot anchor, native once-only attack/cast callbacks, hurt/freeze/parry/death cleanup. Native scene/resource loading and optional wave counts/IDs intact. Parry readable in four facing directions and five equipment types, pause holds pose, miss/success/attack cancel/death restore pose and visibility without leaks. Checks: generated image/alpha/grid inspection, rendered isolated native variant animation/combat and player parry fixture, relevant existing combat regressions; new art and timing human acceptance remains pending. No map/library generators, production saves, source cache hand edits/discard, publication/commit/push. Planned files: assets/monsters/skeleton/evolved/*, scenes/enemies/skeleton/skeleton_grand{warrior,mage}.tscn plus animation resources; scenes/player/parry.gd and weapon/floating_blade.gd; optional B2 wave resource; focused tests and active task/validation/cumulative records, docs/art/skeleton-evolution-2026-12-04 and docs/validation/skeleton-parry-2026-12-04 evidence. Implementation pending.

## N205 — Remove superseded control-reference overlay (2026-12-04, before implementation)
User explicitly requests removal of the old guide because the new guide already exists. Bao UI/onboarding directly authorized. Static identification: ui/hud.tscn mounts GuideLayer/ControlGuide using ui/control_guide.gd, the large HƯỚNG DẪN card and reopen ? shown in N204 native captures. Current new guide is B1 result-based basement_onboarding.gd plus practice_hud.gd, finite practice wave and checkpoints. Scope: remove only legacy HUD resource/node subtree and obsolete onboarding auto-close loop; retain dormant script/incoming work, new lessons/state/save keys, mobile input, prompts, pause/inventory/book and route objective. AC before editing: no old card or ? on actual Player HUD across scene loads; new practice HUD/lesson progression, sample wave and checkpoint remain functional. Verify native instance absence plus existing practice/wave/edge fixture, inspect final screenshots; no natural campaign/mobile device/independent reviewer acceptance implied. Planned files ui/hud.tscn, levels/level_1/basement_onboarding.gd and focused fixture assertions/active records/cumulative ledger/evidence. No generators/cache hand edit/discard, production saves, commit/push/publication.

## N206 — Raise current objective and reduce normal-hit rage (2026-12-04, before implementation)
User requests objective directly under HP/rage and approximately10rage per successful attack. Bao player/HUD and stage-local route presentation directly authorized. Preserve current incoming Player/route-guide changes, N204/N205 and ownership boundaries; no independent approval inferred. Static source: route_guide label hardcodes logical y80 leaving obsolete help-card space; _on_attack_hit grants12.5base rage per native successful contact. Scope: anchor existing objective to actual canonical Player/Hud/RageMeter bounds across CanvasLayers, retain objective rules/new practice ownership; change normal melee contact base gain12.5->10, preserve existing once-per-target-per-strike contact gating, skill gains/Arcana bonuses/max100/ultimate requirements. AC: objective immediately below bars with matching left inset, resize/wrapping/in-viewport/nonoverlap at landscape/square/portrait; actual successful normal contacts grant10 each, misses0, cap100 and existing blessing limits retained. No new global layout/progression/save rules. Planned route_guide.gd, player.gd, focused native objective/rage fixture, affected Arcana expectation and task/validation/cumulative/evidence records. Checks rendered native actual B1/B2 layout/screenshots and real held attack hits/cap/miss; unchanged skills and physical devices remain separate. No generators/cache hand edit/discard, production saves, commit/push/publication.

### N204/N205/N206 final implementation and selected native verification —2026-12-04
[x] Two workspace-bound built-in ImageGen transparent40frame sheets skeleton_grandwarrior/grandmage, imposing heavier equipment/larger silhouettes,5native animation states; inherited reusable scenes with original AI/stats/colliders/impact callbacks. B2 optional SealedArchive now2Grand Warriors+1Grand Mage+1duelist, same4actors/one wave/room IDs/boss-only chest and one native Arcana offer.
[x] Parry now raises current equipped weapon across front over0.07s, confirmed deflection then return; neutral body brace and all exits restore pose. Existing timing/invulnerability/cooldown/input/other hide owners preserved. User explicitly confirmed equipped-weapon block direction.
[x] Legacy HƯỚNG DẪN card and? removed from live HUD; new B1 practice retained. Existing objective anchors4logical pixels under actual RageMeter with matching left inset, resize/wrap; normal successful melee contact grants10base rage (was12.5), miss0/cap100, existing skill gains/Arcana bonuses retained.
[x] Seven selected rendered Godot4.7.2 lanes:132skeleton+720pose+34edges+70combat+24B2+67practice+40objective/rage=1087pass,7exits0,0failed assertion/SCRIPT ERROR/ERROR.23source/trial SHA256 pairs equal, scoped diff check passes. Actual10melee hits measured10/20/.../100; misses0/Fury+5and cooldown preserved. Six B1/B2 landscape/square/portrait objective layouts inspected. Earlier six lanes precede additive N206 objective/base-rage edits, whose affected boundaries are covered by final40checks.
[ ] Human aesthetic/newcomer acceptance, natural campaign/balance/performance, physical devices/controllers/Web/Safari/export and independent named owner/reviewer agreement remain unverified. Visual variants add no automatic evolution/new AI/stats. Entire old Arcana book fixture not rerun; related expected values updated and actual contact/Fury boundary tested.
Known history: helper Python alias/PowerShell array arithmetic, fixture Image inference/uninitialized FSM/full-canvas comparison, initial downward guard angle, premature fixed B2 spawn wait/obsolete normal chest assertion and GPU-capture recovery timing. Corrected fixture/presentation; production spawner/rewards/timing not changed to satisfy tests. Historical logs/exits retained/excluded. Existing BattleFX UID fallbacks/cheat-menu anchor/same-state diagnostics retained in results.json. New normal Editor import/UID sidecars retained; incoming caches preserved without hand edits/discard. No generators/production saves/settings/export/publication/commit/push. Running game needs restart.
Direct user authorization covers Duy enemy-art integration, Bao player/HUD and existing route presentation; no independent approval invented. Exact file purposes/results/history/limits/evidence: docs/validation/skeleton-parry-2026-12-04/{README.md,file-purposes.json,manifest.json,results.json,hashes.json}. Full built-in prompts/read-only art analysis/authoring: docs/art/skeleton-evolution-2026-12-04/.

## N207 — Evolved Solar/Lunar wizards (2026-12-04, before implementation)
User requests the same evolved-asset treatment for both existing wizards, emphasizing day/night and moon/sun in their design. Duy enemy art/variant scenes and existing finite encounter references directly user-authorized; no independent owner/reviewer acceptance inferred. Preserve N204–N206, all incoming dirty work, native AI/stats/day-night phase profiles, collisions/rewards/room IDs and source caches. Scope: two new transparent animated sheets, wizard_grandsolar based on red EvilWizard1 caster with golden sun-disc/ray equipment and ivory/crimson robes; wizard_grandlunar based on violet EvilWizard2 staff duelist with silver crescent/night-blue/star motifs. Distinct evolved silhouettes and heavier equipment; five Solar states, six Lunar states including existing attack2. Separate inherited scenes and libraries, retain original state durations/impact callbacks; limited existing B2 encounter references so both are playable without changing counts or bosses. Design theme does not introduce phase-exclusive spawns, new abilities, automatic evolution or world-clock rules.
AC before implementation: visibly recognizable sun/day and crescent/moon/night shapes in sprite-scale native renders, consistent equipment/identity, transparent full sheets with no clipped neighbors, complete native idle/walk/attack[/attack2]/hurt/death frames/foot anchors. Native caster projectile/zone and both staff attacks fire once at original impact; freeze/hurt/parry/death and existing day-night kind/profile still work. B2 native spawn/gates/completion/reload and N204 skeleton mix preserved with same total counts/room IDs/rewards. Checks: read-only alpha/grid analysis, scoped source diffs, isolated distinct-user rendered native scene/animation/combat/phase and actual encounter checks, final screenshot inspection. Human art acceptance/natural balance/devices separate. Planned files assets/monsters/arcane/evolved/*; scenes/enemies/arcane/wizard_grand{solar,lunar}.tscn and *_anims.tres; bounded B2 wave references, focused fixtures, docs/art/wizard-evolution-2026-12-04 and docs/validation/wizard-evolution-2026-12-04 plus active task/validation/cumulative records. No map/library generators, production saves, cache hand edits/discard, publication/commit/push.

### N207 final implementation and selected native verification —2026-12-04
[x] New workspace-bound wizard_grandsolar/wizard_grandlunar built-in ImageGen transparent sheets40/48frames: readable gold sun-ray crown/armor/disc/scepter vs silver crescent diadem/shoulders/night-blue/violet robes/moon staff. Separate inherited scenes and5Solar/6Lunar states preserve nativekind/AI/stats/colliders/XP/durations/callbacks0.625/0.555556s. Integer crop/alpha bounds/foot anchors; visible silhouette approximately25percent taller. Existing day/night profile/no-heal rules retained; no new clock/spawn/evolution/ability rules inferred.
[x] Main B2 regular resource replaces only two wizard refs, retains3/4/6counts/three waves/native skeletons and13total actors including1Solar+2Lunar. Optional B2 changes old duelist to Lunar, keeps N2042Grand Warriors+Grand Mage and4actors/one wave. Actual native gates/deaths/original clear IDs/one Arcana offer/boss-only chest policy/reload preserved. No map geometry/boss/save schema edits.
[x] Three rendered Godot4.7.2 native lanes126wizard+26mainB2+24annex=176pass,3exits0,0failed assertion/SCRIPT ERROR/ERROR. Native comparison/cast/two staff attacks/dungeon screenshots inspected. Runtime Solar2.391m vs1.925m and Lunar3.800m vs3.040m. Source/trial SHA256 matches recorded. Distinct N207 custom user dir/fixture saves; no production data.
[ ] Human art/newcomer acceptance, natural campaign/balance/performance, physical devices/controllers/Web/Safari/export/full natural day-night campaign and independent named owner/reviewer agreement remain unverified. Existing spell VFX unchanged; variants preserve native mechanics. Raw PNG near-transparent edge RGB may appear in some previews; native inherited alpha cut0.2 excludes it in inspected renders.
Known history/diagnostics: one Solar built-in alpha-cleanup edit after initial red low-alpha RGB noise; Vector3 text constructor corrected before import. No selected native errors. Existing BattleFX UID fallbacks/cheat-menu anchor/debug messages retained. Normal Godot import/UID sidecars preserved/copied when absent; incoming caches and all N204–N206/other dirty work retained. No source cache hand editing/discard, map/library generators, production saves/settings, external asset downloads, export/publication/commit/push. User directly authorizes Duy art/native encounter integration; no teammate agreement invented.
Exact file purposes/results/hashes/diagnostics/evidence: docs/validation/wizard-evolution-2026-12-04/{README.md,file-purposes.json,manifest.json,results.json,hashes.json}. Built-in full prompt set/read-only authoring/alpha inventory: docs/art/wizard-evolution-2026-12-04/. Running game needs restart/import to load new references.

## N208 — Replace Castle/Castle B2 basic mobs with stronger evolved combat variants (2026-12-04, before implementation)
User requests the four new monsters in Castle and CastleB2 with superior stats/movesets/more behavior, permits Guardian Tales/similar references, then clarifies REPLACE old corresponding mobs, not add more enemies. Duy enemy AI and existing Castle/Lam-Quan encounter references directly user-authorized; no independent owner/reviewer agreement inferred. Preserve all incoming N179–N207/dirty work, bosses/story/gates/room/reward/save IDs/maps/caches and wave/actor totals. Scope Castle-only combat scenes inheriting N204/N207visuals, leaving existing Basement art variants and base AI/stats unchanged; dedicated Castle guard/mixed waves to stop Castle sharing Basement configs, replace all old counterpart refs in CastleB2guard/mystic waves. No added mobs/waves/bosses/map generation or geometry edits.
Proposed reversible Castle combat profile: Grand Warrior HP30/damage2/speed5/range3, Grand Mage HP20/damage2/speed7/range11, Solar HP32/damage2/speed3/range9, Lunar HP45/damage2/speed3.6/range3.3 (native stage/detection/phase multipliers remain). Single isolated evolved AI/controller using existing animation impact callbacks/status/damage/projectiles/telegraph rendering: warrior locked charge and separately warned two-cleave combo; mage safe retreat/orbit, aimed three-shot fan and delayed bone trap; Solar sun lance, staggered target marks and close nova; Lunar safe sidestep/lunge, wide staff sweep and crescent volley. Windups>=0.45s, visible locked danger areas, limited hazards/projectiles and attack concurrency, recovery windows; one damage per attack/pulse, wall/height/room checks, movement via floor/wall-tested physics, no teleporting/homing after lock. Explicit phase_role support in existing phase classifier for only new Castle AI; basic and Basement profiles unchanged.
Design sources consulted: official Guardian Tales https://www.guardiantales.com/news/4630 (distinct useful roles, dangerous attacks/status/knockback worth dodging), https://www.guardiantales.com/ (strategic action/dodge); Supergiant https://www.supergiantgames.com/blog/6/ and https://www.supergiantgames.com/blog/gear-up-for-the-high-speed-update/ (elite firing/attack-pattern variants and varied foe challenges). These motivate local design; exact mechanics/stats/timings above are ProjectVNG tuning, not copied game specifications/assets.
AC: every corresponding ordinary spawn in Castle/CB2 resolves to upgraded art+combat, same finite wave counts/actor totals/no old basic scenes/no additive enemies, unchanged original bosses/story/doors/reward and persistent IDs. All four demonstrably stronger HP/damage/range than original, >=2contextual attacks plus positioning/recovery; actual native warned impacts/dodge/parry/misses/once-only callbacks and complete animation/loot/death. Freeze/stun/hurt/parry/death/target loss/unload cancel queued warnings/combo/movement, cleanup bounded children; wall/ledge/other-floor hits prevented, pause freezes timers/visuals, no basic/Basement behavior change. Native day/night profile snapshot/slow layering retained. Checks: before snapshots/scoped diff/source-trial hashes/wave/mapping invariants, isolated distinct-user rendered physics/combat/status/safety fixtures and actual Castle+CB2 waves/deaths/gates/Arcana once/reload/boss route regression, screenshots. Natural full-campaign balance/fun/performance/devices and independent acceptance remain explicit limits.
Planned files: scenes/enemies/evolved/{castle_elite.gd,elite_hazard.gd,castle_grandwarrior.tscn,castle_grandmage.tscn,castle_solar.tscn,castle_lunar.tscn}; scripts/day_night_enemy.gd minimal explicit-role adapter; levels/level_1/castle_{guard,mixed}_waves.tres,castle.tscn resource refs only,castle_b2/{guard_waves,mystic_waves}.tres; focused tests/evidence, editing guides/task/validation/cumulative records. No Player/parry/rage/HUD/base enemy AI, art/animation bitmap, original slash/ice-shield changes. Shared review boundary: Duy new combat/phase role and Lam-Quan existing native encounter resource interface, user authorization only; no teammate sign-off claimed. No generators/cache hand edit/discard/production saves/settings/export/publication/commit/push.

## N208 — Final implemented / verified state (2026-12-04)
[x] REPLACED corresponding ordinary old mobs in Castle and CastleB2 with four Castle-only evolved combat scenes; no added actors/waves. Castle dedicated guard/mixed preserve3/4/6; CB2guard/mystic preserve3/4 per5rooms. RoomC shares tested mixed config. Fourconfigs zero old counterpart refs; castle.tscn nodes/cells unchanged outside ext_resource paths; Basement configs/art and all13N207hashes unchanged.
[x] Four stronger authored base profiles HP30/20/32/45,damage2,speed5/7/3/3.6,range3/11/9/3.3. Warrior two-cleave+charge; Mage bone fan/trap+retreat/orbit; Solar lance/marks/nova; Lunar lunge/sweep/crescent+sidestep. >=0.45s locked warnings, recovery, two nearby attackers, bounded pause-safe hazards/shots, volley dedup,1.8s damage-accepting retaliation; status/parry/death/target loss cleanup, floor/wall/height checks. Effects Stage-owned; Player reflection survives caster death and gets one bounded return trip. Explicit evolved phase-role adapter leaves native fallback unchanged.
[x] Rendered isolated Godot4.7.2 selected combat95+edges24+waves216+CB2rooms198+current boss-showcase20+unchanged Basement-wizard126=679pass,6exits0,0failed asserts/SCRIPT ERROR/ERROR.17final source/trial pairs match. Actual waves/gates/native deaths/one Arcana/reload and actual AI in-room cast tested; screenshots inspected. Room/boss/Basement regressions preceded final projectile/camera/parent refinements, covered by final focused95/24/216lanes.
[ ] Natural campaign difficulty/fun/pacing, performance, physical devices/controllers/Web/export and independent named owner/reviewer acceptance remain unverified. RoomC resource sharing statically/runtime checked; no separate full RoomC playthrough. Existing8BattleFX UID fallback/anchor/debug/same-state diagnostics retained. Historical typed-Player fixture compilation and short fan-wait corrected; stale N181immediate-dialogue-control12/14 excluded because existing N199showcase intervenes, current presentation20/20passes; no boss/story production changes.
Evidence/every-file purposes/results/hashes/invariants/diagnostics/history: docs/validation/castle-evolved-combat-2026-12-04/{README.md,file-purposes.json,manifest.json,results.json,hashes.json,invariants.json}. Editing notes appended docs/castle-b2-editing.txt. User authorization covers Duy AI and Lam/Quan encounter integration; no teammate agreement invented. Preserved incoming dirty work; no source cache editing/discard, production data, generators, export/publication/commit/push.
N208 final record verification: scoped tracked git diff --check exit0 (only existing CRLF-to-LF advisory warnings);17runtime hashes still match after documentation-only finalization;27final rendered source/copy screenshot SHA256 pairs match. Final bone-fan and crescent sector screenshots inspected. Documentation trailing-token shell error occurred after successful writes; no native/source behavior affected. docs__castle-b2-editing.txt is a POST-update guide snapshot because queued capture copying completed after documentation append, not an incoming pre-edit snapshot. All runtime source/test files remain the verified versions. Evidence manifest generated last, excludes itself. Natural play/balance and independent review limits remain open.


## Incoming features/visualchanged history (779964da; N190–N194 IDs are branch-local)

## N190 — B1.5 và rương KayKit tuyến chính (2026-12-04)

Godot 4.7.2 stable, Windows, Compatibility render D3D11/ANGLE. Bản sao từ HEAD d7cb5a4 với các file đã sửa được chồng vào; probe xác nhận thư mục save thử riêng trước import. Import sau chỉnh thoát 0. Kiểm soát trạng thái hội thoại trong fixture. Không dùng save hoặc cache đang chơi để chạy thử.

- B1.5 render 15/15. Phát sự kiện chuột trái qua đường input gốc, ngắm chân tường từ phía Room1 và chờ động tác đánh kết thúc giữa các cú. Lần lượt đếm đúng 1, 2, 3. Va chạm tồn tại ở hai đòn đầu, đòn thứ ba xóa cửa và hiện phòng. Phát sự kiện phím vật lý di chuyển qua cửa, Foxy giữ tiếp xúc sàn và đến rương. Phím F bật hoạt ảnh nắp, nhận item/EXP và kiểm tra save tải lại mở sẵn cửa, không có rương hay lượt nhận trùng.
- Kiểm bổ sung từ spawn B1 1/1 bằng sự kiện phím vật lý trong Godot headless. Foxy đến sát cửa ở (36.03, 1.01, 13.30). So sánh với HEAD xác nhận 95 XZ ô sàn và 26 XZ ô tường của B1.5 giữ nguyên, dữ liệu GridMap B1 giữ nguyên.
- Rương 10/10 trong Godot headless. Dựng rương thưởng gốc bên Foxy trong scene thật Basement 2, Basement 3 và Castle, kiểm kiểu KayKit đóng/mở bằng F và cờ loot được lưu. Không dọn từng phòng để kích toàn bộ luồng sinh rương ở ba map này. Garden không có rương thưởng đặt sẵn trong scene và không bật cờ KayKit; rương kiểm chứng được dựng trong fixture giữ kiểu cũ.
- Ảnh chụp trong game và đã xem: docs/validation/b15-kaykit-2026-12-04/01-khe-sang.png, 02-nut-lan-1.png, 03-nut-lan-2.png, 04-phong-b15.png, 05-ruong-dong.png và 06-ruong-mo.png. Trạng thái nứt thấy trên đỉnh tường trong góc camera mặc định. Một lượt kiểm ban đầu nhấn lần hai trước khi động tác trước kết thúc; lượt sau đợi hết nhịp đánh và ghi đúng ba lần.
- Không có lỗi script trong các lượt đạt. Các chẩn đoán gồm fallback UID BattleFX, MTL có sẵn bị thiếu ở lượt import đầu và tài nguyên giữ lại khi đóng Godot. Còn chưa kiểm: chơi tự nhiên từ đầu đến hết tuyến, mọi góc camera, mức độ người mới tự thấy cửa khi chưa được dẫn, toàn bộ lượt clear sinh rương tuyến chính và thiết bị di động.


## N191 — Hiệu ứng cổng Room1, Room2 và RelicVault B1 (2026-12-04)

Godot 4.7.2 stable, Windows, Compatibility D3D11/ANGLE. Tách thư mục user:// trước import và chạy trên bản sao của HEAD d7cb5a4 có chồng thay đổi B1.5 trước đó cùng nhóm file mới. Dùng scene basement_1.tscn thật. Lượt kiểm thiết lập cờ hội thoại đã xem và dùng sát thương kiểm soát để đẩy trận qua các wave đã có, không gọi trực tiếp hàm clear của Vault.

- Headless 24/24 và có render 26/26. Room1 dùng khung và đi lọt, đứng trong Hallway không khóa Room2. Phát phím D qua Input để đi vào trigger thật của Room2. Đã xác nhận wave khởi động, song sắt từ độ mờ thấp và vẫn đang chuyển gần cuối 0,5 giây, thân Foxy bị chặn trong lúc fade, và cửa lại đi qua được sau clear.
- RelicVault giữ vách và F chưa mở trước khi clear. Sau wave đầu, cửa vẫn kín. Hạ địch của wave 2 qua luồng sát thương thật, khung đá hiện cùng 10 song sắt tăng dần opacity trong 0,5 giây. Giữ chặn trước F; phím F được phát qua Input, mở Vault và ghi cờ save. Sau tải từ đĩa, save đã mở có khung trống. Khi chỉ có cờ clear Ossuary, Vault khôi phục cổng đóng đã hiện đủ.
- Đã xem render quá trình hiện cổng và ảnh bổ sung từ trong Room2, thấy rõ song sắt nằm trong khung. Fixture xác nhận chính xác 120 tam giác của phần song lấy trực tiếp từ mesh wall_gated; khung wall_doorway_sides độc lập. Các scene ngoài B1 vẫn dùng hình cổng gốc.
- Import đầu có lỗi thiếu MTL floor_tile_small.obj có từ HEAD và cảnh báo fallback UID. Sau overlay, import hoàn tất và các lượt chạy không có lỗi GDScript. Godot vẫn ghi chẩn đoán tài nguyên còn giữ khi thoát. Chưa chạy toàn tuyến bằng thao tác tay, mọi chế độ camera hoặc thiết bị di động.


## N192 — Respawn và GridMap Doorway (2026-12-04)

Trên bản sao Git d7cb5a4 có overlay working tree trong Godot 4.7.2 và user:// riêng, mở scene chưa sửa tái hiện Script Error ở BasementRoom._complete:144 (Room1 exit=[null]) và _ready:53 (Room2 entry=[null]). Kiểm soát bản cũ điền lại NodePath rồi lưu bằng EditorInterface: hai đường dẫn được giữ; chưa tái hiện sự kiện trước đây biến chúng thành null. Khung cũ là MeshInstance3D sinh runtime, không có GridMap Doorway.

- EditorInterface.save_scene trả OK và reload_scene_from_path bên trong Editor Godot. Trước/sau lưu, Room1 exit=[] và tile 198 tại (0,0,0); Room2 entry=[Entry1] và tile 198 tại (0,0,0). File sau lưu giữ NodePath("Gates/Entry1") và ba node GridMap, gồm Vault. Headless editor ghi lỗi tạo thumbnail "Parameter t is null" từ dummy renderer, không gián đoạn save/reload.
- Lượt render Compatibility trên scene đã qua editor-save đạt 31/31 và thoát 0. New Game, sát thương lethal đi vào Player Dead và luồng died -> respawn hai lần ở Room1 và giữa trận Room2, đủ HP tại f1_start. Sau đó đi vào Room2 bằng phím D từ Hallway, quan sát trạng thái open, fade, collider, reset khi chết, dọn wave và rương. Vault kín đến khi hạ wave thứ hai, sau đó clear các ô vách, hiện frame GridMap cùng song sắt, F mới mở. Continue từ save thử giữ Room2 clear, Entry1 hợp lệ và Vault mở.
- Bộ opening_onboarding_check rộng hơn: 20/33 với 13 ca lỗi trùng tên trên đối chứng N191 (chỉ phục hồi exit/entry bị null trong bản sao để chạy được). Assertion cửa tĩnh đã cập nhật và đi qua Tutorial đạt. Không mở rộng sửa phần onboarding ngoài yêu cầu.
- Lượt render vẫn có chẩn đoán tài nguyên lúc thoát và warning UID/anchor sẵn có; không có GDScript runtime error ở lượt đạt. Chưa chơi tự nhiên xuyên B1, chưa dùng save thật và chưa biết thao tác trước đây làm mất NodePath. Handoff có cách tái kiểm.


## N193 — Doorway cho Basement 1–3 (2026-12-04)

Rà marker X từ từng instance RoomGate tới entry_gates, Trigger, Enemies/SpawnPoints và WaveSpawner. Kết quả 7/8/1 lối theo tầng. B1 gồm Room2 mẫu cũ, Room3, hai lối Ossuary, hai lối WardenStores và EastGate DemonSlime. B2 gồm Room1, Room2, Room3, hai lối SealedArchive, hai lối RitualStudy và EastGate Warden. B3 gồm BossRoom Entry1. Các Exit1 chỉ chặn tiến độ, khung Tutorial, lối Hallway, B1.5 và các cổng bí mật không có encounter riêng không đổi. WestGate không có trong entry_gates ở hai đấu trường bí mật và tiếp tục ẩn, mở và không va chạm. So sánh byte sau khi hoàn lại riêng các đường dẫn prefab xác nhận transform, wave, trigger và logic của các scene nguồn giữ nguyên.

- Dùng Godot 4.7.2, Windows, user:// cách ly. Import thoát 0. Editor Save + Reopen trên prefab, template annex và ba scene tầng xác nhận đủ 16 liên kết entry và ô GridMap 198 (wall_doorway_sides), không có null. Headless editor báo lỗi tạo thumbnail dummy renderer, việc lưu vẫn thành công.
- Headless 184/184, 16 lối ở 12 encounter, kiểm đủ 28 wave theo sự kiện wave_spawned. Khi Player ở ngoài trigger, gate mở; lối vào đóng với collider gốc, song mờ rồi đậm trong 0,5 giây, giữ nguyên khi chuyển wave và mở khi toàn bộ wave đã clear. Xác nhận rương xuất hiện một lần và save của phòng đại diện mở cửa sau khi đọc lại. Fixture dùng body overlap thật và hạ địch bằng sát thương kiểm soát.
- Render Compatibility 64/64 trên B1 Room3, B2 Room2 và SealedArchive, B3 BossRoom, gồm 5 lối. Bước qua trigger bằng sự kiện phím thật ở Room3, Room2 và BossRoom. Xem ảnh của các room đại diện. Cả hai lượt runtime thoát 0 và không có lỗi GDScript trong lượt đạt.
- Chẩn đoán cũ: UID BattleFX, MTL floor_tile_small ở import đầu và ObjectDB/resource giữ khi thoát. Chưa kiểm lượt chơi bằng tay xuyên ba tầng, các góc camera hay save thật. Đợt này không chỉnh script của encounter hoặc RoomGate, cũng không kiểm lại respawn vì luồng này giữ nguyên.


## N194 — Dọn marker X ở lối ra Basement 1–3 (2026-12-04)

X đến từ prefab RoomGate cũ của sáu Exit1. Thay mẫu hiển thị bằng encounter_doorway.tscn và ghi start_open=false trên từng instance, giữ vị trí, rotation, ref exit_gates và collider mặc định (6, 10, 0.6). B1 Room2 hướng Hallway sang Room3 tại (73,1,57), Room3 hướng Hallway ExitToB2 tại (57,1,93). B2 Room1/2/3 và B3 BossRoom dùng khung cùng kiểu. So sánh byte với đầu phiên xác nhận chỉ sáu tham chiếu prefab, thuộc tính trạng thái ban đầu và khai báo resource cũ đã bỏ trong ba scene. Không đổi scene prefab hoặc script. Trigger ExitToB2 tại (30,2,93) giữ nguyên.

Godot 4.7.2, Windows. Import và test trên bản sao với user:// riêng. Editor Save/Reopen xác nhận B1 2, B2 3, B3 1 lối giữ ref, ô 198 và start_open=false. Headless 66/66 cho đủ sáu lối: không có nhãn X, khóa hai hướng trước clear, giữ nguyên wave spawn/collider, mở hai hướng sau toàn bộ wave và khi nạp save. Render 26/26 ở hai lối B1: dùng input phím qua trigger, hạ địch qua luồng sát thương có kiểm soát, đi từ phòng ra Hallway rồi quay vào phòng đã clear. Đã xem ảnh hai ngưỡng B1 sau clear. Editor, headless và render thoát 0. Cảnh báo thumbnail dummy, lỗi MTL có sẵn của import đầu và chẩn đoán tài nguyên khi thoát được ghi nhận; không lỗi GDScript trên lượt đạt. Chưa chơi xuyên tầng hoặc kích chuyển tầng thật ở ExitToB2.

## N195 — Magic-Tile hai chiều tại Room1/B1 (2026-12-04)

Godot 4.7.2 trên Windows, bản sao với cache và user:// riêng. PNG RGBA 1123 × 1400 được dùng nguyên tệp, AtlasTexture lấy vùng trên cho ảnh mặc định và vùng dưới cho ảnh sáng xanh. Sprite3D đặt sát sàn. Sau khi xem lượt render đầu, dời mẫu để thùng gỗ không che rune trong góc camera chơi. Vị trí cuối trong Room1 là A (17, 1.02, 20) và B (31, 1.02, 20). Đối chiếu scene với bản đầu phiên xác nhận toàn bộ GridMap Floor/Wall, trigger và các node cũ giữ nguyên.

- Import hoàn tất. Editor headless mở, lưu và mở lại scene, hai NodePath ghép cặp vẫn trỏ qua lại. Editor dummy renderer báo lỗi thumbnail trong lúc lưu, mã lưu là OK.
- Headless 17/17, render Compatibility 17/17 trên bố cục cuối. Fixture đặt Foxy gần A trong scene B1 thật và gửi sự kiện phím A/D cho Player. Đã xác nhận hai trạng thái từ đúng vùng PNG, thanh giữa màn hình chạy từ trái sang phải, bước ra sớm hủy vận chiêu, A → B và B → A tiếp đất, đích sáng tạm thời, đứng yên sau khi đến không bật lại, bước ra rồi vào kích được chiều ngược, đích vướng collider chặn dịch chuyển và cặp gán một chiều không vận chiêu.
- Ảnh render kiểm tra trạng thái thường, đang vận chiêu và phát sáng lúc đến đích. Có cảnh báo UID BattleFX/anchor và chẩn đoán ObjectDB/resource khi thoát. Chưa có lượt chơi qua New Game/Continue và toàn bộ Tutorial bằng tay. Không dùng save thật.

## N196 — Tile dung nham tại Room1/B1 (2026-12-04)

Godot 4.7.2 trên Windows, bản sao riêng với cache và user:// cách ly. Nguồn lava_tile.png (227 × 213) lấy ô trên trái, nguồn full_lava.png (311 × 108) lấy ô giữa. Hai atlas loại lề tối và hiển thị sát sàn. Mẫu B1/Room1/LavaTile ở (26, 1.02, 20). So sánh toàn scene đầu phiên xác nhận chỉ thêm resource và instance, các GridMap, cặp MagicTile, vị trí Player đang sửa và node khác giữ nguyên.

- Import hoàn tất. Editor headless lưu và mở lại B1 (OK), xác nhận mẫu còn là instance với đúng vị trí và hai texture. Có chẩn đoán thumbnail null của dummy renderer trong lúc lưu.
- Headless và render Compatibility đều đạt 18/18. Fixture chạy Room1 thật, gửi phím A/D, ép Skeleton thật overlap cùng collision mask để xác nhận bộ lọc Player, kiểm chạy qua tile mặc định, đổi ảnh sau 24 frame, hiệu ứng burning-aura có ngay và máu vẫn đầy lúc tiếp xúc. Máu từ 5 xuống 4 sau 60 frame đứng trên dung nham, xuống 3 sau 120 frame tiếp theo. Hình mặc định và hình dung nham cùng hiệu ứng được quan sát trong lượt render.
- Lượt đầu phát hiện cú nảy từ Player Hurt làm ngắt tiếp xúc và đổi nhịp damage. Tile giữ đồng hồ Burn qua cú nảy tại chỗ, tiếp tục dùng HurtArea3D. Rời tile dừng hiệu ứng, quay lại trước 4 giây hủy lịch hồi cũ và bắt đầu lại thời gian tiếp xúc. Đã kiểm bước ra nhanh không mất máu, đứng ngoài không bị trừ thêm và tile nguội sau lần rời cuối.
- Cảnh báo UID BattleFX/anchor và chẩn đoán ObjectDB/resource lúc thoát vẫn hiện. Chưa kiểm đứng đến chết và respawn, các trường hợp khiên/parry, nhiều tile đặt liền nhau hoặc lượt chơi Tutorial bằng tay. Phần sát thương dùng pipeline hiện có. Không dùng save thật.

## N197 — Hình cột Checkpoint tự kích hoạt (2026-12-04)

PNG RGBA 1774 × 887, hai vùng trái và phải lấy từ ảnh nguồn không chỉnh sửa. Prefab dùng material riêng cho mỗi cột và nội suy 0,35 giây khi thành checkpoint hiện hành. Activated hiển thị trong trạng thái hiện hành. Kiểm cả 7 ID dùng prefab, gồm f1_start, f2_start, f3_start, garden_start, castle_start, castle_f2_start và castle_b2_start. Dữ liệu đặt cột trong các scene map, Area3D, collider, Spawn, cơ chế lưu/trigger giữ nguyên. Biến thể basement_b3 bấm F giữ sprite và script cũ.

- Godot 4.7.2 trên Windows, import trên bản sao với cache và user:// riêng. Editor lưu và mở lại checkpoint.tscn cùng basement_1.tscn, giữ texture và nhãn. Dummy renderer có chẩn đoán thumbnail null trong lúc lưu, mã lưu là OK.
- Headless 52/52. Fixture đặt Player thật ngoài rồi trong vùng overlap của từng cột, xác nhận ID lưu, cột đá khi chưa chọn, mức pha trung gian và rune xanh cùng nhãn khi chọn. Castle được kiểm hai cột riêng biệt, cột vừa nhường checkpoint trở về không sáng. Fixture đánh dấu đã xem thoại mở tầng B2/B3 để chạy sau thời điểm khóa điều khiển.
- Render Compatibility 7/7 tại B1. Gửi sự kiện phím A để Player đi vào vùng checkpoint thật, không gửi F. Đã xem ảnh đá/rune tối trước tiếp xúc và rune xanh/Activated sau tiếp xúc. Cả hai lượt runtime thoát 0, có chẩn đoán UID/anchor và ObjectDB/resource khi thoát. Chưa chơi xuyên tuyến bằng tay hay kiểm lại chết/hồi sinh. Không dùng save thật.

## N198 — Cột Checkpoint low-poly 3D (2026-12-04)

Tham khảo pillar.gltf và pillar_decorated.gltf của KayKit Dungeon, được dùng ở Castle và các layout phụ. Mesh đặt gốc tại chân, có hai bậc đế, mặt vát, thân đá bất đối xứng và hai hốc rune ở hai mặt đối diện. Phần đá 348 tam giác, rune 48 tam giác. UV lấy tông xám từ atlas dungeon_texture.png của KayKit, roughness 0,45 theo vật liệu pillar.gltf. PNG người dùng chỉ là tham khảo và giữ nguyên. Cường độ emission của rune chuyển từ 0 sang xanh trong 0,35 giây tại checkpoint hiện hành. Nhãn Activated giữ nguyên.

- Godot 4.7.2 dùng bản sao với cache và user:// riêng. Hai OBJ nhập thành ArrayMesh. Editor lưu/mở lại prefab giữ đúng hai mesh và material rune có bản riêng cho mỗi instance. Chẩn đoán thumbnail null của dummy renderer vẫn xuất hiện, mã lưu OK.
- Headless 52/52 ở 7 cột tự kích hoạt, gồm bề dày mesh, rune hai mặt, atlas KayKit, collider và Spawn, lưu khi body overlap, rune tắt trước kích hoạt, rune sáng trên cùng mesh và trạng thái độc lập của cặp Castle. Biến thể bấm F ở basement_b3 vẫn nạp đúng script, sprite và ẩn visual mới.
- Render Compatibility 7/7 tại B1. Gửi phím A cho Player đi vào vùng trigger, ghi đúng ID và thấy rune đổi màu cùng nhãn. Kiểm hình ở góc chơi và góc xiên bổ sung. Đối chiếu xác nhận scene map, ID, Spawn, collision và mã trigger/save giữ nguyên. Không kiểm tra lại chết/hồi sinh, toàn tuyến bằng tay hoặc renderer khác. Không dùng save thật. Có chẩn đoán UID/anchor và ObjectDB/resource lúc thoát.

## N199 — Art 3D cho Magic-Tile và Lava-Tile (2026-12-04)

Kiểm tĩnh tài nguyên vendor tồn tại, hai prefab dùng MeshInstance3D thay Sprite3D và không đổi GridMap. git diff --check đạt. Kiểm runtime mới đang chạy trên bản sao khi dừng ở mức 2%, xem Session-Handoff.

## N200 — Tile theo sàn MVP và audit dung lượng (2026-12-05)

- Đối chiếu Floor_UnevenBrick (26), mesh 2 m, normal/roughness/albedo và GridMap Floor của B1. Cả hai scene dùng cùng vật liệu UnevenBrick, UV theo kích cỡ ô. So sánh scene B1, thư viện MVP/KKD, script tile và prefab checkpoint với bản sao, giữ nguyên.
- Godot 4.7.2 với cache/save cách ly. Import thành công. Headless 9/9: geometry, chất liệu, hai chiều, charge/arrival/cooldown, Burn. Render Compatibility 13/13: gửi D vào hai đầu Magic và vào Lava; kiểm thời điểm mất máu, hai lần trừ máu, hồi khi rời tile. Đã xem hình trạng thái. Có chẩn đoán ObjectDB/resource lúc thoát, hai fixture thoát 0.
- .tile-art-trial/source.tar đứng đầu delta, 780.677.120 byte, PAX đúng 779964d. Xóa bản sao tái tạo và giới hạn staging thử bằng .gitignore. Sau khi dọn, không có tệp trong delta vượt 100 MiB.
- Web ZIP kiểm toàn vẹn và nội dung, không gồm bốn PNG tham khảo, vẫn có mesh và material. So sánh 84.386.823 → 82.147.010 byte. Export Web release thành công, .pck 102.955.056 byte. Chưa chạy bằng trình duyệt hoặc upload. Bản thật không dùng save sản xuất.

## N201 — Nét khắc Magic-Tile (2026-12-05)

Godot 4.7.2, Compatibility, cache và save tách riêng. Fixture Room1/B1 dùng phím D thực qua input Player ở cả hai đầu. Đạt 8/8: emission riêng từng instance, cả hai tối khi nghỉ, A sáng khi vận chiêu, A → B và B → A đúng, đích xanh rồi tắt, không bật ngược tự động. Đã xem ảnh khi nghỉ, vận chiêu và đến đích. Mesh phiến, collider và các đoạn điều khiển teleport giữ nguyên, chỉ đổi lời gọi cập nhật material. Chưa kiểm renderer khác.

## N209 — Gateway/chest/HiddenRoom merge reconciliation — 2026-12-04 (in progress)
User explicitly requests resolving the in-progress merge on features/visualchanged while retaining gateway lock/unlock across Basement 1–3 and KayKit chest/wall-break presentation for B1_5. HEAD 2c930795, incoming 779964da. Preserve current compact Expansion maps, mandatory practice, puzzle rooms, Fairy seals/passages and newer combat/HUD work. Review boundary is map/gate/chest presentation and integration only; no Player/enemy/GameManager/save-schema redesign or inferred owner sign-off.
AC: no unmerged index entries/markers; three scenes and retained resource paths load; encounter gates close with collision on entry and open after all waves; practice Exit1 remains available to existing onboarding; B1_5 three hits, saved wall state and chest identity/reward behavior retained; KayKit hides alternate chest Visual; historical task/validation/change records from both branches retained. Check source invariants, Godot import/load and isolated native rendered targeted checks, plus existing wave/practice regressions where feasible. Production saves and source editor remain untouched. Cache variants backed up externally and will be reconciled only through Godot-generated output. No generator, commit or push. Runtime and reviewer acceptance pending.

### N209 final — gateway/chest/HiddenRoom merge reconciled (2026-12-04)
Implemented: merged incoming 779964da into current features/visualchanged HEAD 2c930795 without replacing newer compact Expansion geometry, puzzle rooms, required practice, Fairy seals/passages or combat/HUD. Retained KayKit encounter entrances/exits across B1/B2/B3, B1.5 three-hit fissures/reveal and chest assets. Restored required Room1/Gates/Exit1 and its NodePath for current onboarding; converted it, current B1/B2 extra N/S gates and B2 Room2 Branch to KayKit. Vault adapter now references the relocated current Ossuary; retained four-entry encounter. Restored r_gate resources needed by current FairySeal. Chest renderer hides the alternate Visual on tagged stages and preserves default lid animation elsewhere, boss-only combat rewards, loot IDs and save semantics. Both branch task/validation/cumulative histories retained; repeated N190–N194 IDs explicitly marked branch-local.
Verified: Godot4.7.2 import exit0; three selected rendered native lanes exit0: focused131/131, actual-overlap multiwave/reload/teardown512/512, required practice67/67 =710 passing,0failed assertions,0SCRIPT ERROR/Parse Error in final lanes. Native collider blocked/open in both directions, native HurtArea3D damage opens B1.5 only on hit3, F animates secret chest, duplicate-open cannot reroll and disk reload keeps wall open/chest removed. Two final rendered chest images inspected.14source/trial SHA256 pairs match.18unrelated painted GridMap arrays retained byte-for-byte; only incoming B1.5 wall replacement and World split differ. No original node removed or missing/duplicate resource IDs/paths in three scenes.
Cache handling: original conflicted bytes and all3index versions archived in local disposable backup (see results.json). Godot-generated UID cache contains2541entries, preserving every existing resource mapping from both2492-entry HEAD and2380-entry incoming caches with0UID changes. Scene-group cache uses native editor output, retaining6current mappings; incoming Mushroom grabbable remains in source scene but editor did not index this inherited group even after native save. This editor-index limitation is reported, not silently hand-repaired. Source editor/cache bytes checked unchanged before receiving generated output; native save touched only disposable copy.
Known diagnostics/history: final runs retain BattleFX UID path fallback/anchor warnings and ObjectDB plus1resource-in-use shutdown error; passing assertions do not imply an error-free shutdown. Headless native editor save returnedOK despite dummy thumbnail t=null; early15-frame editor refresh aborted scan, excluded. First focused fixture preloaded chest before autoload, corrected to deferred load. Next interrupted run exposed unconverted current B2 Branch, now fixed. These historical interrupted runs excluded from710total and preserved in log archive.
Unfinished/unverified: natural full campaign/manual traversal, physical mobile/controllers/Web/export/performance, subjective art acceptance and independent named owner/reviewer agreement. User directly authorized this conflict scope; no teammate sign-off invented. No map/library generator, production-save/settings access, commit or push. Git conflict/whitespace verification recorded below after staging. Every included file and purpose: docs/validation/gateway-merge-2026-12-04/file-purposes.json; raw native diagnostics: runtime-logs.zip; results and SHA/invariants alongside.

N209 final Git verification: git ls-files -u empty (0unmerged entries); selected source/cache/docs conflict-marker scan0; staged and worktree git diff --check both exit0. All37staged files have a purpose record. Changes staged for the existing merge; no merge commit or push performed.

## N210–N214 — Mentor implementation scope/AC (2026-12-04; before code)
User explicitly authorizes steps1 through fog of war; exactly2equipped actives+1selected ultimate on Z/X/C. Bao Player/input/loadout/HUD; Lam/Quan tutorial/objective/map/fog/story adapters; Duy encounter/death/boss-hint accuracy. User scope authorization recorded, no independent owner/reviewer agreement inferred. Preserve dirty cache,4enemy animation resources/output imports/planning ledger.
N210: disable voluntary Player jump, preserve fall/gravity/stairs/dash; skip numeric legacy JUMP step without shifting save meanings. Two form-specific equipped slots via existing flags/checkpoint semantics; retain unlocked skills/SP and one ultimate. Book assigns Z/X, C ultimate; retire jump/actions3/4 from settings/HUD/mobile. AC fresh/legacy/load/reset, no duplicate equips or retired casts, actual press/release/cooldown, mobile2+1, tutorial/gate completion.
N211: real room/wave/remaining objective progress and short contextual assistant/boss hints through existing UI/story. AC no conflicting tutorial, false progress/weakness/secret reveal, input/pause ownership or repeated forced dialogue.
N212: measure Basement corridor/wall pilot; separate solid collision from waist-height visual presentation, no opacity fade on adjusted walls. AC rendered walk/dash both ways, enemy nav, gate/trigger boundaries and body visibility. Keep secret/boss/reward IDs; no generators.
N213: existing-role encounter diversity/death-feedback polish; selective AI assistant portrait integrated; preserve dirty animations, slash and ice shield. AC actual native death once/cleanup/waves/reload and inspected in-game art.
N214: visual room-discovery fog for Basement scenes, preserve processing/collision/save identities; reveal before engagement so no invisible attacks; keep authored hidden-secret state. AC concealed undiscovered objects, approach/entry/combat reveal, pause/death/load/transition, gates/waves/loot unchanged, rendered readability.
Checks: isolated Godot/custom user dir, focused rendered actual-scene lanes and relevant regressions; obsolete fixture assumptions recorded separately. Every file/purpose/results/diagnostics/limits in final records. No production-save/settings tests, source cache hand edits/discard, generator, export/commit/push. All groups implementation/runtime pending.

### N210–N214 implemented and selected native verification — session2026-12-04–05 ICT
[x] N210: Player voluntary jump removed; fall/grounding/stairs retained and airborne dash exits to Fall. Seven basic lessons skip reserved legacy JUMP; later numeric save IDs/checkpoint/wave/gate unchanged. Exactly2equipped actives +1selected ultimate on Z/X/C, book assignment/swap, legacy/default settings migration, learned spells/SP retained; PC/touch/settings/HUD synchronized.
[x] N211: native main-room completion and wave/remaining progress; collapsible AI-portrait archivist helper and conservative preboss hints. Existing route/story/presentation reused; no new weakness, quest manager or companion AI.
[x] N212: opaque1.05m Wall visual copies across Basement1–3 retain original high collision; B1 manual pilot shifts4wall cells outward and adds4floor cells. Native right/left/dash/collision/pathfinding verified; no map/library generator.
[x] N213: actual B1Room2 third wave now4Warriors+1Mage+1existingSolar (same6actors/3waves; first waves unchanged). Inspected MIT soul-rise on magical enemy deaths with one-shot duplicate protection retained; poof/slash/ice shield and incoming enemy art/animation diffs preserved. New AI art limited to the assistant portrait, final prompt/provenance saved.
[x] N214: persistent floor-cell exploration shroud with15m line-of-sight reveal, undiscovered content render-layer suppression, room reveal before combat, target-assistance guard and synchronous boss reveal before cinematic pause. Actor/room processing/collision untouched, authored hidden-parent state preserved, exploration retained across reload including live flags replacement.
Verified: Godot4.7.2 final import exit0; selected focused57, complete practice67, practice edges8, native touch91, actual Basement waves512, six-boss presentation129, Castle stairs/fall/dash6 =870passing assertions,0failed,0SCRIPT ERROR/Parse Error in final lanes; all7observed native exits0. Rendered PC Z/X release and C ultimate, real book picker, old settings/loadout/disk reload, legacy tutorial resume, fog hide/reveal/active-room visibility, native lethal death effect dedup, two-way corridor movement/dash/wall collision/nav, F stairs to Castle F2 and fall/aerial-dash landing. Screens inspected for helper, portrait, HUD, picker, fog/boss showcase, death and responsive layouts. Controlled native fixtures, not a natural full-campaign playthrough.
Diagnostics/history: final lanes retain vendor BattleFX UID fallbacks, cheat-menu anchor warning and ObjectDB/resource-in-use shutdown warnings/errors (per-lane exact counts/lines in results.json/archive). Those are not claimed fixed. Early portrait-preload-before-import, route-provider inferred type, fixture pre-autoload typed dependencies/indent/sync, automatic story guards and first stair-ramp positioning issues preserved as historical logs, excluded from accepted totals. Real stale fog dictionary after live load fixed by reattaching/merging discovery into current flags. Unreferenced skirmish draft reverted; actual native B1 provider changed and final512wave regression rerun.
[ ] Human aesthetic/newcomer/mentor acceptance, natural campaign balance/performance, physical devices/controllers/Safari/Web/export remain unverified. Corridor enlargement is a B1 pilot, not every corridor; fog/low-wall scope is Basement1–3. No independent named owner/reviewer agreement inferred from user authorization.
Files/purposes and exact source/trial SHA256: docs/validation/mentor-improvements/file-purposes.json and hashes.json. Results, explicit cell edits, screenshots, full prompt/provenance and raw final/historical logs alongside. New .uid/.import sidecars copied only from native disposable import; source tracked .godot caches untouched by task tools. Production saves/settings not used. No generator, export/publication, commit or push. Restart an already-running source game to load the changes.

Final hash verification: 41 runtime/test/art source-trial pairs byte-identical; project.godot differs only by the asserted disposable application name/custom user-directory properties (native editor reordered these properties; all other config including InputMap identical). Raw SHA256 values and expected difference recorded in hashes.json. No gameplay change from verification.

Final handoff checks: git diff --check exit0 (existing CRLF normalization notices only); all75 task files match file-purposes inventory exactly; no missing/extra files after excluding the recorded incoming cache/output/4animation diffs. New authored fixture/fog/helper/evidence text trailing-whitespace scan0. Final source/trial41byte-identical pairs plus1asserted isolated project-config delta verified. No commit/push.

## N215 — Fog wall borders, retained occlusion fade and3second hints (2026-12-05; before implementation)
User screenshot reports walls missing beside revealed paths, requests hints disappear after about3seconds, then explicitly clarifies preserving wall fade when covering Player. Bao camera/helper HUD and Lam/Quan scene-local fog presentation directly user-authorized; no independent owner/mentor agreement inferred. Preserve all N210–N214 and pre-existing cache/output/enemy animation changes.
Static cause hypothesis: fog tests the wall mesh origin with a ray blocked by that wall's own retained collider and its occupied cell was not discovered; low-wall rendering branch currently bypasses existing fade. Scope: exploration_fog.gd structural-wall border visibility, wall_occlusion.gd reusing existing fade on low-wall copies, mentor_guide.gd one3second display per distinct eligible hint per scene; no floor/collision/map/spawn/AI/unlock/save schema/input change. Keep authored hidden-parent state and undiscovered props/enemies concealed. AC rendered revealed corridor has adjacent wall outline, distant unknown content stays hidden, native camera occluder fades/restores using original rates/alpha and collision remains solid; helper visible before expiry, fully hidden after~3unpaused displayed seconds, refresh cannot restart same hint, distinct eligible boss hint can appear once. Check actual Basement scene with rendered physics/timing and focused existing integration. Disposable project/custom user dir only. Baseline/results/screens and every file/purpose to be recorded; no production saves, source cache edits, generator, commit or push.
## N216 — Final-floor boss reward opens animated inscription book (2026-12-05; before implementation)
User explicitly requests removing the manual Inscription/Ấn tab, an effect after clearing the final floor boss, automatic book/page-turn animation to inscription choices, and a streamlined selector. Scope Bao book/HUD + Lam/Quan existing floor-clear adapters + Duy boss-completion interface, directly user-authorized; no independent sign-off inferred. Read native flags/resources: main Basement B1 room3, B2 room3, B3 actual boss completion; Castle F1 executioner and F2 final room+Necromancer complete. CastleB2 native five elite rooms contain no authored final boss; do not invent a boss/reward trigger there or reward optional annex bosses. Keep existing stage-local three active inscriptions, saved choices/slot IDs, perk effects/cooldowns/deterministic offers and pause/save safety. Stop new ordinary-room reward grants; retain legacy earned claims/slots. Queue safe opening after existing dialogue/cinematic; one effect/auto attempt per unclaimed floor reward, Escape may defer and next book opening routes pending reward. Streamline empty-line assignment automatically with explicit confirm, keep explicit occupied-line overwrite and max3. AC actual boss terminal path, no normal/optional-room trigger, effect before open/turn, no manual tab, no repeat/duplicate/reroll, busy/death/reload/defer, native menu pointer/responsive and pause restoration. Existing wave fixtures may suppress automatic reward UI only for unrelated combat regression; reward lane exercises live auto flow. No gameplay balance/new progression/save schema/generator/source cache edits.

## N217 — Flying book guide NPC and taller walls (2026-12-05; before implementation)
User requests finding a flying-book asset, making the Archivist a flying NPC speaking tutorial instructions, and raising walls. Existing Craftpix animated magic book pack has native open/close/page-turn sheets and bundled License.txt; inspect/reuse without external art or image edits. Planned Bao camera/NPC/tutorial presentation and Lam/Quan scene-local integration; user scope authorization only. Raise Basement visual walls from1.05m to3m while preserving native solid collision, discovered-wall borders and original occlusion fade. Replace permanent helper card with a world-space animated book fly-in/hover/speech; tutorial uses stable lesson IDs so changing distance/hit counters cannot restart3s speech; keep result-based lessons, save/gates/checkpoint, compact persistent objective and an explicit replay through existing interaction outside checkpoint lesson. NPC has no combat collision/AI/target role and no dialogue pause ownership; hide around real menus/story/boss showcases; preserve full saved tutorial flow. AC rendered appearance/page motion/follow/speech expiry/replay, fresh/resume/remap/checkpoint/wave, no input theft at F lesson, wall height/fade/collision, fog does not hide helper. Every file/purpose/results/limits to be recorded; no invented teammate/mentor agreement.
### N215–N220 final implemented and selected native evidence — 2026-12-05
[x] Fog exposes adjacent structural wall borders; visual walls3m and original alpha fade/restore, solid collision retained. Brief contextual hints expire3s, distinct hints only.
[x] No manual Inscription tab; main final-floor boss completion safely plays awakening then original book open/turns into responsive three-card menu. Generated six-emblem transparent atlas + nine-slice frame integrated. Empty slot auto-assigned, full slots require explicit replacement, confirmation/save/dedup/defer preserved; normal skill-book parents restored on close.
[x] Flying book guide reuses existing animation sheets. Final tutorial speech delegates to exactly BasementStory.play_event and existing boss/NPC Dialogic style, talk/stage/camera ownership, manual advance and cleanup. F replays outside checkpoint lesson; real conversations no longer auto-expire. Separate ambient Dialogic experiment removed following user correction; contextual non-tutorial hints still3s.
Verified: final editor import exit0; nine selected native lanes: fog15, live boss/menu52, shared Dialogic/flying/walls20, complete practice with guide dialogues67, practice edges8, Player/fog/cinematic57, Basement waves512, six native boss showcases129, other-floor flag contracts9 =869passing,0failed,0SCRIPT ERROR in those final lanes; all observed exits0. Native pointer commit/replace/defer/reopen/save/reload, original open/turn sheets, portrait/square/landscape layouts and rendered walls/fade/collision. Screens inspected. Full logs/precise diagnostics in docs/validation/book-guide-2026-12-05/results.json and runtime-logs.zip.
Historical failures/abandoned interpretation excluded: initial fog baseline8/14; early typed pre-autoload/route bootstrap issues; N218 reparent engine error and51/52close restoration; rejected ambient23/23; wrong Node-fixture --script launch, guide mounting order in fixture suppression, superseded helper field references. Final reruns recorded, no false clean-run claim.
Diagnostics remain: BattleFX UID fallback, cheat-menu anchor, RID/GL texture/ObjectDB/resource-in-use shutdown warnings/errors. No error-free shutdown claim. Controlled fixtures only, not natural full campaign. Physical mobile/Safari/Web export/controller/performance and human aesthetic/newcomer acceptance remain unverified. User accepted menu direction before generation only; no final art/mentor/teammate sign-off invented. Ordinary-room/manual-tab Arcana fixtures describe obsolete requested behavior and are not counted.
Integration: existing scene room/boss flags, three stage-local active perks, old claims, save schema, original boss/story adapter preserved. CastleB2 has no authored final boss, so no invented reward. Tutorial checkpoint interaction reserved; no addon or global Dialogic style/input edits remain. Source/trial hashes match except verified application-name/custom-user-dir isolation. Source-before snapshots saved as .gd.txt so they cannot register duplicate global classes.
Every included file/purpose: docs/validation/book-guide-2026-12-05/file-purposes.json; exact source/trial hashes: hashes.json. Generated originals/prompts in assets/ui/inscriptions; book provenance alongside. Wall before/after evidence in docs/validation/fog-wall-hints-2026-12-05. Source .godot caches and unrelated enemy-animation/output-import changes untouched by task tools. No production saves/settings, map/library generator, export, commit or push. Restart running source game to load final scripts.

## N221 — Null inscription atlas recovery (2026-12-05; before implementation)
User reports real automatic boss-book stack: _offer_card calls get_width on null _inscription_atlas. Static: both source PNG/import artifacts currently exist; atlas/frame are assigned only during _build_reward_panel, dereferenced later without validation. Earlier import failure or live script initialization is a hypothesis, not proven user-session cause. Bao SkillTreeUI fix directly requested; preserve all dirty gameplay/map/cache/resources. Scope only lazy resource reacquisition before card use, null-safe built-in-icon/default-card fallback, focused native reproduction and actual boss/reward regression. No image edits/new art, gameplay/save/reward mechanics/addon change. AC clear atlas/frame after ready before real auto reward -> original before-change fault reproduced; fixed opens all3selectable cards, real generated icons recover, repeated refresh/reopen works; simulate unavailable generated art without altering source files and verify fallback cards/explicit confirm still work; existing native boss lane passes. Disposable project/custom user directory only. Runtime pending; no independent reviewer acceptance or commit/push.

### N221 final — recovered/null-safe inscription art (2026-12-05)
[x] Reproduced user exact _offer_card get_width(null) stack by clearing generated atlas/frame fields after ready before actual completed-floor automatic reward. Baseline1/3,2failed and cascading incomplete-card layout errors; logs retained. Current source PNG/import files exist. Exact reason for null in user's live process remains unverified (live script reload/earlier load failure is hypothesis).
[x] ui/skill_tree_layout.gd reacquires missing generated textures at each card build, validates atlas/dimensions before dereferencing, and supplies existing packaged spell icons with original dark card styling when generated art is unavailable. Always builds complete title/description/selection controls. Reward panel refits after deferred text-wrap minimum-size changes so fallback confirm/close stay onscreen. No image/save/perk/claim/boss/pause rule changes.
[x] Native focused17/17 covers null-after-ready automatic opening, correct generated atlas cells, repeated refresh, close/normal-book restore, deliberately unavailable generated art, viewport fit, native pointer selection/confirmation/persist and pause restoration. Native actual final boss/menu regression52/52. Both final exits0,0SCRIPT ERROR/Parse Error; final editor import exit0. Total69selected passing assertions. Two rendered recovery/fallback images inspected. New fixture .uid copied from native disposable import; three source/trial SHA256 pairs match.
Historical after14/16 and14/17 exposed fallback panel retained oversized height after minimum shrank; diagnostic manual-refit16/16 was excluded, final production minimum-size signal resolves it without a manual repair in fixture. All logs archived. Original N215–N220869results remain historical and did not cover resource-null case.
Files/purposes: ui/skill_tree_layout.gd (lazy load/null guard/packaged-icon fallback/minimum-size refit); tests/inscription_asset_recovery_check.gd (fault injection, unavailable-art UI and native pointer/save check) plus native .uid identity; specs/001-integrate-basement-stage/tasks.md and validation.md (scope/AC/results/limitations); docs/project-changes-2026-11-14.txt (cumulative handoff). Every evidence snapshot/log/result/hash/screenshot and purpose indexed at docs/validation/inscription-assets-2026-12-05/file-purposes.json.
Known diagnostics: BattleFX UID fallback, cheat-menu anchor and RID/GL texture/ObjectDB/resource-in-use shutdown warnings/errors remain, exact lines in results.json/raw logs. No error-free shutdown or independent acceptance claimed. Controlled native/disposable tests only; exact user live session, physical devices/Web export/performance unverified. Source .godot cache/pre-existing dirty work preserved; no production save/settings, generators, bitmap edits, commit/push. git diff --check exit0 with CRLF normalization notices only.

## N222 — BasementRoom parse and null gate restoration (2026-12-05; before implementation)
User reports _ready->_complete->open(null), plus dependent global-class parse failure. Static current room script has stray literal s before gate.open; B2 Room2 entry_gates contains NodePath("") and the old Branch node is absent from current edited scene. Scope remove stray character, omit empty reference without resurrecting deleted map gate, guard all gate transitions against missing/freed refs. Bao/Lam/Quan shared room adapter directly user-authorized, no owner agreement invented. Preserve current map edits, waves/clear/chest IDs/save rules/cache. AC current script imports; actual saved-cleared B2 loads with valid gates; malformed gate arrays no crash in fresh/entry/complete/reload, valid gates still close/open with same collision; existing Basement encounter regressions. Baseline parse/null reproduction and final native checks in disposable copy only.

## N223 — Reveal supporting floor under visible walls (2026-12-05; before implementation)
User wants floor under wall visible. Scope visual floor-shroud mask tied to actual shown structural-wall footprint, retaining original Player occlusion fade/high collision, discovered floor and unknown props/enemies/hidden-parent state. Derived floor reveal must not propagate exploration through walls or rewrite source GridMap cells. Audit real floor/wall overlap before implementation; if no authored floor under a wall, document rather than invent walkable/collision geometry. AC native under-wall floor shroud fades to transparent with revealed wall, distant floor/content stays concealed, no discovery flood, wall collider/fade and save/reload remain. Implementation/results pending; no generator, production-save, commit/push.

### N222–N223 final — valid gates and supporting floor (2026-12-05)
[x] N222: remove literal s parse typo in BasementRoom and one empty B2Room2gate NodePath. Deleted Branch stays absent; all other B2scene text/GridMap/transform data matches exact before snapshot. Central helper checks is_instance_valid on all initialization/entry/completion gate calls. Native null/freed slots, actual gate collider open/close, saved-clear restoration verified; clear/boss/chest/save rules retained.
[x] N223: shown structural-wall footprint clears only authored supporting floor shroud. Occupied cell remains undiscovered; no exploration flood, hidden prop remains concealed and distant floor covered. Original wall occlusion fade and solid collision retained.
Baseline: trial-only syntax correction reproduced exact original _ready->_complete->open(null), native gate audit23/24; after gate correction original fog44/47 with3expected under-wall failures. All3floor alphas0.97before ->0after while only adjacent cell discovered. Broken source snapshot retained; no separate parse-only runtime execution claimed.
Verified: final native3stage focused56/56; current-map corridor/fade/hints15/15; Basement encounter wave/gate/reload/unload521passing and WAVE_FAILURES=0; complete tutorial with guide67/67; actual final boss/reward/book/save52/52 =711passing,0failed,0SCRIPT ERROR/Parse Error across5final lanes, all observed exits0. Final isolated editor import exit0. Rendered support/fading-wall images inspected;6source/trial hashes match. git diff --check exit0, CRLF notices only.
Historical exclusions: fixture neighbor inference corrected; old corridor hardcoded(21,0,23) absent after current user painting, now choose actual wall with authored adjacent floor and retain assertions. Wave521count comes from current raw PASS lines, not assumed from historical512. Intermediate/failed runs preserved in runtime-logs.zip, not final711. Earlier temporary running-summary700estimate corrected to observed711 before final report.
Files/purposes: basement_room.gd gate validity/parse; basement_2.tscn one empty ref only; exploration_fog.gd support render mask; wall_floor_gate_check.gd plus native .uid new regression; fog_wall_hint_check.gd current-map selection. Main feature spec/plan/tasks/validation and cumulative project record updated. Full inventory/evidence: docs/validation/room-gates-wall-floor-2026-12-05/file-purposes.json, results.json, hashes.json, screenshots and log archive.
Known diagnostics remain: BattleFX UID fallback, cheat-menu anchors, RID/GL texture/ObjectDB/resource-in-use shutdown warnings/errors. No error-free shutdown or independent named owner/mentor acceptance claimed. Controlled native/disposable checks only; natural campaign, physical mobile/Web export/performance and real user save unverified. No source cache cleanup/manual edits, generators, bitmap edits, production data, commit/push. Unrelated dirty work preserved. User directly authorized corrections.

## N224 — Lower opaque Basement walls (2026-12-05; user-authorized)
Supersede3m/fade direction: use1.2m visual cap on Basement1–3 and disable camera occlusion opacity fading there. Preserve original high solid collision, fog/support-floor mask, authored GridMap positions and other-stage camera defaults. Bao camera / Lam-Quan stage opt-in, direct request only; no independent acceptance. AC actual three-stage visual heights and opaque materials/blends at former occluder position, unchanged solid collision/fog; relevant native regressions. All existing dirty work retained.

## N225 — Conceal undiscovered decoration (2026-12-05; user-reported bug)
Interpret report as decoration leaking through fog. Static DecorProp builds art under INTERNAL_MODE_BACK nodes, while find_children does not include internal nodes. Scope explicit internal-aware traversal of stage visuals, retaining player/helper/route/projectile exclusions and authored hidden parent visibility. AC real internal DecorProp mesh hidden before discovery, visible after, props/lights/tall meshes do not reveal unknown space. No collision/nav/save changes.

## N226 — Grand frame cropping and Castle-only placement (2026-12-05; user-authorized)
Basement B2 resource directly uses GrandSolar/GrandLunar; audit entire reachable Basement configs/prefabs for all4Grand variants. Replace Basement-only references with existing native Warrior/Mage/EvilWizard1/EvilWizard2 counterparts retaining counts/gates/bosses/IDs. Keep Castle elite references. Inspect current four pre-existing dirty Grand animation libraries without discarding edits; correct confirmed wrong animation binding/cropping only, preserve timing/method tracks/combat stats. User says two Grand sheets cross into another frame when casting; exact cause pending native/pixel audit. No bitmap editing/new AI/teammate approval inferred. AC actual Basement waves contain no Grand assets, Castle keeps variants, native attack frames retain correct texture/one pose/no neighboring frame, existing combat timing unchanged.

## N227 — Reattach torches to current walls (2026-12-05; user-authorized)
Audit current wall-mounted torch models and native wall faces. Target only misplaced/floating known wall-torch positions/orientation/height (including low-wall adjustment); preserve lights/identity/fire art/no new collider or blocked route. Native read-only placement manifest then precise authored transform edits, not a general map/library generator. Review Basement1–3 and Castle fixtures where applicable; no guessing/restoring deleted map walls. AC real torch mounts meet wall face at appropriate height and face walkable room, no floating fixtures over paths, no hidden torch art/glow leak. Audit/results pending.

### N224–N227 final — low opaque walls, decoration fog, Castle-only Grand and mounted torches (2026-12-05)
[x] N224: Basement1–3 visual wall cap1.2m, camera opacity fade off; no cloned fade material registry there. Original high collision/painted GridMap/gates retained; other-stage camera defaults unchanged.
[x] N225: explicit traversal includes internal DecorProp art omitted by find_children; real meshes hide/reveal correctly. Torch anchor is on walkable wall side; authored hidden parents and derived supporting-floor mask retained.
[x] N226: user confirms Grand Solar/Lunar. Only B2regular two scene references change to existing ordinary EvilWizard1/2; no wave/count/ID/timing change, actual Basement batches assert no Grand art or Castle combat. Castle retains4Grand variants. Confirmed two libraries24cast frames get isolated crops and grounded centered offsets; source PNGs/method keys/timing/other animations unchanged. Source major foreign pose pixels1828before ->0after at alpha>=51; minimum own-pose retained98.2327% (up to1.77%overlapping edge trimmed). Native left/right crop checks98/98; default Sprite3D flip does not mirror offsets, so zero-X offsets avoid drift. GrandWarrior/Mage pre-existing dirty libraries preserved byte-for-byte against before snapshots.
[x] N227:33existing wall torches aligned15B1/12B2/6B3 to actual exposed wall face, walkable-facing normal and low-wall height. Only root/model transforms plus camera opt-out change in3scenes; normalized source invariant preserves every GridMap/collision/gate/other property. Castle uses different torch setup, no mounted instances edited.
Verified: native low-wall/decor/torch90; Grand crops both facings98; Castle native combat95; Basement waves with per-actor no-Grand605; gate/support-floor3stage56; fog/hint/corridor15; Player/nav/cinematic57; shared book20; complete practice67 =1103passing,0failed,0SCRIPT ERROR/Parse Error across9selected lanes, all observed exits0. Final isolated editor import exit0. Native pose/low-wall/torch images inspected.21source/trial hashes match. Full diagnostics/results/logs and precise torch/crop/source-invariant manifests: docs/validation/low-walls-decor-grand-torches-2026-12-05/.
Historical exclusions: typed audit/fixture inference, typed GridMap branch and helper bool errors corrected; intermediate87/90identified3X-facing serialized basis directions, now90/90; old49/57pilot coordinates absent from current painted map, current corridor uses real floor/nav/physics without geometry edits. Intermediate54/57wall approach used AI waypoint Y rather than physical settled floor, corrected to57/57. Initial74right-only Grand frame check superseded by98both-facing. Raw failed/intermediate/probe logs retained, excluded from1103.
Known diagnostics remain: vendor BattleFX UID fallback, cheat-menu anchors and RID/GL texture/ObjectDB/resource-in-use shutdown warnings/errors. No error-free shutdown claim. Controlled native fixtures, not a natural campaign/balance study or independent aesthetic acceptance; physical devices/Safari/Web export/performance not verified. No image generation/edit, source cache cleanup/hand edits, map/library generator, production-save/settings access, commit/push. Preserve unrelated dirty work. Direct user scope authorization, no named teammate/mentor sign-off invented.
Every included file and purpose: file-purposes.json in evidence folder. Source-before snapshots are non-executable .txt; generated fixture .uid only received from native disposable import. Restart a running source game to load final resources.

## N228 — Restore B2 yellow route arrow (2026-12-05; before implementation)
User reports missing yellow direction arrow in Basement2 and requests commit text after fixing. Lam/Quan scene-local route / Bao HUD integration directly user-authorized; no independent reviewer agreement. Scope inspect current painted navigation, goal markers, fog exclusions and visibility, then smallest route-guide/marker correction preserving authored GridMaps, combat/gates/save/secret rules and existing dirty work. AC native actual B2 entry, room1->room2->boss->exit directions render toward reachable paths; hide while fighting/talking/dead and preserve completed-campaign exploration policy; B1 route/tutorial regression. Isolated rendered project/custom user directory only. Record baseline/runtime evidence and every included file/purpose. No generator/cache cleanup/production saves/commit/push implied by request to write commit text. Diagnosis/results pending.
N228 diagnosis: rendered native fresh B2 entry arrow visible; restored bsm2_room1=true selects Main2 but route is empty at entry and Room1 exit, arrow hidden. All six authored main gate cells contain wall_doorway_Tsplit in obstacle GridMap; base GridPathfinder rejects every occupied obstacle cell even though doorway opening and live RoomGate govern passage. Focused fix in Basement-only navigation adapter (shared B1/B2 AI+guide, Duy integration boundary now explicit): permit same-layer wall_doorway_ cells only when co-located with an authored live RoomGate; keep all other wall/overhead/cover/closed-gate blocking, rebuild catalog on existing invalidation. No scene/GridMap/physics edits. Verify actual physical doorway walk, complete target progression, closed-gate graph, B1 route/tutorial and Basement waves. Independent teammate approval not claimed.
N228 rendered review: after-boss route exists but low doorway lintel can cover the near-Player triangle. Add depth-independent rendering only to the local direction triangle; remote goal ring remains depth-tested. This preserves opaque walls and fog, avoids changing world geometry or revealing remote objects. Include route_guide.gd in task files (retain prior dirty progress HUD edits). Final screenshots must show arrow through local frame.


### N228 final — B2 yellow guidance restored (2026-12-05)
[x] Native baseline: fresh B2 entry arrow visible, restored Room1 clear -> Main2 selected but empty route/invisible arrow. Main six gate cells have wall_doorway_Tsplit; original Basement graph classified these passage frames as occupied solid obstacles.
[x] Basement adapter permits only floor-level wall_doorway_ cells co-located with actual RoomGate. Closed gate/ordinary solid/overhead/cover/secret blockers preserved. Near-Player triangle ignores depth so lintels do not hide it; distant goal ring keeps world occlusion. Main progress/states/save IDs/timings unchanged; no scene, GridMap, collider or generator edits.
Verified rendered native focused48/48: actual B2 entry->Main1, live Room1 completion->Main2, Room2->Boss, boss->Exit, restored completed-floor route; physically traversed opened frame at(31,1,11), still grounded, closed gate graph/collider blocks, reopen restores; B1post-tutorial connected route; all360B2/329B1non-doorway ground obstacle cells excluded. Talking/dead/engaged guards, no secret spoiler/fog reveal preserved; completed-campaign exploration still intentionally suppresses main-route arrow. Basement waves605/605 and full tutorial with existing shared book dialogue67/67, all observed exits0/0SCRIPT ERROR/Parse Error. Selected720passes. Final isolated editor import0,4source/trial hashes match; final rendered images inspected.
Historical/excluded: initial focused42/48 assumed every wall name started wall_, replaced with actual all-obstacle audit; no product change needed for these6assertions. Standalone tutorial without --with-mentor-dialogue returned65/67 on early movement/jump assertions; no cause/repair claimed, retained separately. Actual game-dialogue tutorial67/67passed. Remaining vendor UID/cheat-menu anchor and RID/texture/ObjectDB/resource-in-use shutdown diagnostics retained. Not an error-free shutdown/full-campaign/mobile/Web/performance acceptance claim.
Files/purposes: levels/level_1/basement_expansion/navigation.gd (Basement graph gated-frame correction; shared B1/B2 AI+guide); levels/level_1/basement_compact/route_guide.gd (only near-Player arrow material depth; prior dirty HUD preserved); tests/b2_route_arrow_check.gd and native .uid (focused actual-scene regression); specs/001-integrate-basement-stage/tasks.md and validation.md (scope/AC/results/history/limits); docs/project-changes-2026-11-14.txt (cumulative handoff). Every evidence file purpose/hash/log/screenshot/before snapshot/commit text indexed at docs/validation/b2-route-arrow-2026-12-05/file-purposes.json.
User direct authorization; no independent named-owner/mentor sign-off invented. Existing unrelated dirty source/resources/cache preserved; no production-save/settings, map/library generator, cache cleanup, actual commit or push. Requested commit message saved at docs/validation/b2-route-arrow-2026-12-05/commit-message.txt. Restart running game to load final scripts.
N228 final housekeeping: removed one added blank EOF line in route_guide.gd; source/trial hash manifest refreshed (code behavior unchanged). Final git diff --check exit0, only existing CRLF normalization notices. No commit/push executed; commit-message.txt is reviewable message content only.

## N229 — Current room/corridor visibility replaces persistent radial fog (2026-12-05; before implementation)
User asks to show only current area; rooms and corridors must not see one another, even previously explored. Lam/Quan Basement visibility / Bao targeting+HUD / Duy encounter/cinematic integration directly user-authorized; no independent owner agreement. Replace radius+permanent-reveal visibility with region partition from actual authored floor/wall/doorway geometry; no map/library generator or production scene/collision/nav/save-ID change. Keep low opaque border walls/supporting floor, decoration/internal meshes/lights, authored hidden-parent state and local route arrow. History may remain for save compatibility but cannot reveal inactive areas. Door seams choose current side without peeking; active combat whole-room visibility, boss showcase limited temporary exception with cleanup, no hidden-target autoaim. AC all3Basement scenes rendered room->corridor->next room in both directions; prior area concealed again, decorations/enemies/lights hidden, whole current room floor visible, real Player doorway crossing, fog/collision/waves/tutorial/reload/cinematic regressions. Audit true component boundaries before final design; legacy radial/discovery tests need explicit superseding rather than false pass. Native disposable/custom-user-dir only; preserve all unrelated dirty state/cache. Results pending, no commit/push/human acceptance.
N229 native component audit: all main door sides split into distinct floor components on B1/B2/B3 without scene edits; hidden annexes remain separate components. First audit fixture accidentally referenced global gameplay classes before autoload and assumed uniform Trigger child names; trial-only fixture corrected, second native audit exit0/no script errors. Rendered review found shared chest/foe offscreen indicators bypassing fog and distant route ring exempted with local arrow. Include ui/chest_offscreen_indicator.gd fog-aware target guard and only exempt local route triangle. Track moving projectiles under region visibility too; no inactive-region projectile flash at creation. Current-area lights must use saved light_cull_mask rather than opacity or energy overrides.
N229 refinement/evidence: native main region fixture initially95/100 exposed supporting-wall overhang revealing neighboring walkable floor; support mask now refuses inactive-region walkable cells. Next99/100 selected a B1 hidden-parent floor for discovery-history assertion; choose actual visible authored floor, no user-visible history rule changed. Breakable B1.5 hurt-volume now forms a permanent visual threshold after open/reload. Native111/111 then114/114 added cinematic release/abort, secret open/entry and airborne enemy floor ownership. Render inspection additionally found default-transparent MultiMesh instance colors while bookkeeping initialized opaque; initialize each real mask instance WHITE and assert actual get_instance_color alpha as well as records. Final114/114 passes with inspected first-visit masking. Earlier114 data-only mask check excluded as final visual acceptance. Initial integration route48/waves605 passed; tutorial did not enter parry after dash and cascaded5assertions, runtime diagnostics being recorded before attribution (not claimed product regression or pass). No gameplay input changes made.
N229 tutorial diagnostic: instrumented copy (logging only, no gameplay state injection) observed Idle/talking=false/movement=true/stamina80/on_floor=true before L, actual Parry/stamina65 after, complete67/67. Unmodified actual-dialogue fixture rerun on final mask source also67/67 exit0; first-run missed-parry/cascading5failures retained without inventing a cause or product fix. Final route48/48 exit0; waves/import final lane in progress. Final focused fixture now permits real camera update before boss screenshot (old capture held camera still), adds assertion actual camera travels toward boss; no production change for this fixture correction.


### N229 final — current room/corridor visibility (2026-12-05)
[x] Basement1–3 visibility is now only current authored floor component, separated by wall/door/gate thresholds including opened gates, hidden passages and breakable B1.5hurt volume. Room/corridor re-conceal immediately on exit; revisits reveal current area again. Entire active room visible beyond old15m radius. Existing discovery flag history retained but cannot grant render visibility; old radial/permanent-reveal assertions superseded, not counted as passed.
[x] Internal DecorProp meshes, torch light_cull_mask, enemies/target assist, moving projectile probe and shared chest/enemy offscreen indicators follow current region. Newly spawned visuals registered before scan interval. Tall/airborne actors assigned underlying floor. Original hidden-parent states preserved. Low opaque boundary walls/supporting footprint retained; inactive walkable cells cannot be cleared by wall overhang. Local yellow triangle stays visible; distant ring obeys region. Each real mask MultiMesh instance starts opaque WHITE; hidden tiles now masked in render from first visit.
[x] Existing boss showcase borrows only its boss component; actual camera moves to visible boss and finished/actor-removal releases region together with original camera/control/pause lifecycle. No boss animation/AI/input/collision/nav/save-ID/schema/scene/GridMap edits.
Verified native rendered focused115/115: all13main thresholds distinct;6physical Player doorway walks both directions grounded; whole current-room mask/transitions validated against actual MultiMesh instance color alpha as well as records; previous area re-covered, active props/torches restore, hidden targets/projectile probe/airborne actor handling, no offscreen marker leak, B1.5real _break_wall->reveal->separate entry, authored hidden parent, pause/live disk-load and cinematic focus/release/abort. Final existing B2route48/48, Basement spawn/wave/gate/reload605/605, full tutorial including existing book Dialogic67/67; all4final native exits0/0SCRIPT ERROR/Parse Error. Total835selected assertions. Final isolated editor import and readonly native3floor component audit exits0. Seven source/trial runtime-file SHA256pairs match. Final room/corridor/secret/actual moving-camera boss images inspected.
Historical failures retained/excluded: trial audit early global-class dependency/Trigger name assumption;95/100then99/100support-footprint leakage and hidden-parent floor selection; old intermediate100/111/114 did not yet include final real-mask/camera assertions. Render found default-transparent initial MultiMesh color despite opaque bookkeeping; initialized real colors and extended tests. First tutorial input missed parry after dash, cascaded5failures/early exit; logging-only probe67 and final unmodified dialogue67passed. No invented cause or gameplay-input repair. All raw logs retained.
Files/purposes: exploration_fog.gd current-region renderer/light/target/showcase and initial-mask fix; new visibility_regions.gd+native .uid readonly spatial partition; route_guide.gd only local direction-exemption metadata (retain prior dirty HUD/N228code); ui/chest_offscreen_indicator.gd shared marker region guard; new tests/room_visibility_check.gd+native .uid actual-scene115checks; main spec/plan/tasks/validation direction/status/results; cumulative project record. Every included evidence/snapshot/audit/log/image/hash purpose is indexed in docs/validation/room-visibility-2026-12-05/file-purposes.json, with results.json and runtime-logs.zip.
Known diagnostics: vendor UID fallback/cheat-menu anchor plus RID/GL texture/ObjectDB/resource-in-use shutdown warnings/errors remain. No error-free shutdown claim. Controlled selected native evidence, not natural full campaign/human aesthetic/newcomer/independent named-owner acceptance. Physical mobile/Safari/Web/export/performance benchmark unverified. Partitions follow existing2m authored layout and marked gates/secret boundaries; future unmarked openings may need a threshold. No production-save/settings, source cache cleanup/hand edit, map/library generator, commit/push. Existing unrelated dirty state preserved. User directly authorized scope; restart source game to load final scripts.

## N230 — Tight unknown-area borders and permanent visited-room vision (2026-12-05; before implementation)
User image shows corridor wall arms/supporting-floor strips protruding while inside B1combat room. Latest clarification supersedes N229 re-conceal policy: entering a room/corridor permanently reveals that region, leaving must not hide it. Keep unknown regions concealed, without wall/floor protrusions. Scope Basement fog and renderer-only wall-cell metadata, existing current-region fixture update and focused edge/save checks. Lam/Quan area presentation/Bao camera/target integration directly authorized; no independent review sign-off. Static suspects: nearest-region fallback applies to structural walls plus expanded AABB/threshold adjacency, revealing corridor arms. Use exact authored wall cell/direct neighboring floor ownership, wall-cell footprint support only; preserve room border corners and low opaque wall/collision. Persist visited room seeds in additive stage-local flag distinct from old radial/cinematic/history-reveal data; actual Player crossing grants vision, cinematic/legacy reveal cannot mark unknown region visited. AC native B1Room2 screenshot-like entrance, B2/B3 threshold borders, no orphan wall arms outside revealed border; actual crossing retains prior area, new load/reload retains visited seeds, unknown areas/secret parent/targets remain hidden and boss focus temporary. No scene/map/nav/collider/generator/cache cleanup/production saves/commit/push. Record all included file purposes, actual baseline/final diagnostics and limitations.
N230 native baseline: before correction B1Room2 entrance reproduces6visible unknown-corridor wall arms, B2/B3each7under old current-only policy; readonly border3/3failed. After exact authored-cell ownership, border3/3passes and B1screenshot-like arms removed (known starting region legitimately stays visible under clarified permanent policy). Updated room fixture118/118 native passes: all previous traversal/props/projectile/airborne/cinematic cases now assert entered regions stay visible, new scene+disk reload restores seed history, legacy reveal cannot mark unknown region entered, boss temporary focus adds no visit seed. Camera change is one render metadata assignment only; no collision/height/nav edit. Add tests/room_border_check.gd+native .uid for report-specific future regression. Integration/import final checks pending.


### N230 final — permanent entered-area vision and tight unknown borders (2026-12-05)
[x] User clarification supersedes N229re-conceal: Player-entered room/corridor stays visible after leaving, returning and save/reload. Persist additive room_vision_v1:<stage> dictionary of stable authored floor-cell seeds. Only actual Player area selection marks entered; legacy radial/cell reveal and temporary boss focus do not. Old radial saves are deliberately not treated as proof of area entry; old versions may need revisiting a region once. Clear flags/save IDs/room state unchanged.
[x] Source camera adds exact authored wall-cell center metadata only. Fog structural walls use cardinal neighboring revealed-floor ownership (diagonal fallback for pure outer corners), with no nearest-room fallback or expanded-AABB reveal. Supporting floor only under exact wall tile. Unknown-only corridor wall arms disappear; known starting/revisited regions legitimately remain visible. Low opaque walls/original physical collisions untouched.
Baseline native report-like B1Room2 entrance reproduced6unknown wall arms, B2/B3each7, border0/3. Final border3/3with0unknown-only arms per floor, final images inspected. Updated focused121/121covers permanent room+hall visibility,13main thresholds,6actual Player doorway traversals/grounding, internal props/torches, unknown targets/projectile probe, airborne ownership, B1.5open/entry, pause, true disk recovery after BOTH in-memory seed references cleared and new scene restoration, actual boss-camera focus/release/abort without permanent visit. Existing B2route48/48, Basement waves/gates/reload605/605, full tutorial with shared book dialogue67/67;5final lanes844passing,0failed,0SCRIPT ERROR/Parse Error and all observed exits0. Isolated editor import0. Six source/trial runtime-file hashes match. Camera normalized-before equality confirms only one metadata line changed, not height/fade/collider code.
Files/purposes: levels/level_1/exploration_fog.gd (entered-seed persistence, visible union, exact wall owner/support reveal); levels/level_1/visibility_regions.gd (stable seed keys and cached wall owners); scenes/camera/wall_occlusion.gd (authored-cell render metadata); tests/room_visibility_check.gd (updated permanent-policy121checks); new tests/room_border_check.gd + native .uid (3floor report-specific regression); main spec/plan/tasks/validation (clarified policy/scope/results/limits); docs/project-changes-2026-11-14.txt (cumulative handoff). All evidence/report image/source-before/screenshots/logs/results/hash purposes indexed at docs/validation/visited-room-borders-2026-12-05/file-purposes.json.
Historical exclusions: N229115/115describes superseded re-conceal semantics; intermediate N230118/118preceded3stronger disk-recovery checks. Raw before/intermediate/final logs preserved. Existing BattleFX UID fallback/cheat-menu anchors and RID/GL texture/ObjectDB/resource-in-use shutdown diagnostics remain; no error-free shutdown claim. Controlled native fixtures, not natural full campaign or independent visual/newcomer/teammate/mentor sign-off. Physical devices/Safari/Web/export/performance benchmark unverified. No production-save/settings, map/library generator, source cache cleanup/hand edit, authored scene/GridMap/nav/collision edits, commit or push. Preserve all unrelated dirty state. Direct user authorization; restart running source game to load scripts.

## Spike-Tile mẫu ở B1/Room1 (2026-12-05)

Godot 4.7.2, bản sao cách ly. Headless và Compatibility đều đạt 11/11. Fixture dùng phím D bước lên A và đi xuyên B, đối chiếu mesh KKD item 101, thấy hai trạng thái và kiểm hoạt động riêng từng instance. A lộ gai ngay, giữ trong 3,5 giây rồi rút trong 0,32 giây. Ba tick liên tiếp cách nhau 60 frame vật lý, mỗi tick 0,5 HP. Đứng lại làm bẫy mở chu kỳ mới. Bước ra dừng sát thương, qua B nhanh không mất HP. Đã xem hình cracked và exposed trong góc chơi.

Đối chiếu scene B1 đầu phiên xác nhận chỉ thêm PackedScene và hai node, không sửa GridMap và không sửa Lava-Tile. Luồng onboarding của working tree đầu phiên vẫn báo thiếu Room1/Gates/Exit1, chưa xác minh toàn tuyến. Cache UID có xung đột sẵn, giữ nguyên. Không dùng save thật.

## Gate khởi tạo và bẫy Basement 1–3 (2026-12-05)

Godot 4.7.2, bản sao có cache và user:// riêng. Tái hiện trước sửa: Room1/B1 lưu exit_gates = [null] khi Gates/Exit1 bị mất. BasementRoom._ready gọi _complete và lỗi tại open, onboarding cũng tìm cùng đường dẫn và lỗi. Cuối lượt khôi phục gate KayKit tại khung GridMap hiện hữu và liên kết NodePath. Các mảng gate trên ba tầng nạp hợp lệ, không còn lỗi đó. Runtime xác nhận Tutorial đóng gate và handler hoàn thành thực hành mở lại; fixture kiểm riêng wave thực tế ở các phòng mới có bẫy.

- B1 Room3 có 4 Spike ở cánh đông và 1 Lava ở cánh tây. B2 Room2 có 4 Spike và 4 Lava theo viền 3×3, ô giữa trống. B3 BossRoom có 1 Spike và 1 Lava hai bên trục nghi lễ.
- Headless 30/30, Compatibility 30/30. Kiểm 15 tile đúng prefab/script, có sàn đỡ, vị trí tâm thông thoáng, nằm trong vùng trigger và tách khỏi checkpoint, cửa và marker spawn. Dùng phím S bước lên bẫy ở cả ba phòng. Xác nhận trigger bắt đầu combat, khép cổng vào và sinh wave đầu đủ sự kiện ở cả ba. Đã xem các ảnh runtime. Không sửa các mảng GridMap, tài nguyên/cấu hình wave hoặc script bẫy.
- Chưa chơi toàn tuyến, chưa dọn toàn bộ các wave hoặc thử toàn bộ Tutorial bằng tay. Có cảnh báo UID/anchor và tài nguyên lúc thoát. Xung đột UID cache đầu phiên giữ nguyên. Không dùng save thật.


## N231 — Resolve Special-Tiles merge (2026-12-05; before verification)
User authorizes active features/visualchanged merge HEADf5c55905 with incomingf6166009 and actual Room1/B1 Magic/Lava/Spike checks, including subtle crack visuals. Lam/Quan tile/map/checkpoint, Bao fog/tutorial, Duy Grand integration directly authorized, no independent sign-off. Six unmerged paths snapshotted stage1/2/3. B1three scene conflicts keep HEADnode IDs, preserving automatic tile/gate additions. Solar/Lunar libraries resolve exactly to corrected HEADcrop/offset resources; incoming differs only at those cast visual keys, timings/method tracks preserved. Union both docs/task/validation histories, verified all ordered lines retained. Preserve staged source caches, existing auto-merged Castle waves/export exclusions/pillar assets. First resolver guard stopped before writing because it confused existing72-character journal separators with7-character Git marker; corrected exact marker validation. Old trial import after that stop is not merged-source acceptance. Existing B1has authored MagicA/B sample despite copied note no map uses teleport; preserve/test. AC no6unmerged entries/markers, isolated merged import and actual tile charge/cancel/bidirectional/arrival lock/safe landing, Lava/Spike damage/burn/cooldown/contact and visual states, checkpoint pillar/save, relevant fog/Grand/tutorial/encounter regression. No generator/production-save/cache cleanup/commit/push. Every staged file/purpose and evidence/diagnostic/limit to inventory. Runtime pending.

N231 integration review: incoming editor save also renamed B1rootStage->Stage2 and moved editor Player pose11,1,13->21.095318,1,8.805227. Restore HEADStage name (Stage.gd/Node3DFactory name contract) and original Player spawn pose; preserve actual checkpoint IDs/Spawn and all tile coordinates. Incoming Room1gate swaps equivalent encounter_doorway prefab to same script+separate non-colliding Doorway GridMap; keep that authored arrangement, validate actual collider/tutorial. No existing GridMap cells changed by resolution. Native merged import0, no parse/script errors; resource shutdown warning remains. Runtime tile checks pending.
N231 tile runtime: first native fixture verified all three tile paths through78assertions but checkpoint subroutine assumed nonexistent PillarVisual/Stone child; engine emitted SCRIPT ERROR while parent still printed78/78/exit0. This run is explicitly not final acceptance. Correct fixture to actual PillarVisual MeshInstance3D and rerun full lane; no checkpoint production fix needed. Python static GridMap audit first used Windows default cp1252, rerun UTF-8: every existing B1GridMap body exact HEAD-match; only new non-colliding Doorway grid added. Native images inspected: crust/cracks visible but thin/low contrast against stone floor; exposed spikes and lava/burn obvious. This merge preserves art without claiming HD readability improvement or human approval. Actual telemetry: Lava first damage60physics frames after activation, next120frames; Spike0.5HP at60frame intervals; continue final checks.


### N231 final — Special-Tiles merge resolution and native verification (2026-12-05)
[x] Resolve6unmerged paths between HEADf5c55905 and incomingf6166009 on features/visualchanged. B1keeps HEADconflicted node IDs, Stage name and original Player pose; preserves incoming6Room1sample tiles (2Magic/2Lava/2Spike), sparse5Room3/B1+8Room2/B2+2BossRoom/B3hazards, equivalent restored gate script+separate non-colliding Doorway. All existing Basement1–3GridMap bodies exact HEAD. No generators/scene native resave.
[x] GrandSolar/Lunar resolved exactly to HEAD's corrected cast crop/offset libraries; timing/method/other animation shared edits retained, no frame-bleed regression. Cumulative docs/tasks/validation union retains all ordered lines of both sides, historical incoming claims kept separate from current validation. Existing staged generated cache configs byte-for-byte preserved; no source cache edits/cleanup/import. Automatic merged new pillar/mesh/shader/scripts, Castle UID-only additions, .gitignore and reference-PNG export exclusions retained.
Verified actual Room1/B1native84/84: Magic charge/pause/cancel/full A->B/B->A/receiving-exit lock/invalid pair/blocked landing; Lava opens crust, independent material/second instance unaffected, native1HP first at60physics frames then120interval, owned burn removed on exit and4scooldown; Spike native three0.5HP ticks at60frame intervals, exposure/retract/repeat, fast contact without full tick; real authored f1_start pillar stone/runes/contact saves original stage/id and activates blue shader. Runtime closed/open trap/magic/pillar images inspected. B1actual sample Magic pair exists despite incoming copied summary saying no map uses teleport, preserved/tested without spreading it elsewhere.
Final relevant regressions: Grandnative98/98, current permanent-region fog121/121, full tutorial with book Dialogic/checkpoint67/67, actual3Basementwave/gate/spawn/reload605/605. Five final lanes975passing/0failed/0SCRIPT ERROR/Parse Error, all observed native exits0. Final isolated editor import0. 46source/trial resource/fixture hashes match. Godot Compatibility, private user:// only.
Historical exclusions: initial resolver guard confused long journal separator and stopped before write, old-trial import excluded; first fixture78/78/exit0contained SCRIPT ERROR at nonexistent PillarVisual/Stone, rejected; intermediate82/84custom checkpoint at(7,13)had blocked/uneven approach, actual activation/rune passed; final uses authored f1_start and84/84. Static audit cp1252read error corrected withUTF-8. All logs preserved, not relabeled acceptance.
Files/purposes: exact inventory of every initial staged incoming file,6conflict resolutions, new tests/special_tiles_merge_check.gd+native .uid, snapshots/logs/images/results/metrics/hashes at docs/validation/merge-special-tiles-2026-12-05/file-purposes.json. B1scene node/gate/tile reconciliation;2Grand libraries corrected HEAD retained;3shared cumulative/planning records union+N231results; all incoming tile/checkpoint assets/import/settings/resource UID/export changes preserved with individual purposes there. No unrelated change discarded.
Known limitations: closed Spike/Lava cracks are thin/low contrast against stone at gameplay zoom, especially under Player; no HD/readability improvement or human aesthetic approval claimed. Vendor UID fallback, cheat-menu anchors and RID/GL texture/ObjectDB/resource-in-use shutdown diagnostics remain; not error-free shutdown. Controlled fixtures, not natural full campaign, physical devices/Safari/Web export/performance or independent teammate/mentor sign-off. User directly authorizes integration. No production-save/settings, source cache cleanup, generators, commit or push. Final Git index/marker/whitespace audit and staging recorded below.

N231 Git housekeeping:6conflicts now stage0/no unmerged entries. First staged diff --check reported historical markers in newly archived loose before-snapshots, not resolved gameplay files; pack24before/conflict/stage1/2/3texts into source-before.zip, verify each member byte-for-byte, remove only those new loose task files. Inventory/results updated. No gameplay change or source cache edit. Final marker/whitespace/index checks next; no commit/push.

N231 final audit: removed one extra EOF blank line in new fixture only, refreshed matching source/trial hash (no behavior change). Git ls-files -u empty, active staged text exact-marker scan0, every staged path individually covered by file-purposes inventory. Before-snapshots24members remain verbatim in zip. All6reported conflicts resolved/staged; merge remains ready for user commit, no commit/push by agent. Final staged/worktree diff --check rerun below.

## Web performance — 2026-12-05 final local evidence
Scope/AC, shared loading/BattleVFX/HUD/Web packaging review boundary and full file inventory at docs/validation/web-performance-2026-12-05/README.md. Native Godot4.7.2Compatibility67/67 and Edge158single-thread Web release67/67 pass. Comparison substitutes original HUD only,66/66 each; native600refresh50.526ms->28.200ms, browser61.0ms->34.2ms, unchanged StyleBox signals9600->0. Not full-game FPS or before/after loading evidence.52preparations paused/covered, cache identity/cleanup/title/reentry/invalid-scene recovery verified. Texture width*height*4estimate84341760bytes(80.43MiB), resident across title, excludes other memory. First entry23.68s native/23.708s browser includes all scene work, no claim faster loading. Web pack128388932bytes, minus10020016from same-source pre-exclusion pack; development entries0, runtime scripts4/4 retained. Production export0 and fresh browser title screenshot inspected,8source/trial hashes match, whitespace clean. Original source cache/real user data unchanged. Native/export shutdown RID/texture/ObjectDB/resources warnings/errors remain, exit0not error-free shutdown. Excluded fixture mistakes: lazy loader queried too early, then obsolete FIRST_STAGE; final uses NEW_GAME_STAGE. No physical device/Safari/low-memory/live deploy/sustained combat FPS/editor suspension/full campaign/independent acceptance verified. No generator/commit/push/publication.

Web performance late cache/artifact correction: final ZIP116551071bytes,9root entries/index and pack128388932bytes verified. Late Git tracks .godot/scene_groups_cache.cfg and uid_cache.bin changes. No task source import or cache hand edit; open editor refresh plausible, provenance unproven. Preserve/review, do not reset. Supersedes earlier broad source-cache-unchanged claims; real user data untouched and8runtime/confighashes still match. Browser automatic fullscreen without gesture denied; normal canvas menu verified. No new gameplay implementation.

## HUD symbol assets — 2026-12-05 final
Actual Player/HUD native20/20, Web release20/20landscape1280x720 and20/20portrait720x1280; inspected heart/empty diamond/star images with no tofu in replaced positions, equipped fire art and numeric/key/cooldown labels intact. Empty mobile skill2/ultimate icon remains null; equipped ultimate non-null.3generated transparent source PNGs retained, imported64px each (~48KiBtotalRGBA),8038bytescombined packaged texture payload. Final Web production export0, fresh browser title startup pass, finalpack133938236bytes with0output/tests/tools/docs/specs/scratchentries; ZIP root-index and embedded pack verified, supersedes prior ZIP.10/11post-exporthashes match, trial project.godot Dialogic example_diatog registry-line normalization disclosed; sourceGit-clean and dtlexists. Full evidence/filepurposes/prompts and limits at docs/validation/hud-icon-font-2026-12-05/README.md. Initial browser-before-export HTTP failure excluded; intermediate31snapshot-entry pack rejected and rebuilt after reapplying Web output/*. External referencePNG/other-platform export edits and dirty source caches preserved. Native/export UID/anchor/RID/font/texture/ObjectDB/resources-in-use shutdown diagnostics remain, not error-free shutdown. No gameplay/input/map/AI/save-schema change, real-userdata, cache handedit/reset, generator, commit/push/upload or independent sign-off. Physical phones/Safari/fullcampaign not rerun.

### Restore walls, original mechanisms and Garden route — final 2026-12-05
[x] B1–B3 visual wall height restored1.2->3m using per-scene overrides; opacity policy/solid collision unchanged.24authored GridMap node bodies byte-equal snapshots (14B1/8B2/2B3). Wall-mounted torches remain at their existing valid low mount on taller wall.
[x] B1 restored original F lever; B2 restored two independent F seals, no active crate boards. Six exact recovered original mechanism scripts/scenes/UIDs plus two-seal variant; stable b1_annex_2/b2_annex_2 and reward IDs, partial old seals and completed rewards retained. Completed crate saves remain completed through same clear flag; unfinished crate-board state remains ignored/preserved. Post-Fairy annex unlock unchanged. Nearby optional text describes lever/two seals again.
[x] B3 scene-local route uses actual bsm3_boss victory flag and existing yellow arrow/ring/objective to ExitToGarden(68,1,19); absent before clear, resumes after completed disk load, suppresses talk/dead/paused state when updated. B3 finder now uses existing B1/B2 doorway-aware adapter: open doorway frames navigable, live closed RoomGate still blocks. Shared integration effects: B3 native enemy path queries use same adapted finder; no shared navigation script, AI tuning, mesh library, generator, floor/collision or save-schema edit.
Verified native rendered47/47,0failed/0SCRIPT ERROR/Parse Error/ERROR, engine exit0; final isolated import0 and main-menu startup0. Real F and light/lever states, single/partial/two seals and disk reload, completed/opened chest no respawn, actual Fairy intro/full showcase and native terminal-phase lethal damage/cinematic completion, arrow before/after/reload, closed/open native navigation, actual grounded movement through exit gate and real Garden scene transition. Inspected B2 mechanism/3m walls and B3 victory/corridor arrows.15runtime/test/config source files hash-match trial;24painted GridMaps unchanged. Full included-file purposes, hashes, images and logs: docs/validation/restore-walls-mechanisms-garden-2026-12-05/file-purposes.json,source-trial-hashes.json,results.json. Fixture guard uses only disposable ArcanaVisualTrial user://. Source caches/production saves/settings not edited/reset.
Known errors/history: first fixture43/46 had no B3 navigation through doorway frames and a null Garden quiet callback; corrected/rejected, not acceptance. First import saw not-yet-imported incoming symbol fonts and copied output/Git sample files; trial-only .gdignore excludes development directories before final import. Pre-existing main_menu.gd:553 confirmation copy had missing indent, fixed only that tab while preserving dirty symbol UI edits; final startup passes. Existing vendor UID fallback/cheat-menu anchors and final-import2ObjectDB shutdown warnings retained; no warning-free claim. Existing1.2m low-wall and active crate-only fixture expectations superseded, complete old suite not claimed passing. Controlled terminal boss probe, not natural full fight/campaign; no Web/device/export/deployed verification, prior exported Web package unchanged. Current user authorizes scope; no independent owner/mentor/reviewer agreement. No staging/commit/push/publication.

## Decor và collision Basement 3 (2026-12-05)

Godot 4.7.2 trên bản sao có cache và user:// riêng. Tái hiện trước sửa bằng ray xuyên vào vách nứt tây hành lang và thùng ở (27,-13), cả hai không trả hit. KKD item 192, 125 và 497 không có shapes. Sau sửa, collision scene-local 21 shape, gồm 18 wall_cracked có lõi 4 × 3 × 1 m, 2 cột và 1 cụm thùng dùng mesh làm trimesh. Cột/bàn/ghế ritual dùng box vừa footprint. Dữ liệu Floor và Wall đối chiếu nguyên vẹn với đầu phiên.

Headless 28/28 và Compatibility 28/28. Ray qua cả 18 mặt nứt, vùng thùng, hai cột ở cửa và bảy prop ritual. A/D/S thật chạm hai vách hành lang, tường thường, bàn thờ và đi tiếp qua cửa đã mở. Fixture dùng save thử đã clear boss và nhận ấn để tránh menu thưởng tự bật. Kiểm sáu torch gốc có tỉ lệ 1, ánh đặt ở đầu đuốc và không còn khối lửa rời, kiểm hướng hai banner. Đã nhìn ảnh gameplay hành lang, tường phòng boss, bàn thờ và decor tường bắc. Còn chẩn đoán RID/ObjectDB khi thoát; chưa kiểm toàn bộ trận boss/toàn tuyến/Web.


## Decor và hành lang Basement 1–2 (2026-12-05)

Mốc đối chiếu là gateway 8 m và ô sàn 2 m trong castle_b2.tscn. B1/B2 dùng khoảng cách tim tường 8 m tại các đoạn hẹp đã nới. Đo ray được 7 m thông thủy trên chín đoạn tuyến chính và hai đoạn ngang Annex. Quét sàn và khoảng đi bằng capsule qua sáu tuyến chính và hai Annex. Trên mười cổng encounter, ray theo ba làn khi mở/đóng, kiểm thanh sắt và collider sau tween gốc, rồi đi bằng A/D/S qua ba cổng mỗi tầng. Sau khi nhánh dẫn Annex được mở rộng, Fairy Seal vẫn chặn khi chưa có cờ bsm3_boss và tự nhả khi đặt cờ. Ba lần thử đầu phát hiện cạnh GridMap và FloorBoundary cấn vào miệng cổng, đã chỉnh ô tiếp giáp và chạy lại.

Godot 4.7.2 trên bản sao với cache và user:// riêng. Headless trên nguồn cuối 76/76, gồm ba ray decor treo trong phòng Annex. Compatibility 73/73 đã kiểm bằng camera gameplay hai tầng, nhánh Annex, decor chính và ảnh cổng mở/đóng. Ray 33/33 prop có hộp collision, đếm bảy collider bổ sung ở B2; 27 đuốc nguyên mẫu có mặt tường đỡ và ánh sáng ở đầu đuốc. Kiểm này dùng cờ hoàn thành encounter thử nghiệm và gọi trực tiếp API cổng để cô lập hiệu ứng, không đại diện cho kiểm thử đánh đủ wave, chuyển tầng tự nhiên hay bản Web. Log còn cảnh báo UID của tài nguyên vendor/UI và chẩn đoán dọn bộ nhớ lúc thoát. Không dùng dữ liệu lưu tiến độ thật.

Godot --headless --editor --quit import trên bản sao cuối thoát mã 0; còn cảnh báo UID vendor và ObjectDB khi đóng editor.


## Giải cứu tù nhân Basement 3 (2026-12-05)

Dùng bản sao Godot 4.7.2, cache và user:// riêng. Import editor lần cuối thoát mã 0. Compatibility 34/34 và headless 37/37. Lượt Compatibility dùng phím F tại vùng tương tác thật, phím B mở Túi đồ, chọn trong Dialogic, cửa Basement 3 → Garden và Garden → Basement 3, gọi respawn thật và đọc lại JSON từ đĩa. Kịch bản đưa Foxy đến gần điểm kiểm, dùng hàm nhận sát thương gốc để kích hoạt pha 2 và đòn kết liễu Dark Fairy, thấy cinematic và menu Cổ thư giữ nguyên. Vật phẩm văng từ boss và ray kiểm nền trước khi đáp. Đã xem hình Cage khóa/mở, NPC bước ra, chìa và mục quest trong Túi đồ.

Thu hoạch Bông cải, Dưa leo và Dứa từ bản ghi luống cây đã chín và đã chạy ba nhịp, rồi dùng luồng chế có UI Garden để lấy Bình hồi phục. Trao thành công trừ đúng một bình và hai nông sản khác loại, trao một blood_rune. Ca thiếu nông sản giữ nguyên bình. Lượt headless nạp lại scene qua fixture vì transition gốc chờ frame_post_draw, đồng thời thử save cũ đã clear boss mà chưa có quest. Kiểm lại một chìa ở điểm dự phòng, khóa trao lặp, bảo toàn key/cost/reward qua snapshot và tải save. Chưa trồng rồi chờ cây chín bằng tay, chưa đánh toàn trận boss bằng điều khiển thông thường hoặc test bản Web.

Các lượt thử sớm bị menu Cổ thư pause khi cố nhặt chìa và fixture headless không thể chờ màn chuyển cảnh. Fixture cuối xử lý menu bằng luồng có sẵn, dùng Compatibility cho đổi cảnh thật và mở panel chế thuốc trước khi gọi thao tác chế. Còn cảnh báo UID vendor/UI và chẩn đoán giải phóng RID/texture/ObjectDB khi thoát; không có lỗi script trong hai lượt đạt cuối.

Sprite lưu tại assets/npc/b3_prisoner/prisoner.png, tạo bằng ImageGen tích hợp với nền trong suốt. Prompt: “Create a single original in-game pixel-art sprite for a fantasy dungeon prisoner NPC. The attached character sheet is a visual reference only. Draw ONE front/very slight three quarter view full-body adult rugged ranger with shaggy dark hair, tan skin, tired face, one pale gray wolf-fur shoulder mantle and dark brown leather clothes, upright relaxed arms, boots, feet on the same line. Restrained earth tone palette, crisp hard pixel edges, drawn as a coherent 42–56 pixel-tall low resolution RPG sprite, nearest-neighbor look, suitable for downsampling. Character centered and fills most of frame height. True transparent background including around boots; no floor, no shadows beyond silhouette, no captions, no grid, no other poses or props.”

## UI, backdrop, ấn, FX và checkpoint — 2026-12-07

Implementation/evidence boundaries: direct user requests authorize presentation, cross-floor active inscriptions and new-floor nearest checkpoint integration; no independent owner/reviewer sign-off. Detailed final instructions/choices, tests, file purposes, source licenses, source/trial hashes and failed historical lanes in docs/validation/pixel-ui-2026-12-07/README.md.

Verified in isolated Godot4.7.2 Compatibility: release-ui48/48, gameplay-background42/42 across7campaignStages, Garden34/34, B2/B3shop87/87, Foxyparry720checks0fail, inscriptions57/57 after automatic-checkpoint changes + fresh-process reload1/1, nearest-arrival62/62. All these recorded exits0; final isolated editor import0 with no Script/Parse/Shader error in final acceptance logs. No real saves/settings/cache edits.

Inscription actual UI confirmation, B1->B2->B3->Garden->Castle transitions, replacement, disk serializer/load, actual checkpoint respawn and old per-floor migration retain active3slots; actual inherited parry effects verified. Purple burst is visible while paused before book frames and auto-cleans. Nearest checkpoint test writes destination/save snapshot before physical contact on all six new scenes (distances2–6m), uses real respawn on each, selects grounded CastleF2 while contact monitoring is disabled, rejects dead actor and restores by disk continue. Summit uses real existing prefab placed on landing, no geometry change.

Esc Tower of Arcana title and inner text fit at1280x720,844x390,720x1280. Shop card names/stats/prices/actions contained at those sizes; fixed wallet and input still work. Original Foxy24-row sheet/animation/weapon presentation restored, title/loading/dialogue use Foxy. Stage background below3D shares WorldCycle resource; B2SkyAscent background override fixed without removing sky/reflection logic.

Non-passing checks retained: weapon_combo_check132/157,25fail; day_night_indicator_check38/46,8fail. These results do not establish pre-existing root causes and are not represented as passes. Known shutdown RID/texture/font/ObjectDB/resource messages, vendor UID fallback and existing cheat-menu-anchor warnings remain. First cold import/fixture parse failures, UI34/36, B2background41/42 and old merchant-name86/87 lanes rejected/superseded explicitly. No physical phone/Safari/Web release/performance/full natural campaign/climb/independent acceptance; no stage/commit/push/publication.

## Tutorial spotlight nâng kỹ năng — 2026-12-07

Implemented: B1 Lesson.BOOK now starts the book's guided tutorial after the opening transition. The dim overlay exposes only the active form/skill node or confirmation button; clicking outside, Escape/book toggle and zoom are blocked. The lesson advances after the guided active skill purchase. Skill-tree level gates are removed from definitions, purchase eligibility and tooltips; other purchase rules remain.

Verification not run: no Godot fixture/render/runtime in this turn. Spotlight hit-testing/CanvasLayer scaling, narrow layouts, step progression and sample-wave sequencing remain runtime-unverified. No independent review agreement claimed.

## Player giữ khoảng cách, tường luôn đục — 2026-12-07

Implemented: CameraRig wall-occlusion fade default changed to false. After the user clarified that the wall collision itself should be larger and reported Lam/Quan approval, the global Player `safe_margin=0.25` experiment was superseded/removed. A new Basement-only helper duplicates the shared MeshLibrary locally at runtime and expands existing BoxShape collision by0.25m on each horizontal side for all `wall*` items in Basement1–3; source library and non-Basement users are unchanged. Approval is user-reported; the specific approver is not independently observed. Wall variants without an existing BoxShape are not altered.

Verification not run yet: required rendered wall approach, visible clearance, opaque-wall view, doorway/stair/dash traversal and existing passage regression remain pending. Do not claim runtime behavior fixed. No independent reviewer agreement. See cumulative project-change record.
Working-tree note: `scenes/player/player.tscn` also has a distinct root-collider/transform diff preserved outside this implementation. Its origin and effect are not established by this wall-buffer scope.

User extension implemented: fixed camera pitch increased50°→55°; Basement local wall BoxShape padding increased0.25m→0.35m per horizontal side. Rendered camera framing, wall clearance, doors and traversal remain runtime-unverified.

Clarified1.2m setting implemented: local wall BoxShape depth (Z) is now at least1.2m total; X padding remains0.35m per side and the camera pitch remains55°. `git diff --check` only; no Godot rendered validation.

Large invisible foot blockers implemented in the Basement helper for solid `wall` tiles: non-rendered StaticBody with BoxShape sized from tile width+0.7m,1.2m high and2.0m deep, positioned from the original wall collider's bottom edge. Door/arch item names are excluded. Not runtime-verified: actual standoff, map cell transforms, doorway clearance and physics rebuild remain to be checked in Godot.
User requested25% larger blockers. New dimensions are base per-tile BoxShape dimensions multiplied by1.25, nominally5.875×1.5×2.5m. No rendered scene/physics validation run; corridor/door blockage remains unknown.
Latest user steering restores fixed camera pitch to50° and raises blocker scale to1.35, nominal dimensions6.345×1.62×2.7m. Static values updated; Godot framing/collision/traversal are not runtime-verified.
Latest image-driven tuning: blocker depth base increased2.0→2.3m, final depth3.105m; width narrowed6.345→6.11m, height1.62m, camera50° and bottom anchor retained. User screenshot reports/illustrates Foxy still partly occluded; this incremental adjustment is not yet runtime-verified.

Bed-decoration removal request received2026-12-08. Static locations: B1 Ossuary's reusable CryptChamber (two bed frames/two bedding props), Garden RestPoint (visual bed frame/bedding plus functional day-night rest interaction), and Castle F2 Barracks (four beds/three bedding mats and bed collision). No bed-map source edits made; waiting for Lam/Quan approval under the ownership rule. Planned scope preserves the Garden rest interaction and excludes Castle B2 CloudBed platform tiles.


## Mini Map gameplay (2026-12-06)

Mốc `features/visualchanged@51f37f86`. Bản sao Godot 4.7.2 với cache và user:// riêng, script/input thử dùng đúng file nguồn (InputEventKey serialize theo định dạng project). Headless 30/30, Compatibility 33/33, đều thoát 0. Xác minh Room2 qua chuyển vị trí và trigger thật, trạng thái khóa qua RoomGate gốc, lưu khám phá qua ExplorationFog, checkpoint qua API gốc, rương B1.5 qua hàm mở rương và save gốc, M qua InputEventKey, Continue/New Game/respawn qua GameManager và chuyển cảnh thật. Kiểm B2/B3, Garden gồm farm/path từ scene, hai mặt bằng Castle và cổng tháp Castle B2. Kiểm menu bản đồ lớn B1 và HUD gọn Garden qua góc nhìn gameplay.

Các ca B1.5/Annex, Dark Fairy, Traveler và Prisoner dùng cờ có kiểm soát để thử Mini Map đọc đúng dữ liệu. Chưa chơi lại trận boss, đập tường B1.5, hội thoại/trao vật phẩm đầy đủ bằng tay, tự đi cầu thang Castle hoặc chạy Web/mobile. Nhánh Traveler lấy tọa độ NPC/hình học có sẵn, chưa kiểm toàn bộ đường vào. Trục thông tin Annex trước Garden là tuyến quay lại gợi ý, không phải khóa mới. Tiếp tục từ save cũ dùng dữ liệu hiện có; Garden/Castle chỉ ghi các vùng được khám phá từ lần dùng tính năng trở đi. Nhãn checkpoint theo checkpoint đang hoạt động của gameplay. Chẩn đoán UID vendor/UI và RID/texture/ObjectDB lúc đóng engine còn xuất hiện; không phát sinh lỗi script trong hai lượt cuối.

## Mini Map sau góp ý (2026-12-06)

Giữ mốc features/visualchanged@51f37f86. Kiểm bản sao Godot 4.7.2 với APPDATA và save thử riêng. Headless 36/36, Compatibility 36/36, cả hai thoát mã 0 và không có lỗi script trong lượt cuối. Kiểm layout không đổi khi Foxy đi giữa phòng, mũi tên quay hướng đông/bắc và giữ hướng khi đứng yên, HUD gọn bằng 40% kích thước cũ, phím M, click thẻ B2/B3/Garden/Castle F1/F2/Castle B2, nút thu gọn/mở rộng, vị trí Foxy không đổi khi xem map khác. Đối chiếu Merchant B2/B3/Garden, Prisoner trước/sau quest, Traveler trước/sau quà, boss trước/sau clear, rương chưa nhận/đã nhận. Save/load của bản thử phục hồi thẻ đã thăm, New Game xóa danh sách cũ. Đã xem ảnh render HUD gọn và expanded trong bản thử.

Lượt Compatibility đầu bị thoại cốt truyện B1 che HUD và nhận click, nên kịch bản cuối đánh dấu các thoại đã qua trong save thử và chạy lại thành công. Chưa chơi trọn tuyến bằng tay, chưa đối chiếu Web/mobile, chưa có reviewer acceptance. Rương boss dùng cờ chest_loot để hiển thị mở khi đã nhận, đóng sau boss clear nhưng trước khi nhận. Cảnh báo UID vendor/UI và giải phóng tài nguyên khi thoát còn xuất hiện.

## Mini Map sửa lỗi và hoàn thiện (2026-12-08)

Godot 4.7.2 trên bản sao project cô lập, APPDATA/user:// riêng. Đã chạy headless và Compatibility render 1280 × 720, 1920 × 1080, các tiến trình thử cuối thoát mã 0, không có Script Error/Parse Error trong lượt đạt cuối. Log và ảnh compact/expanded tại docs/validation/mini-map-polish-2026-12-08. Ảnh ở cùng vị trí sau sửa; không có ảnh trước sửa cùng vị trí.
Fixture chỉ tắt thoại mở đầu sau khi đã kiểm trạng thái Tutorial mới; trước khi click thẻ tầng ở trạng thái boss clear, đánh dấu thoại Annex đã xem để Dialogic không che HUD. Các cờ này chỉ nằm trong save thử.

- Dùng tọa độ có kiểm soát qua hành lang B1 Room1 → Room2 và hướng về Traveler, hai chiều: marker Expanded luôn scale 9, fit 2.23656 trong headless, bounds B1 giữ `(-68,0;186,104)`. Đây là thử vị trí, chưa phải đi bằng phím qua từng đoạn.
- Tutorial mới chưa xong: map ẩn, M không mở. Đặt đúng `b1_practice_v2.step=9`: map hiện, M mở. Save cũ chỉ được xem là xong nếu các cờ tiến trình B1 có sẵn chứng minh đã qua Tutorial; không tự hoàn thành mọi save cũ.
- Trước mở FairySeal, B1/B2 có 0 ô Annex hiện; sau cờ boss và đồng bộ seal, B1 có 280 ô, B2 288 ô Annex; bounds không đổi. Dùng cờ và API seal có kiểm soát, chưa đánh Dark Fairy thật trong lượt này.
- Gọi `_complete(false)` của boss room B1 đã tạo rương thật: marker rương 1; trạng thái loot chưa nhận giữ 1; sau khi đánh dấu đủ reward index còn 0. Rương Vault B1.5 vẫn có marker riêng (1). Save/load và Continue bản thử giữ Tutorial, Annex và rương đã nhận; New Game reset làm map ẩn. Không kiểm toàn bộ trận boss, nhặt từng drop bằng tay hoặc respawn trong lượt này.
- Nút compact nhận click mở Expanded; thẻ B2 khóa nhận click nhưng không đổi tầng; sau cờ mở B2, click thẻ xem B2 không đổi vị trí Foxy và ẩn marker; quay lại B1 hiện marker. Footer nằm trong khung ở hai viewport. Mở/đóng nhiều lần và xem ảnh render compact/expanded.

Còn cảnh báo UID của vendor/UI, RID/Font/ObjectDB khi Godot thoát. Không xác nhận hết gameplay flow, thiết bị Web/mobile hoặc nghiệm thu độc lập.

## Mini Map icon/Annex/Castle B2 (2026-12-08)

Đọc scene GridMap: các mảng B1 thuộc `B1/World/Floor` gồm 42 ô tại cell x=-14..-1, z=16..18 và một ô (7,35); còn cụm 9 ô x=1..3,z=16..18. B2 có 12 ô x=1..3,z=17..20. Chúng là floor hợp lệ cùng GridMap tuyến chính, nhưng bị cắt khỏi tuyến khi các ô Annex kề cận được lọc. Scanner cũ dựa trên khoảng tọa độ gần FairySeal nên bỏ sót chúng. Scanner mới gán Annex cho thành phần rời có cạnh kề vùng Annex; giữ thành phần tuyến chính, cũng như đảo B2 60 ô x=-8..-1,z=3..10 không kề Annex. Không sửa scene, cell, mesh, orientation hay collision.

Godot 4.7.2 chạy trên bản sao cô lập: headless B1, B2, Castle B2; Compatibility B1 tại 1920×1080, B2/Castle B2 tại 1280×720. Các lượt cuối thoát 0, không có Script Error/Parse Error. B1 trước unlock còn một thành phần tuyến chính 927 ô; sau unlock hiện 332 ô Annex. B2 trước unlock giữ tuyến chính 937 ô cùng một đảo không liên quan 60 ô; sau unlock hiện 356 ô Annex. Bounds hai tầng không đổi. Castle B2 compact đặt `(406,6)` trong viewport logic 480×270; Expanded đặt `(26,6)`, đóng trở lại `(406,6)`. Mũi tên dùng scale 2.8/4 theo chế độ. Ảnh trước/sau và log ở docs/validation/mini-map-followup-2026-12-08. B2 lượt render đầu bị thoại cốt truyện che map; lượt sau dùng cờ thoại đã xem trong save thử để xem UI.

Chưa đi hai hành lang bằng điều khiển thật, chưa vào Castle B2 bằng flow chuyển cảnh, chưa thử chết/respawn/Continue sau sửa. Việc giữ B1.5/Vault chưa có playtest mới; lọc thành phần chỉ chạy trên `B1/World/Floor` và `B2/World/Floor`. Không có nghiệm thu độc lập.

## Khôi phục phân tích script Mini Map — 2026-12-08

Static inspection found one stray `â` character before the marker-filter `if` in `ui/mini_map/model.gd`, which made the script invalid GDScript and prevented `mini_map.gd` from resolving its preload. Removed only that character. Godot 4.7.2 parse-only command `--headless --path D:\VNG\ProjectVNG --check-only --script res://ui/mini_map/mini_map.gd` exited 0 with no diagnostics. This verifies script parsing/preload resolution only; no scene run or gameplay behavior was checked. No reviewer acceptance recorded.

## Garden — seed-purchase and potion-brewing menus removed (2026-12-08)

User confirms Lam approved the Garden farming/Potion Crafting interface change. `dialog/timelines/seed_merchant.dtl` now retains conversation, Garden item trade and leave only; the greeting no longer offers choosing seeds. `levels/level_1/garden.tscn` no longer instantiates the direct BrewingTable. `levels/sketch/farm_controller.gd` defaults to planting, ignores the removed dialogue routes, closes/rejects requests for legacy `shop` and `brew` pages, and identifies the NPC as a gardener. The existing crop planting/harvest, item trade, EnchantTable, RestPoint/day-night behavior, inventory potion use and existing item/reward data remain outside this UI removal.

Static review confirmed the scene has no BrewingTable and the active dialogue has no “Mua hạt giống” or “Điều chế Thuốc” choices. `git diff --check` passed (Git emitted only its CRLF-to-LF normalization notice for the edited task record). No Godot launch or test suite was run, per the session instruction not to test unless requested. Runtime dialogue/UI behavior therefore remains unverified. Existing fixtures that assert the old seed/brew menu paths were not updated or run. Lam approval is user-reported, not independently observed; no reviewer sign-off is claimed. No changes to recipes, crops, map geometry, save schema, economy, enemies or shared inventory contracts.

## Garden service menus rebuilt — 2026-12-08
User's new request supersedes removal: new seed and brewing interfaces follow the current item-trade form. Lam authorization was confirmed by the user earlier in this chat; no independent owner/reviewer agreement inferred. Same Garden BrewingTable scene block and dialogue routes restored. FarmController uses MerchantCard for four seed entries and five recipe entries, with wallet, icon/name/type, cost/yield, availability, owned stock and detailed ingredients, stock/result refresh and enabled-card focus. MerchantCard accepts two optional caption arguments; existing item trade uses unchanged defaults. Seed price remains10Gold; recipe/input/save logic reused, with transition guards added.

Isolated copy: %TEMP%/ArcanaGardenMenus-20261208, custom user directory ArcanaGardenMenusQA-20261208. Actual Godot4.7.2 Compatibility runtime via garden_menus_qa.tscn: final menus-runtime-final2.log19/19, observed exit0. It checks actual NPC choices and handoff; two seed purchases, exact10Gold spend/stock/detail, no-Gold rejection/stale callback, saved Gold; enabled/disabled recipes, exact single-potion and moon-potion ingredient/yield handling, repeat rejection; responsive columns at1280x720/720x1280; close control release; real table callback; existing40Gold item purchase. Fixture actions invoke actual native button signals and dialogue choices; no manual pointer/keyboard or natural campaign claim. Four screenshots visually inspected; landscape3columns, portrait2columns with detail below and scrolling body/description.

Evidence: docs/validation/garden-service-menus-2026-12-08 contains three runtime logs, the temporary QA script/scene and four PNGs. First two runs were superseded: fixture read dialogue state before deferred/animation completion and failed/missed nodes, then was corrected to wait40frames for handoff and30frames for settled choices; no production UI correction was needed for those failures. An initial standalone --check-only script attempt could not resolve GameManager autoload; final normal scene runtime loads the scripts successfully with no Script/Parse Error. Final log still records vendor UID fallbacks, CheatMenu anchor warning, and shutdown RID/texture/Font/ObjectDB/resource cleanup diagnostics; they are not claimed fixed. No source cache/save edits, no commit/push. Existing old fixtures requiring separate ingredient Label nodes remain obsolete for this new form; physical device/Web/manual input/full campaign and independent acceptance not checked.
## Death menu, room-entry character snapshot and faster enemy casts — 2026-12-08

Owner/boundary: Bao Player/menu work; GameManager room-entry integration affects Lam/Quan map flow and cast tuning affects Duy enemy systems. The user reported approval from Lam, Quan and Duy and selected checkpoint placement. No independent owner or reviewer acceptance has been observed. Git was clean before this group; no prior diff was overwritten.

Static findings: `BasementRoom._on_body_entered` emits `entered` before gates and waves; `GameManager.register_stage` formerly connected Player death directly to `respawn`; `Dead._update` first tries Brimstone after the authored death animation. `GameManager._checkpoint_progress` is the existing character rollback source and `SaveSystem` persists it. The new connection snapshots progression, inventory, Gold and health on room entry; `respawn`/Continue restore those values at the existing authored checkpoint. Death rolls current character data back to that snapshot before showing the modal so a later Continue cannot silently use post-entry top-level values. Old snapshots lacking `health` retain the `-1` full-health fallback. World/encounter flags retain existing persistence; no room geometry, wave count, clear flag, checkpoint ID or gate rule changed.

Godot 4.7.2 on disposable project `ArcanaVisualTrial-cdd617e666f4463b8ce30ae2671f2445`, then isolated custom user dir `ArcanaVisualTrial-N208-RoomRevive-20261208`. Final rendered actual `basement_1.tscn` Room2 Area3D entry, Player death state, two menu paths and a simulated old snapshot without `health`: 19/19, exit 0. Confirmed synchronous disk snapshot (Gold 123, health 3), actual room lock, menu only after death animation, paused combat, disk rollback, Hồi sinh restoring Gold/health at the authored `f1_start/Spawn` within 1 m, second death to Main Menu, released pause, Continue from the saved state, and full HP at the same checkpoint after loading a health-less snapshot. Buttons were activated by their signal in a controlled fixture; actual pointer/keyboard clicks were not tested. Inspected `revive-menu.png` after three layout iterations: final panel, text and both buttons fit inside 1920×1080 render. `room-revive.log` and archived guarded fixture reproduce the final source-code state.

Actual enemy-scene cast check 10/10 exit 0: Skeleton warning 0.36 s, Starfish actual attack preparation 0.24 s, Wizard/Dark Fairy animation speed 1.2, Castle caster and its spell hazard each 0.60 s, Castle boss 0.56 s and its pillar warning 0.64 s, Slime boss 0.44 s, with warning nodes present. Castle elite regression 95/95 exit 0 after hazard tuning; Castle boss regression 70/70 exit 0 after pillar tuning; shared tactics regression first 38/39 because its fixed wait crossed the newly shortened warning, then 39/39 exit 0 after checking early-windup no-slide at 3 frames. Archived fixtures and logs in docs/validation/room-revive-cast-2026-12-08. These are controlled actual-scene checks, not full campaign balance.

Brimstone rendered regression 64/65, exit 1 on two runs. Every in-place Brimstone, exact UID consumption, and manual death-menu branch passed. The sole repeated failure is the fixture's **initial Garden arrival beam anchors final spawn position** assertion, before any death. A separate exact Garden arrival check in the same disposable project reports beam-to-Player distance 0.2569 m with committed `HEAD` GameManager and 0.2022 m with this group's GameManager, both beyond the fixture's 0.02 m limit; the task change does not introduce that failing predicate. The differing distances do not establish the visual cause or a full baseline for other behaviors. `beam-comparison-check.gd`, `beam-baseline.log` and `beam-modified.log` retain the comparison; the script prints the shared prefix `BASELINE_BEAM` in both runs. Initial headless Brimstone attempt could not advance the scene loader's render-frame wait; rendered run supplied the result. Vendor UID fallbacks, CheatMenu anchor warning and shutdown RID/resource leaks remain in logs. A controlled health-less old snapshot passed, but broader historical save variants were not exercised. No natural full-campaign fight, Web/mobile hardware check, independent review, commit or push.

## Alpha UI tooltip/bán/header (2026-12-08)

Nguyên nhân xác minh bằng source: `ui/mini_map/mini_map.gd` gán tooltip cho từng thẻ tầng; `ui/merchant_card.gd` gán chuỗi tooltip trùng card/detail; `farm_controller.gd::_trade_item` gọi `sell_trade_item` ngay khi nhấn. Header cũ vẽ tiêu đề bằng custom drawing, còn nút là Control riêng với font nhỏ. Không có custom tooltip riêng trong MerchantCard.

Godot 4.7.2 trên bản sao và APPDATA/user:// riêng: headless Garden, Compatibility 1280×720 và 1920×1080; lượt cuối exit 0, không Script Error/Parse Error. Fixture kiểm `tooltip_text` hai loại thẻ rỗng; panel chi tiết vẫn được cập nhật qua `_preview_shop_item` trong `_refresh_menu`. Modal mở giữ đúng UID, vàng không đổi, nút Không nhận focus sau frame; Không/Escape giữ 2 potion; Có giảm đúng 1 và cộng 10 vàng; gọi xác nhận lặp không đổi; đổi selection trong modal vẫn bán UID đầu; item bị xóa trước xác nhận không tăng vàng. Header Label và Button cùng font 9, nằm cùng HBox ở y=7 với vùng nút bên phải x=373..447 trong viewport logic 480×270. Ảnh và log tại docs/validation/alpha-ui-2026-12-08.

Chưa hover chờ popup bằng chuột thật, chưa click ngoài modal hoặc thử controller trên build; FloorMerchant B2/B3 chỉ được đối chiếu kế thừa FarmController, chưa playtest. Ảnh Garden có thoại cốt truyện phủ phía dưới map; header vẫn quan sát được. Không có nghiệm thu độc lập.

## Mini Map — marker đã giải phóng sau Tutorial (2026-12-08)

Nguồn lỗi xác minh: `model.setup()` quét `B1_5/SecretChest` (chest có `chest_id`) vào `markers` với `node` là chest và `parent` là `B1_5`. Chest có thể `queue_free()` sau khi mở hoặc khi load trạng thái đã mở; parent vẫn sống. `refresh()` cũ chỉ kiểm `marker.parent`, sau đó truyền `marker.node` đã freed vào `_is_annex(Node)` khi B1.5 đã reveal. Bản sao Godot trước sửa: fixture cho Tutorial tới bước WAVE, gọi callback hoàn thành hiện có, `queue_free()` SecretChest và đặt cờ tường ẩn đã mở; stderr ghi đúng `Invalid type ... previously freed` tại `_is_annex`. Đây là tái hiện có kiểm soát, không phải chơi toàn Tutorial bằng phím.

Sau sửa, `refresh()` dọn marker có node/parent invalid hoặc đang chờ xóa trước các vòng quét. Bản sao Godot 4.7.2 headless với APPDATA/user:// riêng: exit 0; trước hoàn thành step 0 map ẩn, callback đưa step 9/cờ room clear, frame kế map hiện; Annex vẫn 0 ô trước unlock; marker invalid được dọn khi refresh (bad 1 ở frame 0 trước refresh, 0 từ frame 5 tới 20); Expanded và Compact chuyển được; không có Script Error/Parse Error trong lượt sau sửa. Log trước/sau: docs/validation/mini-map-lifetime-2026-12-08. Chưa thử chest mở bằng tương tác thật, đánh toàn wave, rời B1 hay Continue trong lượt này; cần test trong gameplay.

### Subaru stair cinematic FX — scope extension 2026-12-08
User explicitly requests more FX/cinematic. Bao camera/presentation scope: reusable stair-only helper, mint pixelfx wind/rune sheets with documented upstream provenance, luminous motes/trails, subtle grading/speed streaks, letterbox/title, slow breathing framing. Keep native traversal/timing/control cancellation, shared slash/ice-shield, map, save and combat unchanged. Observe real rendered ascent, pause, cleanup/cancel/completion and resource lifetime; no independent review inferred. Previous fresh-start camera run:17/17 pass. First resumed-after-lateral-cancel run stopped on first landing; not reproduced from exact entrance, remains a traversal limitation, not claimed fixed.

### Subaru cinematic facing correction — 2026-12-08 (user screenshot)
User identifies backwards-facing actor on a reversed stair flight. Static cause: Player._view_direction reads the unchanged gameplay rig.yaw while the cinematic lens tracks a different yaw. Scope Bao sprite/equipment presentation: derive view-space facing from the actual lens basis; preserve world movement/combat direction and control basis. AC: actual animation and equipped weapon follow uphill screen direction on all six alternating flights, no backwards ascent after the camera settles; ordinary view unchanged. Extend rendered fixture with per-flight assertions/screenshots. Prior21/21 FX result did not assert sprite facing and does not establish this correction.

## Subaru stair camera + cinematic + facing correction — completed implementation, 2026-12-08
Authorization/ownership: direct user request for Subaru-style stair camera, then additional FX/cinematic, then correction of backwards-facing character shown in user screenshot. Bao camera/Player presentation only; no teammate/mentor/reviewer acceptance inferred. Initial task/docs merge conflicts and dirty unrelated UI/farm/cache work were preserved; the working tree changed concurrently and those conflicts are absent at final inspection. This task did not resolve/stage/commit/push a merge.

Implemented files/purposes:
- scenes/player/player.gd: read-only stair_camera_direction query limits shot to timed upward automatic routes, excluding ladders/descent/untimed routes. View-space sprite facing now derives actual Camera3D lens yaw, fixing reversed-flight left-facing animation while preserving world movement/combat direction and fixed input yaw; existing held-weapon presentation consumes the same view direction.
- scenes/camera/camera_rig.gd: blend from native pitch50/distance22 to low pitch12/distance9 side/trailing shot, screen-right ascent, smooth direction turns/return and subtle0.15m breathing. Native yaw/input/FOV/near contracts retained. Lazily attach ascent-only helper, reset shot on snap. No new camera settings.
- scenes/camera/stair_cinematic.gd and .gd.uid: pausable cosmetic helper with exported green pixelfx wind/rune billboards,42 bounded depth-tested luminous motes, edge speed streaks, subtle green grading/vignette, thin letterbox, short BƯỚC QUA GIỚI HẠN title and one small intro shake. SpriteFrames use exported durations; no engine time-scale changes, flashing strobe, combat state or input ownership. Hide effects after blend-out and immediately on story camera takeover; subtree freed with rig.
- assets/effects/pixelfx/cinematic/ascent-wind/{ascent-wind.png,ascent-wind.json,ascent-wind.png.import} and ascent-runes/{ascent-runes.png,ascent-runes.json,ascent-runes.png.import}: no-stock-actor palette variants of upstream nature/leaf-storm and arcane/rune-circle. JSON retains72/120 frames,30fps and respective112x104 pivot56,84 /136x100 pivot68,80 metadata. Nearest filtering; source templates unchanged. cinematic/PROVENANCE.txt records source/export palette and existing MIT license location. Shared slash and ice-shield assets/code unchanged.
- tests/subaru_stair_camera_check.gd, .gd.uid and .tscn: guarded actual Castle B2 rendered harness, persistent across scene transition, isolated SaveSystem path, actual tower interaction/traversal, presentation pause/story/cancellation/completion/descent/ladder/untimed checks, and actual view/animation checks on every alternating flight.
- specs/001-integrate-basement-stage/tasks.md, validation.md and docs/project-changes-2026-11-14.txt: cumulative scope, AC, results, limitations and superseded evidence.
- docs/validation/subaru-stair-cinematic-2026-12-08/: facing-final-runtime.log and facing-final-console.log final35/35; cinematic-final-console.log prior22/22; subaru-console2.log initial failed off-route resume; subaru-console3.log fresh-entry17/17; fx-import.log isolated asset import; before.png, ascent-flight1.png, ascent-flight3.png, cancel-restored.png, summit-restored.png, facing-flight1.png through facing-flight6.png rendered evidence; ascent-wind-contact.png/ascent-runes-contact.png candidate previews; source-sha256.txt final code hashes.

Verification: Godot4.7.2 Compatibility/ANGLE on AMD Radeon780M, disposable %TEMP%/ArcanaSubaruStairs-20261208 and separate custom user directory ArcanaSubaruStairs-20261208. Final command: <Godot console> --path <trial> --rendering-method gl_compatibility --resolution1280x720 res://tests/subaru_stair_camera_check.tscn (actual rendered output1920x1080 due project stretch/window defaults). Final35/35, engine exit0, no Script/Parse/Compile Error. All six physical alternating flights sampled actual right-facing animation; reversed flight2 capture visually inspected, held sword now faces uphill. First/third-flight captures visually inspected for face/stair readability, aura and framing. Full ascent ended(36.07794,48.94338,-68) within0.1m of native(36,49,-68). Pause freezes traversal/lens/FX clock and sprite frame; movement cancels, blend restores camera and hides FX; story takeover hides helper; completion restores; descending retains ordinary view. Ladders/untimed exclusion checked with controlled query state, not actual ladder traversal. Pixelfx check.mjs nature/leaf-storm arcane/rune-circle:2/2, no warnings. Source diff whitespace check passed. New .uid/.import copied from disposable import only; source tracked .godot cache and production saves never edited by this task.

Evidence limits/known diagnostics: earlier17/17 camera-only and21/21/22/22 FX passes did not establish the user's backwards-facing correction; final35/35 adds that coverage. First interrupted/resumed route after lateral cancel stopped on first landing; three subsequent full ascents from exact entrance succeeded. Arbitrary off-center resumption remains unverified/known limitation, not claimed fixed by camera work. Initial --script harness compiled Player before autoload (GameManager identifier); normal-scene harness initially got freed by scene replacement; both fixture issues corrected. Vendor UID fallbacks, CheatMenu anchor warning and exit RID/texture/Font/ObjectDB/resource cleanup diagnostics remain in logs, not repaired here. No natural full-campaign manual playthrough, real mobile/Web/performance profiling, all weapon/forms or independent owner/reviewer acceptance. Synthetic input triggers cancellation; real tower handler and rendered physical ascent used for route. No commit/push.

## Doorway collision — main-route verification, 2026-12-09
Godot 4.7.2 Compatibility/ANGLE, disposable %TEMP%/ArcanaVisualTrial-c2553624d11541e2820f69effb0ca5eb with its same-named separate user directory. Archived door-foot-check.gd/.tscn are copied into the trial tests directory. Run --path <trial> --rendering-method gl_compatibility --resolution 1280x720 --log-file <runtime.log> res://tests/door-foot-check.tscn. console.log/runtime.log final DOOR_FOOT_RESULT 51/51, engine exit 0, no Script/Parse Error. Actual Player input traverses B1 Room2 Exit1, B2 Room1 Exit1 and B3 BossRoom Exit1; closing each still blocks. All painted doorway center/approaches sampled at local depths -3,-1.5,0,1.5,3 have no added foot box. All original wall_doorway shape resources/transforms match those captured before helper execution on all three floors. Ordinary foot blockers retain authored dimensions (height 1.62, depth 3.105); remaining counts B1 242/B2 215/B3 91. B1 ReturnToAnnexB2 reached by physical input, prompt visible in inspected capture.
Earlier fixture attempts were invalid for traversal because startup/Arcana reward UI paused gameplay, and B3 auto floor-exit changed to Garden. Final fixture presets story/completion flags, disables story/reward scans and automatic floor-exit monitoring only inside the disposable fixture, releases startup pause and asserts live non-changing stage; production UI/exit rules unchanged. b3-short-clearance-console.log records the real remaining B3 failure (50/51): slide collisions with _InvisibleWallFootBlockers at the 3 m approach. Expanding the exclusion removed this blocker; final B3 moves from (50,0.953516,18.99939) to (42.13323,0.953516,19.00097), on floor. Other intermediate initial-/pre-*.log files document fixture iterations, not acceptance. Vendor UID path fallbacks, anchor warnings and shutdown RID/texture/Font/ObjectDB/resource diagnostics remain; no production-cache edits, generator runs or real saves. Separate expansion check still pending here; no natural full-campaign/manual/Web/mobile or independent reviewer acceptance.

## Expansion doorway check — 2026-12-09
Separately requested actual-stage expansion review, same isolated project/user directory and Godot4.7.2 rendered Compatibility/ANGLE setup. Run res://tests/expansion-foot-check.tscn after copying archived fixtures into trial tests (it extends door-foot-check.gd). Final expansion-console.log/expansion-runtime.log: EXPANSION_FOOT_RESULT93/93, exit0, no Script/Parse Error. Eight encounter gates (B1 Ossuary/B2 SealedArchive four compass gates each), six opened secrets (RelicVault/ForgottenCache/SlimeArena or SealedArena), physically crossed in both directions:28 successful passes with live/unpaused/approach-foot-box checks. B1 ReturnToAnnexB2, B2 ToAnnexB1 and ReturnToB3 overlap/interaction eligibility reached by movement. No F scene transition exercised. Preset completion/open flags isolate collision; puzzle/discovery progression is outside this evidence.
Before fix expansion-before-secret-console.log90/93: B2 ForgottenCacheDoor(-3,1,67) has no painted wall_doorway; approach+crossing failed on added foot blockers. Helper now includes HiddenPassage WallCollision/CollisionShape3D authored bounds even when the concealed tiles are cleared. Original hidden barrier, SideGuards and shared scene resources are only read, never resized/disabled by helper. After fix, B2 Cache moves(-6,0.953516,67) to(0,0.953516,67), reverse(0,0.953516,67) to(-6.133333,0.953516,67). Inspected annex-b2-ForgottenCacheDoor.png confirms actor at opening. Additional archived annex-b1-EastGate.png/annex-b1-RelicVaultDoor.png/annex-b2-ReturnToB3.png are sample captures, not manual acceptance. Vendor UID/anchor/shutdown cleanup warnings remain as in main fixture. Final-source main regression pending at this entry. No natural campaign, real keyboard/pointer, Web/mobile, ownership sign-off or independent reviewer agreement claimed.

### Doorway + expansion final-source regression — 2026-12-09
Final-source main run completed DOOR_FOOT_RESULT57/57, exit0, no Script/Parse Error. HiddenPassage bounds add6 additional doorway approach checks to the prior51; ordinary foot-box counts now B1 235/B2 210/B3 91. All original frame shape/transform identity, ordinary retained dimensions, actual open-gate traversal and live closed-gate blocking checks pass. This final57/57 supersedes main-before-secret-console.log51/51 and closes the pending main regression above. Expansion final93/93 uses the exact same helper (no source edits between runs); source-sha256.txt identifies helper plus both archived fixtures/scenes. Updated main screenshots are from this final run. No new acceptance or manual/progression/scene-transition/Web/mobile claims; prior limits/diagnostics remain.

## B2 annex progression / one-way / gate checkpoints / font — 2026-12-09
User confirms Lam/Quan approval for the map scope; later steering removes the B1 return to B2 and adds checkpoints right at each entry gate. This is user-reported authorization, not independent teammate/reviewer acceptance. Preserve initial dirty wall collision, camera/Player/cinematic/cache/temp work. Original room geometry, enemy AI, clear flags, checkpoint/save schema and native encounter rewards remain; no generators/source Godot runs or real saves.

Core rendered fixture b2-annex-font-check.gd/.tscn (inherits archived door-foot-check.gd utilities, copied to disposable trial/tests). Godot4.7.2 Compatibility/ANGLE, %TEMP%/ArcanaVisualTrial-c2553624d11541e2820f69effb0ca5eb and same-named separate user directory. Final console.log/runtime.log B2_ANNEX_FONT_RESULT62/62, exit0, no Script/Parse Error. B1 locked mask281 floor tiles/215 visual records, B2 mask288/245, no layer/light/floor leaks despite seeded legacy visited history. Main-side real approach stays revealed; exact near-seal label remains visible; locked barrier stops physical input, Fairy flag removes barrier/notice and physical entry reveals annex. B2 descent world art/F/live+preview marker absent before Fairy and before Warden, appears after Warden flag, persists disk reload. Actual F transitions to preserved B1 anchor; reverse portal/marker/F absent. Checkpoint contact on both gates writes disk IDs; native B2 and B1 respawn retain safe Spawn and checkpoint IDs. Default floor starts retain fN_start. Native respawn initially reset B2 ID to f2_start despite correct placement (pre-respawn-retention-console.log); preserving valid authored same-scene checkpoint in GameManager corrects that. No new save fields.

Updated repository tests/dark_fairy_annex_check.gd: actual Fairy intro/attack showcase, controlled terminal lethal damage, native defeat/room clear/announcement, B3->B2 F, Warden prerequisite, B2->B1 F one-way, B1 checkpoint, independent B2->B3 F, disk reload/unlock:49 checks/0 failures, exit0. Separate custom user dir ArcanaFairyN203-AnnexOneWay-20261209; fairy-regression-console.log/runtime.log. Warden flag is explicitly preset at this local terminal state, not a natural Warden fight. First run's automatic Arcana reward book paused interaction and fixture then timed out; fairy-reward-ui-first-console.log retains that result. Final route fixture suppresses reward UI processing, retains native Fairy/story/transition behaviors and source reward code unchanged.

Font: all first-party active VT323 preload/alias and no-antialias text settings removed; Noto Sans common body/title with explicit bundled symbol faces. Vietnamese coverage checked. Inventory close button widened after inspected truncation; two absent bundled glyphs (vertical ellipsis/rewind arrow) found by font-coverage-check.gd/.log are removed from active Skill Tree text, reset now says Dat lai with its existing callback (source uses Vietnamese diacritics). Font-layout final two-resolution capture pending at this entry. Preliminary38/38 was not visual acceptance; first checkpoint run54/56 used wrong seal approach direction (authored global Z is +X), then an extra test found the real checkpoint-reset issue; only final62/62 establishes this core behavior. Font-layout initial fixture Parse Error was a local inferred variable type, corrected without production code change. Final B2 locked image, B1 activated checkpoint, inventory, pause and actual Skill Tree page inspected; no claimed full-campaign/manual/Web/mobile/independent review. Existing vendor UID fallbacks, anchor warning and shutdown texture/RID/Font/ObjectDB/resource diagnostics remain outside this scope.

### Final route clarification resolved — 2026-12-09
The final user-selected route supersedes the previous retained B2->B3 shortcut: B3 descends to B2 entry checkpoint only; Warden clear exposes B2 boss-room portal to B1 entry checkpoint only; Slime clear exposes B1 boss-room portal back to B3. B2 arrival is now non-interactive AnnexArrival with unchanged b2_annex_from_b3/Spawn(22,1.2,45); B1 anchor keeps b1_annex_from_b2/Spawn(10,1.2,43). B2 ToAnnexB1 is at(-60,1,45); B1 SlimeArena/ExitToB3 is at(-60,1,43), target b3_annex_return/Spawn(42,1.2,32). Neither entry has a reverse portal. Existing main-route exits outside the annex retain their original behavior.

Final core console.log/runtime.log75/75, exit0, no Script/Parse Error; before-final-chain-console.log62/62 is superseded. Checks include two local-victory gate states in live world and live/preview map, actual F transitions B2->B1->B3, no reverse entries, checkpoint contact/disk/native B1/B2 respawn and default floor-start compatibility. B1 mask281/visual218 and B2 mask611/visual240 have zero leaks under seeded old history (B2 secret arena restored visible for this stronger locked-mask probe). Main-side floor/notice remain visible. Controlled restored boss-room completion suppresses secret-boss AI during route probes, then flags are temporarily removed/restored to test predicates; no natural Warden/Slime battle is claimed.

Final native fairy-regression-console.log/runtime.log N203_DARK_FAIRY_ANNEX_CHECKS52 FAILURES0, exit0, no Script/Parse Error. Actual native Fairy intro/full showcase/controlled terminal damage, room victory/story/reward, actual F B3->B2->B1->B3, arrival health/checkpoint/no-bounce and disk unlock preservation pass. Warden/Slime flags controlled; no reverse shortcuts used. fairy-before-final-chain-console.log49/49 is historical and superseded. n187-n203-use-ToAnnexB2.png, n187-n203-use-ToAnnexB1.png and n187-n203-use-ExitToB3.png archive native F states; b1-before-slime.png/b1-after-slime.png/b3-chain-return.png add core final-chain captures. Warden/Slime portal and entry checkpoint/mask images inspected.

Font-layout-console.log/runtime.log FONT_LAYOUT_RESULT10/10 exit0: actual1280x720 and1920x1080 book/inventory plus1920 main menu. Visible text has no absent bundled glyphs or VT323; page title fits. font-book-final-1280/1920.png, font-inventory-final-1280/1920.png, font-main-menu-final.png are final captures; book1280/menu1920 inspected, earlier inventory1920/pause/HUD inspected. Missing legacy ellipsis/rewind glyphs were replaced with plain text (Đặt lại), preserving callbacks. No font family/typeface changes after this test. Final-chain-import-console.log has no Script/Parse/Compile Error; legacy basement_compact_check.gd and gateway_merge_check.gd have their obsolete return assumptions updated, but those entire historical suites were not executed in this task. All production runtime files match disposable tested files; source-sha256.txt records hashes including archive harness dependencies. Old pending entries and older counts are closed by these final results, not independent acceptance. Existing vendor UID/anchor/shutdown cleanup diagnostics and manual/full-campaign/Web/mobile/old-save-matrix limitations remain; no commit/push.

Final scoped git diff --check: exit0, no whitespace errors; CRLF normalization notices only. Implementation and scoped controlled verification complete; remaining manual/platform/reviewer limits above unchanged.
## Castle F1 Executioner Arena gate bars — 2026-12-08
Static: `castle.tscn` F1 corner pillars (40/68, 18/46), gate centers (54,18/46) and (40/68,32), width 28 m, floor Y=1, ceiling GridMap origin Y=8.8; 7.8 m cage. `KKD_library.tres` item 201 `wall_gated`; existing KayKit gate extractor yields 360 triangle indices, used-vertex iron bounds X=-1.810724..1.810721, Y=0.607715..3.077309. Four arena instances retain typed RoomGate references in UndeadExecutionerReward. Existing BasementRoom Area3D/clear/save flow unchanged.
Implemented: `castle_arena_gate.gd` subclasses RoomGate, uses eight iron modules across and three rows high per face with slim metal seam rails, 0.5 s descent/retraction within F1 ceiling; no X/flash/stone stretch. Closed collider 28 x 7.8 x 0.6 m at existing gate centers, four pillar colliders cover corners. `start_open=true` and immediate initial collider disable cover retry during paused boss presentation. Tween pause mode PROCESS was necessary: initial rendered Castle test observed paused=true and gate tween stuck at Y=2.34; after change closed/open animation completes while intro pauses gameplay. No global gate/script/player/boss changes.
Runtime: isolated copy with APPDATA/user:// separate, Godot 4.7.2 Compatibility current Castle scene, actual Player Area3D contact, 48 focused assertions, exit 0, no Script Error/Parse Error. Checks: four initially open; trigger only locks once; four colliders active; descent progresses and reaches floor; 8 cardinal rays at Y=2 and 8.5 hit cage; Player.move_and_collide cannot cross West when closed and crosses after clear; retry before clear recreates four open gates; clear opens, saved flag restores clear/open state; Stairs gate remains stock. Source and trial hashes match for both runtime files. Spectator SubViewport images inspected: four bars meet corner pillars, no X, boss visible within cage, no bars after open. Evidence/script/log/image: docs/validation/castle-arena-gates-2026-12-08. `git diff --check` passed.
Limitations: focused fixture calls existing `_complete(true)` for clear rather than killing the boss naturally; no manual boss victory/death/Continue, dash/jump at corners, or actual player-follow camera playtest. Existing Castle presentation pauses tree; tested tween behavior through pause. Engine shutdown emitted existing transform/RID/texture/resource leak diagnostics; no new script parse/runtime error observed. No teammate approval or independent acceptance claimed.
## Castle F1–F2 stair width and Executioner lock — 2026-12-08

Before: KayKit stairs_long instance and ramp 5 m wide; F2 Floor GridMap leaves x=2..12 m opening (10 m), z=28..44 m. F1/F2 heights 1/9 m. After: local stair mesh and ramp 10 m wide, side colliders at x=1.75/12.25; unchanged rise/run. Arena's existing `UndeadExecutionerReward.exit_gates` controls the foot gate, and `castle_executioner_defeated` is the same saved flag read by local F1 AutoClimb and initial foot-gate state. The side gates are persistent; the rear is a frame with a free center per user clarification.

Godot 4.7.2 Compatibility on a copied project with separate APPDATA/user://: final focused run exit 0, 29/29 checks, no Script Error/Parse Error. Runtime checked stair mesh/ramp/F2 opening/colliders, closed foot and side states, F interaction blocked and Player collision before boss, death/retry locked, real Area3D encounter and lethal boss defeat, flag and foot gate open, side gates retained, Skill Book closed through Escape, real F ascent and descent, and revisit open without a closing flash. Closed/open renders inspected. Source/trial hashes matched for all five runtime files. `git diff --check` found no whitespace errors (only Git line-ending notices). Evidence: `docs/validation/castle-stairs-gate-2026-12-08/stairs_check.gd.txt`, `stairs-runtime.log`, `stairs-closed-preview.png`, `stairs-open-preview.png`.

Initial isolated fixture attempts with a fresh headless APPDATA did not load the Castle stage; the rendered Compatibility run did. An earlier F ascent attempt while the boss reward Skill Book had paused the tree was a fixture setup failure; Escape closed it and final run passed. Manual natural combat, jump/dash around all stair cage edges, player-follow camera, full Continue and independent reviewer acceptance remain unverified. Existing vendor UID/anchor warnings and engine shutdown resource warnings remain in runtime log; no new scene/script errors observed. Production save was not edited.

## Castle stair landing and enclosure polish — 2026-12-08

Static/runtime measurement: imported KayKit `stairs_long` upper walking tread is local Y=4 at Z=0; old transform put the tread at world Y=7.2745 while F2 floor is Y=9. The local mesh now raises its upper profile by 1.1 source units, tapering to zero at the lower end, so the top tread reaches Y=9 without moving the ramp or changing total width. Stair assembly center shifts X=7→8, outer X=3..13; west Castle wall inner face X=2.5 gives 0.5 m. Right gate center X=13.8 with 0.6 m collision depth has inner face X=13.5, also 0.5 m from stair. F2 opening is X=2..14 after eight edge cells removed; railing and down trigger follow X=8/14. Fixed KayKit wall uses three 4 m modules per row at Z=27.5, collision X=2..14, Y=1..8.2; F2 walk at Y=9 remains clear. Foot and right gates are the existing Executioner room `exit_gates`; Arena gates unchanged.

Godot 4.7.2 Compatibility on copied project with isolated APPDATA/user://, final `stairs-runtime.log`: 38/38 checks, exit 0, no Script Error/Parse Error. Verified source/trial hashes for scene and both changed scripts. Checks include upper tread height, mesh/ramp/F1+F2 triggers and collision positions, F2 floor opening, left/right 0.5 m clearances, F1 Player collisions at front corner and rear wall, pre-boss F lock, death/retry, real boss lethal, both gates opening and restoring after revisit, fixed wall remaining, real F ascent/descent. Three 1280×720 rendered captures inspected from F1, F2 and behind rear wall; no visible seam flicker or wall obstructing the F2 arrival in those views. Evidence: docs/validation/castle-stair-polish-2026-12-08. `git diff --check` reported no whitespace errors, only Git's line-ending notices.

One intermediate fixture run was timing-sensitive: the boss reward book had closed while another scene pause was still active, so its F checks failed; the next isolated final run completed the same sequence through Escape and passed 38/38. This is a test timing limitation, not a claimed gameplay regression resolution. Manual natural boss combat, diagonal jump/dash through all edges, player-follow camera angles, full Continue and independent reviewer acceptance were not run. Production save and shared KayKit library were not edited.

After Godot generated the rear-wall script UID, the copied scene was reloaded headlessly: `CASTLE_SCENE_LOAD true`, exit 0, no script/parse error. Source/trial hashes matched for scene, both scripts and new UID. Evidence: `scene_open_check.gd.txt` and `sceneopen.log` in the same validation directory.

## Castle Arena pillars, stair surface and F2 wave gates — 2026-12-09

Source/runtime findings: only `F1/Pillars/Pillar10` and `Pillar11` had the protruding decorated KayKit bases under the southern Arena gate; their plain upper columns and colliders remain. F1 automatic stairs use normal Player movement/gravity rather than a position tween. Its prior ramp collider sat about 0.6 m below the visible raised tread, so the grounded Player billboard looked submerged. Raising the ramp corrected the mid run; an intermediate test then found a lip at the upper transition that blocked descent, fixed by trimming the upper ramp end. The rear wall's 1 m depth collider allowed the 2D billboard to be hidden by the solid wall from the camera side; local depth 2.2 m holds the Player outside. A rendered wall-contact capture shows full Foxy at the wall, but all possible camera angles are not covered.

RoomA's old X was at the stair transition and the initially chosen gate location at x14/z26 overlapped an actual `Stair-Wall` cell. Screenshot and physics ray verified the overlap; replaced only cell (7,0,12) with KayKit `wall_doorway_sides` using its original orientation, retained the upper wall as lintel, and fitted bars centered at x14/z25, width3.6 m, height3.8 m. Open-door rays clear, closed rays hit the gate body across center and both sides. RoomA trigger starts inside the doorway; RoomB/C gates occupy their pre-existing x34/36 and x74/76 wall openings. All three F2 rooms use the existing `BasementRoom` lifecycle with a room-specific 0.5 s gate descent lead-in; the default for other rooms remains zero. No new clear/unlock/save condition or duplicate encounter controller was added.

Isolated copied project and APPDATA/user://, Godot 4.7.2 Compatibility: `f2check-final.out` 35/35, RoomA death/retry `f2retry.out` 5/5, `stairs-regression-final.out` 38/38, all exit 0 and no fixture Script Error. F2 fixture used real Area3D contact, verified gate collision, pre-wave timing, gate staying closed, then invoked the existing wave completion method rather than killing every spawned enemy; tested persisted clear/revisit. Stair fixture used actual boss lethal, death/retry, real F ascent/descent, gate unlock/revisit and Player wall/front collision. Captures `arena-pillars.png`, `stair-mid.png`, `rear-wall-player.png`, `f2-rooma-doorway.png` were inspected. Evidence/scripts/logs are under `docs/validation/castle-f2-gates-2026-12-09`; source and copied Castle scene hashes matched after the last edit. A natural RoomA wave-kill attempt did not finish because `castle_elite.gd`/`castle_boss.gd` repeatedly called missing `is_skill_frozen`; this enemy issue was outside user-authorized scope and remains open. Manual full wave clear, gate/player behavior while standing exactly on the threshold, jump/dash along all gates, RoomB/C death/retry, natural boss presentation camera, Continue and independent review remain unverified. Existing vendor UID/anchor and engine shutdown warnings are still in logs; no production save, commit or push.

## Castle F2 shared Gate placement correction — 2026-12-09

This record supersedes the RoomA doorway and separate RoomA/B/C Gate placement described in the preceding section; its F1 Arena/stair findings remain intact. Source and user screenshots: the generated RoomA `wall_doorway_sides` at GridMap cell (7,0,12) was not the authored path from Stair to RoomA. Restored that cell to KayKit `wall` item 182, orientation16. The large north opening between the outer wall and `Stair-Wall` is now covered by RoomA/Gates/Entry at world/F2-local x14.5/z8.25, width11.5 m, height7.8 m. RoomA/Gates/Exit at x34 is the only A–B bars; RoomB/Gates/Entry at x36 was deleted. RoomB/Gates/Exit at x74 is the only B–C bars; RoomC/Gates/Entry at x76 and its empty Gates container were deleted. Existing wall/grid geometry at A–B/B–C was otherwise kept. No extra X visuals remain on these instances.

The Castle-local shared Gate reads the preceding room's saved/current clear and following room's existing active encounter state. It starts closed until the preceding room clears, re-closes when Foxy enters the following room, and reopens when that room clears. Both rooms point to one Gate node, so one room cannot open the doorway while the other still needs it locked. The local F2 Gate subclass retains physical collision through the 0.5 s raising animation and enables it immediately for descent; the F1 Arena Gate script and shared BasementRoom code are unchanged by this correction.

Godot 4.7.2 Compatibility, copied project and isolated APPDATA/user://: editor import exit0 without script/parse errors. Continuous A→B→C fixture `flow-visual.out` exited0 with 39/39 checks, including actual slow Player-body crossing of all three thresholds, no early trigger, same A–B/B–C instance relocking, 0.5 s wave lead-in, edge/top collision rays, collision retained during raise, clear/open, revisit/reload of saved flags. `retry.out` exited0 with 6/6 checks: A saved clear, B partial encounter, actual Player death, reload, correct A–B/B–C state and B retrigger. Six 1920×1200 rendered screenshots were inspected in open/closed states for Stair–A, A–B and B–C. Evidence is under `docs/validation/castle-f2-shared-gates-2026-12-09`.

Limits: fixtures call the existing wave-completion method after real trigger/start rather than naturally killing every spawned enemy; a prior natural-wave attempt encountered the unrelated enemy `is_skill_frozen` error. Manual controller/keyboard full fights, dash/jump at gate corners, C death/retry, Continue from the actual menu and every gameplay camera angle were not run. The first continuous fixture run stalled at B because the existing F1 boss reward Skill Book paused the tree; after sending Escape as a player would, the final run passed. No production save, commit, push or independent reviewer acceptance.

## Annex gate concealment follow-up — 2026-12-09
Static: RoomGate Doorway children are GridMaps, omitted by VisualInstance3D-only fog registration. The camera can render either their original cells or sibling replacement meshes under the same gate root. Cache each /Expansion/ RoomGate root's authored visibility and hide the whole root until both Fairy unlock and content visibility allow it. Hide FairySeal._built separately; preserve SealLabel, collision and open/close state. Only exploration_fog.gd production code changed.
Godot4.7.2 Compatibility/ANGLE, existing isolated project refreshed with current fog and new custom user directory; fixture extends the archived door-foot helper. Baseline before-console.log:86/97, exit1, exactly11 concealment failures (4 B1 Ossuary roots,5 B2 Archive/Warden roots,2 seal art). Final after-console.log:97/97, engine exit0, no Script/Parse Error. Explicitly checked all6 B1 and7 B2 expansion roots, stale visited seeds, hidden seal art/readable exact notice, actual blocked/open movement across seal, visited room gate restoration and close/open collider state, checkpoint activation/disk/native respawn, Warden/Slime prerequisites and actual F one-way B2->B1->B3. Secret victory flags are controlled; this is not natural full combat verification.
Inspected b1-after.png and b2-after.png: formerly floating expansion doorframes absent, warning still visible, public-side floor retained. Inspected b1-open.png: discovered Annex geometry restored, checkpoint active; a transient existing Wave1/2 overlay appears because fixture enters the real room. b2-open.png archived as well. Source/trial fog hashes saved in source-sha256.txt; B1/B2 scenes and wall_occlusion.gd matched pairwise during the run. Scoped git diff --check passed. Evidence/fixtures: docs/validation/annex-gate-concealment-2026-12-09.
Limitations/errors: baseline image copy initially assumed default Godot/app_userdata; actual custom user directory is directly under APPDATA. Corrected post-change image collection; no baseline images retained. Existing vendor UID/anchor and shutdown transform/RID/texture/ObjectDB/resource warnings remain in logs. Manual full campaign/boss fights, Web/mobile, all camera angles and independent reviewer agreement not established. Original dirty .godot/uid_cache.bin preserved; no generators, source-cache edits, production-save changes, commit or push.

## Annex secret-wall interaction hints — 2026-12-09
Static: hidden_passage.gd previously gated _clue.visible on _clue_ready (only set after room clear), so unopened, ineligible walls had no discovery message. Clue also used normal depth testing at the wall center. New nearby clue appears before eligibility at local public-side Z+2/Y2.4, no depth test/wrapped text; eligible native prompt replaces it rather than stacking two labels. Shared fog render-layer control remains. Optional additional_clear_flags keeps existing primary required_clear_flag; only SlimeArenaDoor/SealedArenaDoor add respective annex_room1 alongside existing room2. B1 RelicVaultDoor remains a gate with gate-specific clue/F action.
Runtime: Godot4.7.2 Compatibility/ANGLE, isolated existing trial refreshed with all4 changed production files and prior fog, custom user:// AnnexWallHints-20261209. Entry res://tests/annex-wall-hints.tscn; console.log final ANNEX_WALL_HINTS_RESULT60/60, engine exit0, no Script/Parse Error. All6 B1/B2 RelicVault/ForgottenCache/mini-boss doors: clue visible/in render layer before prerequisites, correct Vietnamese copy, F rejected before eligibility, prompt replaces clue when eligible, actual InputEventKey F opens/clears native GridMap/barrier, saved disk flag, re-instantiated scene hides opened-door clues. Both mini-boss walls tested with only room2 and only room1, reject both incomplete cases, accept both flags. Boss/encounter clear flags controlled to isolate interaction from combat; no natural boss/two-room victory claim. Existing scene collision dimensions and shared InteractiveArea3D unchanged.
Four native-camera1920x1080 captures b1-boss-wall-locked.png/ready.png and b2-boss-wall-locked.png/ready.png inspected: clue then single F prompt readable, no duplicate hint. Controlled scene has boss terminal flag preset, so route HUD can advertise onward exit independently of tested wall prerequisites; not a natural campaign capture. source-sha256.txt records matching source/trial hashes for both scenes, hidden_passage.gd, b1_relic_vault_door.gd and preserved exploration_fog.gd. Scoped diff check passes. Fixtures and inherited door-foot-check.gd.txt archived beside console.log/captures under docs/validation/annex-wall-hints-2026-12-09.
Limitations: actual room combat completion, complete campaign/manual input, physical Web/mobile, distant-camera and fog-lock-toggle matrix, independent owner/reviewer acceptance not tested. Existing fog policy remains; no hints explicitly exempted from fog. Vendor UID/anchor and shutdown RID/texture/ObjectDB/resource diagnostics remain in console.log. Initial and final source cache untouched, prior dirty .godot/uid_cache.bin/fog/docs preserved; no generator, production-save write, commit/push or independent sign-off.


## Tutorial comfort and optional inscriptions — final verification, 2026-12-09
Implemented and controlled native-runtime verified; no independent owner/reviewer acceptance. Direct user request also clarified that the next lesson's dialogue was freezing the Player before the current action finished. Source diagnosis: the old result callback immediately incremented the lesson while can_interact allowed active attacks/dash/skill; mentor then acquired the existing blocking story ownership. New completion is queued until grounded Idle/Run without parry/manual skill aim for 0.45s; next mentor dialogue receives another 0.45s grace. Shared Player FSM, story implementation, Dialogic addon/style, enemy AI and map geometry unchanged.

Production files/purposes:
- levels/level_1/basement_onboarding.gd: optional tutorial, 2m move/2 real melee contacts/0.5m dash, queued completion and safe mentor readiness, native skip with DONE/save/exit, cancels pending sample and removes live practice enemies, restores dummy. Keeps legacy numeric lessons, skill learning/SP and checkpoint rules. Skip ends only mentor_hint/basement_practice conversations, not foreign timelines.
- levels/level_1/practice_wave.tres: one native warrior and no mage; keeps one finite sample wave/no repeatable XP. No global combat stat changes.
- ui/mentor_guide.gd: waits for onboarding readiness before opening or replaying blocking tutorial conversation.
- ui/practice_hud.gd: native skip button, retains it above Dialogic's layer105 only during owned tutorial speech (layer106); other objective fields hidden during speech.
- ui/skill_tree_layout.gd: skip on the guided-learning overlay, cancellation/normal book close, explicit BỎ ẤN NÀY alongside existing defer and confirm, vertical action rows and fit by actual content minimum to avoid clipping in portrait/landscape.
- ui/arcana_rewards.gd: safe one-time decline persisted as per-floor choice "skipped"; leaves all three run slots/effect cooldowns intact and does not reoffer on reload. Existing defer still retains the reward.

Tests/docs files/purposes:
- tests/tutorial_comfort_check.gd and .gd.uid: isolated actual B1 action/timing, native pointer skip during dialogue/pending spawn/live wave/guided book, no SP/skill grants, persistent gate/DONE, inscription defer/decline/reload, three equipped slots/cooldowns and responsive full replacement controls. UID generated in disposable Godot, copied back.
- tests/practice_wave_check.gd: updates expected thresholds/composition/settling and handles the existing native ReviveMenu choice instead of obsolete auto-respawn assumption; full actual-input tutorial/checkpoint/death/retry/kill/gate/reload/legacy-save lane.
- tests/practice_edges_check.gd: waits for action completion grace before remapped cast assertion.
- specs/001-integrate-basement-stage/tasks.md: scope, acceptance and final task state; specs/001-integrate-basement-stage/validation.md: checks/results/limitations; docs/project-changes-2026-11-14.txt: this cumulative handoff.
- docs/validation/tutorial-comfort-2026-12-09/: final logs/exit codes, four screenshots, source hashes, historical-runs.zip and README.txt/manifest.json describing every included evidence file.

Final verification: disposable project plus distinct custom user directories, Godot4.7.2 Compatibility/ANGLE. Focused65/65, full tutorial with native shared book dialogue68/68, edges/remap8/8; all three engine exits0, no SCRIPT ERROR/Parse Error in these final lanes. Total141 selected passing assertions. Actual swings/dash/cast finish before the next conversation; real UI clicks release dialogue/book pause, cancel pending/live sample enemies, open/save exit and preserve equipped inscriptions on decline/reload. Full lane uses native Player death, clicks Hồi sinh, retries only sample, then native lethal enemy accounting opens gate; controlled kills do not establish natural newcomer balance. Four final1280x720/720x1280 captures inspected; replacement confirmation, decline and defer all fit. Ten source/trial SHA256 pairs match. Isolated editor import exit0 before the final layout-only refinement; final native lanes compile/load final scripts. Final git diff --check passed after text-only whitespace normalization.

Historical results are retained, excluded from final totals: fixture inferred-type parse error; initial synthetic mouse injection caused17 button failures; switching to native viewport input exposed actual Dialogic layer interception (57/61); layer correction62/62, empty-slot layout64/64, final full-slot replacement65/65 after fit correction. Old full fixture55/64 assumed automatic revive; updated native menu flow passes68/68. A later rendered attempt ended before the result marker (not counted); a headless attempt exhausted helper's process-frame load budget and cascaded null-stage errors (exit2, not product-fix proof). An older inscription transition fixture exited0 without assertion/result output and is not counted as a regression pass. All relevant raw logs retained in historical-runs.zip. Final successful full/edges runs used the GUI executable with hidden window and explicit wait/exit capture.

Known diagnostics/limits: existing vendor BattleFX UID fallback, cheat/revive-menu anchor and engine shutdown RID/texture/ObjectDB/resource-in-use diagnostics remain in logs. No claim of warning-free shutdown, full campaign/newcomer balance, physical mobile/Web/Safari/performance or independent teammate agreement. Cross-floor inscription regression was not established by the no-result legacy fixture; decline's disk reload and exact three-slot preservation are established by focused65. No generator, production-save/settings write, tracked-cache hand edit, commit or push. Initial .godot/uid_cache.bin dirty state preserved.


## Foxy readability through checkpoint, props and foreground walls — final, 2026-12-09
User screenshot reproduced on actual B1 tutorial checkpoint: stone and blue rune meshes hide Foxy's body/head. Direct Bao camera + Lam/Quan visual integration request; no independent teammate/reviewer agreement. All prior tutorial/inscription work, docs/evidence and dirty tracked .godot/uid_cache.bin preserved. No generator, production-save edit, commit or push.

Included files/purposes:
- scenes/camera/wall_occlusion.gd: catalog checkpoint-group and DecorProp meshes, including internal runtime-built children whose collider is a sibling; combine each prop's visible mesh bounds so stone/runes/components fade together, even when Player shares its ground position. Props use the existing22% alpha/fade/restore path independent of wall opt-in. Actors/particles excluded; hidden render layers/parent state respected. Existing GridMap/wall logic remains except optional foreground-only parameter; shader alpha hook retains the checkpoint's scene-local material and live active_mix tween.
- levels/objects/checkpoint/checkpoint_pillar.gdshader: explicit camera_occlusion_alpha default1 and ALPHA output; blue activation/glow calculation unchanged.
- levels/level_1/basement_1.tscn, basement_2.tscn, basement_3.tscn: only CameraRig wall_occlusion_fade_enabled=true. Necessary follow-up to rendered B1 south doorway/frame completely hiding walking Foxy; supersedes former opaque-wall opt-out for these three floors. No GridMap geometry, cell data, collider, trigger, room, save or gate rule changes.
- tests/prop_occlusion_check.gd and .gd.uid: isolated actual3-floor checkpoint/Player/render/restore/F-save fixture, live DecorProp with existing barrel asset and native collision, doorway visibility, material/camera-handoff/pause/hidden/free/reload checks. UID retained from Godot's automatic file import; no hand-written cache edits.
- specs/001-integrate-basement-stage/tasks.md: scope/refinement/complete task state; validation.md: actual checks/history/limitations; docs/project-changes-2026-11-14.txt: cumulative file/integration record.
- docs/validation/prop-occlusion-2026-12-09/: before/final runtime and exit logs,6rendered images,7source/trial hash pairs, historical-runs.zip, README.txt and manifest.json documenting each evidence file.

Final native Godot4.7.2 Compatibility/ANGLE, disposable copied project/distinct custom user directories: focused36/36, full native tutorial/shared dialogue/learning/checkpoint/death/revive/retry/clear/legacy-save68/68, both exits0. Total104 selected passing assertions, no SCRIPT ERROR/Parse Error in final two lanes. Actual B1 Player overlaps/stands behind checkpoint, walks away and into faded barrel collider; exact original standard/shader materials return, rune activation remains live, hidden props stay hidden, removal clears stale cache, camera takeover restores, pause retains readability. Native F and disk checkpoint checked on all3floors, B1scene reload retains activation. Foreground B1 doorway wall now reveals Player in inspected rendered capture, whereas the intermediate prop-only capture hid Foxy completely. All6final/before images inspected at actual1920x1080; B1checkpoint body, barrel and doorway plus B2/B3pillar readability established. Seven final source/trial hashes match. Full tutorial regression rerun after all3wall opt-ins, not only the intermediate prop-only version.

History excluded from final total: initial SceneTree fixture typed Player before autoload availability, causing compile/Nil cascades (stopped only task process); then two inferred Vector3 types repaired. Original baseline19/29:9genuine missing prop-fade assertions plus1incorrect fixture save-field name (expected checkpoint_id instead of actual checkpoint). First post-fix28/29 leaves only that fixture assertion; corrected prop-only29/29/native tutorial68/68 passed. Render inspection then exposed opaque doorway frame on actual walking route, prompting recorded3floor flag refinement; final36/68 supersede intermediate results. Raw baseline and excluded logs retained; no invented cause/product repair for fixture errors.

Shared integration: CameraRig's helper now handles tagged checkpoint/DecorProp visuals in every stage; explicit wall fade opt-in changed only Basement1–3. Canonical scene-local rune material remains owned by checkpoint; custom shaders without alpha hook stay unchanged. No combat targeting/AI, fog unlock/discovery masks/layers, save/checkpoint schema, interaction, collision or gate lifecycle redesign. Standard prop resources are duplicated for fading, shared asset alphas remain1.

Known diagnostics/limits: existing BattleFX UID fallback, cheat/revive menu anchor, same-state movement warnings and engine shutdown RID/texture/ObjectDB/resource-in-use warnings remain. Runtime verification covers controlled native Basement scenes and current tutorial, not a natural full-campaign/newcomer fight, every prop/angle, Garden/Castle visuals, physical mobile/Web/Safari or performance/independent aesthetic acceptance. No human sign-off inferred. Final git diff --check passed after documentation and text-only whitespace normalization.


## Seal VFX / opaque solid checkpoints / transparent concealment — final, 2026-12-09
User requests: decorate the Fairy seal, remove the recently added player-occlusion fade, keep checkpoint solid with its own collision, rotate every new seal FX90degrees, and show the gameplay background through concealed areas instead of black. Direct Bao VFX/render integration and Lam/Quan checkpoint/seal presentation scope; no independent owner/reviewer agreement. Preserve all earlier tutorial/inscription work and dirty tracked cache. No commit/push, production-save edit, map/library generator or hand-edit of tracked .godot caches.

Implemented files and purposes:
- levels/level_1/basement_expansion/fairy_seal.gd: staggered pixelfx rune loops along the public boundary; all five B1/B2 sprites explicitly face the camera with90degree roll, centers raised1.4m. Purple motes use nearest filtering and exported24fps/pivot. Hide when far/inside/unlocked; pause with scene. Exact locked warning and native boss-flag/collision/pathfinder open/close remain.
- assets/effects/pixelfx/environment/fairy-seal-runes/fairy-seal-runes.png: dedicated purple96-frame stock rune export, original warm project rune sheet preserved; fairy-seal-runes.json: frame rectangles/24fps/4s loop/pivot; fairy-seal-runes.png.import: native Godot texture-import identity/settings; LICENSE: upstream MIT; PROVENANCE.txt: source, credits, options, renaming and candidate choice. Existing pixelfx rune-circle reused, not new vendor source or copied third-party art without license; slash/ice-shield files unchanged.
- levels/objects/checkpoint/checkpoint.tscn: adds separate world-layer StaticBody/Box1.6x2.33x1.18 centered atY1.165, matching measured stone AABB. Existing Area1.8x2x1.8, save logic/labels/IDs and Spawn remain. Physical radius/offset of Player accounted for in checks.
- levels/objects/checkpoint/basement_checkpoint.tscn: disables new solid shape only in inherited legacy version whose pillar is hidden, avoiding an invisible obstacle.
- levels/level_1/exploration_fog.gd: narrowly exempt seal-effect descendants from fog; preserve concealed annex/gates and warning. Replace rendered black cover with private floor mesh/library/material copies plus per-cell R8 visibility texture, retain logical alpha records and source GridMap/children/IDs/collider/transform data. Restore original library on controller exit. Source libraries remain unchanged; no reveal/save predicate redesign.
- levels/level_1/floor_visibility.gdshader: alpha-scissor unseen floor fragments to reveal existing BG_CANVAS paint; preserves current floor color/texture/UV/roughness/metallic/vertex tint. Opaque actors/props unaffected.
- tests/seal_vfx_solid_checkpoint_check.gd and .gd.uid: final76 actual native checks across B1/B2/B3, geometry/opacity/F-save, legacy invisible-shape guard, VFX animation/pause/90degree basis/lock/unlock/reload, exact original floor collider/transform/material preservation, background pixel comparison, named Annex arrivals and real respawn safety.
- tests/practice_wave_check.gd: only new final diagnostic prints actual approach position; original proven input route restored after interim route experiments. Prior native-revive/grace/2hit/1warrior updates belong to the preserved earlier tutorial group.
- specs/001-integrate-basement-stage/tasks.md and validation.md: scope/corrections/final state/evidence/limits; docs/project-changes-2026-11-14.txt: cumulative record.
- docs/validation/prop-occlusion-2026-12-09/prop_occlusion_check.gd.txt and .gd.uid.txt: retired prior fade test preserved as historical evidence; that directory README.txt/manifest.json now explicitly mark previous fade results superseded by user request.
- docs/validation/seal-vfx-solid-checkpoint-2026-12-09/: native final logs/exit codes, six captures, rendered candidate contact sheets, original purple export contact/sheet/metadata, source hashes, historical-runs.zip, pixelfx-check.txt, README.txt/manifest.json mapping every included file to purpose.

Removed at user's request: exact previous additions in scenes/camera/wall_occlusion.gd, levels/objects/checkpoint/checkpoint_pillar.gdshader and basement_1.tscn/basement_2.tscn/basement_3.tscn. Confirmed those five match HEAD again; they had no other incoming dirty edits. No source prop-occlusion test remains active. Baseline camera behavior retained, Basement fade opt-ins disabled. The previous104fade assertions remain historical, not current feature acceptance.

Final validation: disposable project/private user directories, Godot4.7.2 Compatibility/ANGLE. Focused76/76 exit0, complete tutorial with native book speech/learning/checkpoint/death/ReviveMenu/retry/clear/legacy-save68/68 exit0;144selected passing native assertions, no SCRIPT ERROR/SHADER ERROR/Parse Error in final lanes. Stock pixelfx rune-circle checker1/1pass,0warnings. Native import exit0 before final roll/floor refinement; final native lanes compile/draw final scripts/shader. Actual Player movement blocks on all4pillar faces while F/Area save works, stone remains alpha1, original activation shader has no occlusion hook, Spawn and hidden-pillar legacy are safe. Native named B3->B2 Annex/B2->B1 Annex arrivals settle clear of solids and real respawns restore safe checkpoint Spawn/ID.

Transparent-background evidence: B1/B2/B3 masks preserve every used floor collider/mesh transform and source material, and samples of concealed floor pixels match an actual background-only render:27/121 B1,120/230 B2,12/56 B3 samples. Other samples may be occluded by visible border/UI; require positive matching paint pixels, not black-only matches. All6final1920x1080 captures inspected: public purple vertical sigils, hidden area shows existing purple/teal paint, ordinary floor/opaque checkpoint retained. Boss clear flags controlled; no natural boss fight/full campaign claim. Existing release/room reveal predicates remain, hidden gate art is still concealed and actual lock rejects traversal until native flag opens it.

Excluded history: initial fixture inferred legacy type parse error;49/53 run had2wrong capsule-center assumptions and2unlock-story interruptions, corrected to use actual Player collision-shape offset and isolate unrelated story process; original warm project rune sheet was visually unsuitable, so exported dedicated purple sheet. Corrected unrotated53/53 and rotated55/55 are intermediate. Interim tutorial paths66/68 and later8cascading failures were fixture navigation changes around furniture; restoring original route passes68/68 with new solid and final transparent floors (diagnostic pos21.66666,0.952752,15; dummy22,1,12). Final70focused passed before6added Annex-arrival/respawn safety checks; final76supersedes it. Native import initially saw duplicated resource UIDs in an old nested output/git-push-safety backup inside disposable copy; added output/.gdignore only there and reimported; no source backup/cache deletion. Raw logs retained. --gif candidate render emitted contact PNG only without ffmpeg; in-game timed animation checks establish motion.

Integration/limits: shared stock checkpoint collider also affects other scenes using this prefab; main/Annex Basement, default Spawn, real death/retry and legacy hidden version checked. Garden/Castle/all historical saves/manual all-angle/mobile/Web/Safari and performance are not exhaustively verified. Native floor clipping is tested on current three Basement layouts and existing standard floor materials; no acceptance inferred beyond these checks. Existing vendor UID fallbacks, cheat/revive anchor, repeated same-state and shutdown RID/texture/ObjectDB/resource-in-use diagnostics remain. Prior docs/evidence and initial cache changes preserved. Final git diff --check passed; all13 source/trial hash pairs match. Only text whitespace normalization followed runtime checks.


## Player visibility and Arcane bosses — 2026-12-09 (before implementation)
Direct user request: Player visible above all world objects; Executioner attack danger areas; Necromancer immune to detrimental effects and faster/more varied summons. Bao Player presentation; Duy enemy integration under current request and recorded cross-owner authorization/user-reported Duy tuning approval; no independent reviewer agreement. Initial dirty .godot/uid_cache.bin preserved. No map/fade/collision/save/generator changes.
AC: native Player body/held art draws above opaque/transparent world objects, retaining intentional hide/UI and object solidity/opacity. Executioner sector uses range/dot0.3 and skill ring range+1; locked heading, pause/freeze/cancel/death cleanup, native damage unchanged. Necromancer rejects slow/freeze/stun/burn/status art/stagger, still takes direct damage; other enemies unchanged. Reversible tuning: speed1.6->2.2; summon cooldown2->1s;3/cast,12 living cap(was5); four existing skeleton variants round robin; summon animation1.8x(was1.2x). Floor/body checks,zero summon XP,boss cleanup retained. Validate disposable Godot/private user rendered scenes: pixel occlusion/solid checkpoint, statuses/damage, actual summon timing/cap/placement/variety/cleanup and warning lifecycle/damage plus regressions. Natural campaign/mobile/Web/independent acceptance separate. Status implementing.


### Player visibility and Arcane bosses — implemented and controlled-runtime verified, 2026-12-09
- [x] Native Player body and held/offhand art draw above world objects; up-facing equipment remains behind body, front equipment ahead. Intentional hide/HUD and world materials/collision unchanged. Deferred freed-art setup is guarded.
- [x] Executioner ordinary sector matches range/dot0.3, radial skill ring range+1; impact/cancel/freeze/pause/death checked. Native damage/timing retained.
- [x] Necromancer immune to stun/freeze/slow/burn, attached status art, elemental combo marks and hit/parry stagger; direct damage retained. Speed2.2, summon rest1s, animation1.8x,3/cast,12living cap, warrior/mage/grandwarrior/grandmage round robin, safe floor/body probes, zero summon XP and native cleanup.
- [x] Disposable Godot4.7.2 Compatibility/ANGLE final sequential lanes34/34+177/177+720/720+39/39+76/76=1046passing assertions, all exits0, no ERROR/Script/Parse/Shader Error in final logs. Rendered opaque cover, actual B1 checkpoint, Executioner and army images inspected; all12source/trial hashes match. Scoped diff check passes. Evidence: docs/validation/player-arcane-readability-2026-12-09/README.txt.
- [ ] Natural campaign/boss balance, all maps/angles, physical mobile/Web/Safari/performance and independent owner/reviewer acceptance remain unverified. Initial tracked cache change preserved; no commit/push/production save/generator.


### Player replacement and elemental forms — final v2 state, 2026-12-09
[x] Shipped default neutral tier1 blue-black wizard replaces Foxy; face v2 fixes incorrect gray skin highlight after user feedback. Native respec returns neutral, unlocked ultimate milestones select current-element tier2/3; per-instance animation and separate weapon poses preserved. Matching short transform FX and neon texture sync implemented.
[x] Final rendered547/547 + actual B1 default/evolved12/12; current headless melee72/72 (4OS-cursor checks explicitly skipped),631selected assertions, exits0. Final v2 import0; PixelFX1/1; source/trial hashes and8unchanged authored sheet copies verified. Native face, forms, FX, side/back and strike screenshots inspected. Full evidence/history/limits: docs/validation/player-elemental-forms-2026-12-09/README.txt.
[ ] Rendered melee OS-cursor4assertions failed in hidden window and remain unverified, mobile/Web/Safari/full campaign/export/performance/independent review remain unverified; no aesthetic approval invented. Existing UID/anchor/same-state/shutdown diagnostics retained. No production saves/generator/cache hand edits/commit/push. Cumulative journal restored from21ef4d74parent because asset commit deleted it; all old content retained. Initial source cache dirty preserved.

Final repository verification: scoped git diff --check exit0 (only CRLF normalization warning). All18runtime source/trial pairs match;8supplied sheet copies unchanged. pixelfx-check.log confirms1/1pass,0warnings. diff-check.log and pixelfx-check.log are included in the evidence manifest and file-purpose inventory. Final image default-tier1-face-v2.png shows warm face/gray side hair; actual B1 v2 captured and inspected. No further implementation changes after final native lanes.


## The Unknow identity/menu/dialogue — native verification completed2026-12-10
Direct user request/Bao presentation boundary. Started2026-12-09, finished after local midnight. Baseline clean; no gameplay/map/enemy/economy behavior/schema or teammate-system implementation changes. Internal foxy ID remains to preserve all existing timelines. UI helper reads exactly existing weapon_form/weapon_evolution_tier and appearance SHEETS. Showcase independently previews all nine available bodies and does not mutate saves/unlocks.
Disposable project/private custom user dir ArcanaTheUnknow-20261209 and SaveSystem unknow-fixture.json. Native Godot4.7.2 Compatibility/ANGLE actual menu/Player/Dialogic/loading fixture154/154, final result FAILURES=0, process exited; detached launch did not retain OS exit code. Existing main_menu_check --layout-only42/42 exit0, trial-only user-dir guard changed. Import exit0. Source/trial18runtime pairs match; no final Script/Parse/Shader Errors. Tests cover nine show states/wrap, idle advance/transition end, state+save bytes unchanged,1280x720/540x960 and regression resolutions, confirmation retained, exact rendered speaker name, actual portrait atlas vs Player across native purchases/four elements/two tiers, neutral before ultimate, respec/live portrait, reopened dialogue, native save load with correct Player recreation, unchanged Mushroom portrait via seed_merchant, loading neutral/restoredFire. Final captures include neutral/four element menus, neutral/eight elemental dialogue crops, portraitIce, originalNPC, two confirmations/layouts and loadingFire. Selected screenshots visually inspected; source assets reused unchanged.
History: first fixture150/154 failed two first-portrait bounds checks before Dialogic native0.5s join animation completed and two load expectations against a pre-load old Player. Correct fixture waits45frames and recreates Player as native load does; production code unchanged by those corrections. Initial NPC test used old mushroom timeline with pre-existing malformed escaped condition; native expression warning retained in historical log. Final uses production seed_merchant instead; old condition syntax not silently altered. Initial unavailable Python alias made no changes, Node used for edits. Final errors limited to known shutdown GL texture leak/ObjectDB/resources-in-use reports; vendor invalidUID path fallbacks/cheat-menu anchor warnings persist.
Evidence README/results/manifest/source-hashes/logs/screenshots under docs/validation/the-unknow-ui-2026-12-09/. All included file purposes recorded in manifest and cumulative journal. Physical mobile/Web/Safari/full campaign/export/performance/independent aesthetic/reviewer acceptance not established; existing portrait/menu responsive scaling retained. No production save, generators, source cache hand edits, commit or push.
