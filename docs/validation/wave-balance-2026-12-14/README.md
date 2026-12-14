# Wave pursuit, spear and Attack balance — 2026-12-14

Direct user-requested changes on baseline `b9eaee62` (clean working tree).
The request authorizes the bounded Duy AI/Bao player changes. No independent
owner review, teammate agreement or whole-feature acceptance is claimed.

## Implemented behavior

- A started, uncleared wave alerts all its enemies to a living player in its own
  room. Local sight radius, the two-mob acquisition limit and chase rest no longer
  keep wave actors idle. Room/floor/death boundaries remain enforced.
- Ranged actors approach when out of range or behind cover. Castle casters also
  close until they are visible enough for their existing attack decision.
- Room-local paths use static physics, body sweeps, floor support and cached
  graphs. A larger enemy may approach a reachable attack position instead of
  requiring its body to fit at the player's exact position. Native range, sight,
  telegraphs, cooldowns and Castle attack slots are retained.
- Spawn candidate rings stay inside the room. The clearance capsule persists
  from `_ready()` and is physics-synchronized before queries; its feet align with
  the floor clearance. This prevents selecting positions inside props.
- Spear reach is 1.71 instead of 1.9 at all tiers. Attack adds 0.5 internal damage
  per rank, displayed as +5; damage helpers and skill descriptions retain halves.
- The separate [Skill Point report](../../skill-points-tutorial-den-het-game.md)
  lists each room/wave and level-up location, including route assumptions.

## Executed checks

Godot **4.7.2**, Windows PC, Compatibility rendering. Production saves/settings
and source `.godot` caches were not used for writes. Test project:
`C:/Users/BaoHo/AppData/Local/Temp/ArcanaVisualTrial-fd62459b6aa2465a817422989f383bcc`.
Custom user data is the identically named folder under `AppData/Roaming`.
Only the trial excludes `output/` backups with `.gdignore` before editor import,
avoiding duplicate backup UIDs. Production project settings were not changed.

| Check | Result | Evidence |
|---|---|---|
| Headless real physics/AI, 12 resource-derived enemy types | **141/141 PASS** | `pursuit-impact-final.log` |
| Rendered prepared encounters, all 18 wave rooms | **132/132 PASS** | `rooms-verified.log` |
| Existing non-wave awareness regression | **15/15 PASS** | `outside-wave-regression.log` |
| Loaded-resource census and report generation | **PASS**, 2,500 EXP / Lv8 | `campaign-census.json`, `progression-verified.log` |
| Source/trial SHA-256 comparison | **20/20 match** | `source-hashes.json` |
| Whitespace check | **PASS** | `git diff --check` |

The 141 checks include distant stationary targets, all 12 actors' actual attacks
reaching Player.HurtArea, melee/mage detours around an 8m wall, five simultaneous
targets, explicit Tutorial provider inheritance, detector exit retention and
room/floor/death/unstarted boundaries. Player invulnerability keeps this fixture
stationary: a hurt contact is not a survival/difficulty measurement. All Attack
ranks additionally deliver fractional damage through the real enemy HurtArea;
the real spear combo hitbox and actual EXP award API are checked.

The 132 rendered assertions cover 57 enemy-type/room cases, 57 player placement
checks against static props and the largest authored batch in each of 18 rooms.
They use actual stage geometry, spawn validation, physics and AI with a fixed
player. Scheduling is held by the fixture and boss presentation is explicitly
restored/ended before judging movement. F1 static bosses are marked cleared in
that fixture because they are separate from wave rooms. This is controlled
encounter verification, not a continuous natural campaign playthrough.

The old awareness fixture is unchanged in production. Its exact user-directory
guard alone is adapted in the trial to allow this isolated run. It verifies local
detection/patrol, two nearby normal mobs, pause, reacquisition and room/floor exit
when the wave provider is marked completed.

Final accepted logs contain **no SCRIPT ERROR or ERROR lines**. Existing vendor
UID fallback and Cheat Menu anchor warnings remain. Earlier trial-only failures
included missing imports, fixture API/type errors, pausing an intro without
restoring it, and targets placed inside props; they are not accepted results.

`spawn-shape-diagnostic.log` is deliberately separate negative evidence. At the
known B2 ArchiveBoxes point the same capsule query reports `FRESH_CAPSULE 0`,
then `SYNCED_CAPSULE 1` after two physics frames. Its subsequent attack failures
use a deliberately inside-prop target and are not AI acceptance failures after
the spawn synchronization fix. A focused valid B2 rerun passed 9/9 before the
complete rendered run.

## Reproduce

1. Prepare a disposable project with `tools/run_visual_trial.ps1 -PrepareOnly`.
   Exclude `output/` backups in that trial with `output/.gdignore`, then import
   using Godot `--headless --path TRIAL --editor --import`. Keep custom user data.
2. Run `res://tools/campaign_progression_report.tscn` headlessly. It writes the
   census and Markdown report to the isolated `user://` directory.
3. Run `res://tests/wave_pursuit_check.tscn` headlessly.
4. Run `res://tests/wave_room_navigation_check.tscn` with
   `--rendering-method gl_compatibility`. Optional selection:
   `-- --room=basement_2/Room1`.

Rendered mage captures are retained in the isolated user directory as
`navigation-<map>-<room>-<enemy>.png`. B2 Room1 capture inspected.

## Limits and remaining review

No natural full-campaign replay, physical mobile/Web export, crowded-wave
performance profiling or independent Bao/Duy/Lam/Quan sign-off. Graphs are lazily
cached per room/body shape; changing static geometry after a graph is built would
need cache invalidation. No wave rosters, maps, generators, save schema, EXP curve,
reward amounts, commits or pushes were changed. Report totals assume New Game,
one full clear and collecting all EXP; they include already-spent SP.
