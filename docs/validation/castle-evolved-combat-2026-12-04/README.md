# N208: Castle evolved combat replacement — 2026-12-04

Implemented on direct user authorization, including the clarification that the four corresponding old enemies must be **replaced**. No additive enemies/waves. Ownership boundary: Duy enemy AI and Lam/Quan encounter resource integration; no independent owner/reviewer agreement is asserted. Incoming dirty work and N204–N207 are preserved.

## Result and integration

Castle-only combat scenes inherit the existing Grand Warrior, Grand Mage, Solar and Lunar art scenes, including their native animation impact callbacks. The art/Basement variants retain their previous behavior. Authored base values, before existing detection/stage/day-night multipliers:

| Profile | HP | Damage | Speed | Attack range | Behavior |
| --- | ---: | ---: | ---: | ---: | --- |
| Grand Warrior | 30 | 2 | 5 | 3 | Separately warned two-cleave combo; locked charge |
| Grand Mage | 20 | 2 | 7 | 11 | Three-shot bone fan; delayed bone trap; retreat/orbit |
| Solar | 32 | 2 | 3 | 9 | Sun lance; three staggered solar marks; close nova |
| Lunar | 45 | 2 | 3.6 | 3.3 | Lunge; wide staff sweep; crescent volley; sidestep |

All four exceed the original HP/damage/reach (10/5/15/25 HP, damage1, ranges2/9/6/2.1 respectively). Charge selection stops at6m. Locked windups last0.45–0.75s before the native animation; recovery follows. Grand Mage fan warning is a conservative11m/45deg half-angle sector; Lunar9m/30deg. Per-volley contact dedup prevents shotgun damage. Nearby attack concurrency is bounded to2; owned projectiles/effects to12/6. Offscreen casters approach into view. Safe physics movement checks walls/floors and does not teleport.

Status/health interruption cancels queued actions and warnings; after hurt, a1.8s damage-accepting retaliation opportunity prevents endless ordinary-hit flinching, while parry/freeze/stun still interrupt. Effects use Stage children to preserve the Enemy-only container contract. Owner death/unload removes owned hazards and non-reflected shots. Reflected shots belong to Player and receive one fresh bounded return trip. Physics-time projectile lifetime respects pause. A minimal explicit phase-role adapter retains native day/night multipliers and basic-enemy fallback.

Castle now uses dedicated guard/mixed resources, both preserving3/4/6 waves (13actors); RoomC shares RoomB's mixed resource. Castle B2 guard/mystic resources preserve3/4 waves (7actors per each of5rooms). Four configurations have zero references to the old counterpart scenes. `castle.tscn` changed only external resource paths: nodes/cells/geometry are byte-equivalent after excluding ext_resource lines. Bosses, room IDs, gates, rewards, saves and Basement wave resources remain unchanged. All13prior N207 art/resource/test hashes still match.

## Native runtime evidence

Godot4.7.2 native GL Compatibility/ANGLE, AMD Radeon780M. Rendered controlled physics fixtures in a disposable project, not a natural campaign playthrough. `trial-paths.json` records the executable/project; `results.json` records both isolated custom user directories. Early runs use ArcanaWaveN87CompactN190BossN199N201N204N208; later runs append N207 to satisfy unchanged legacy fixture safety guards. Source project settings/production saves were not used or edited for testing.

| Selected log | Passing assertions | Result |
| --- | ---: | --- |
| combat-verified.log | 95 | exit0, no failed asserts/script errors |
| edges-verified.log | 24 | exit0, no failed asserts/script errors |
| waves-verified.log | 216 | exit0, no failed asserts/script errors |
| castle-rooms-regression.log | 198 | exit0, no failed asserts/script errors |
| boss-showcase-current.log | 20 | exit0, no failed asserts/script errors |
| basement-wizard-regression.log | 126 | exit0, no failed asserts/script errors |
| **Total** | **679** | **6 successful exits** |

Combat: all10manual attacks and10contextual AI selections; native animation damage once, combo, movement, retreat/sidestep/charge, real equipped Player parry, interruption, phase/status/no-heal, wall/ledge/height and pause. Edge cases: retaliation, concurrent attackers, hazard once-only/line-of-sight, missed line/cone, out-of-range approach, bounded paused/reflected projectile lifetime, reflection ownership and base phase fallback. Actual-scene wave test: Castle RoomA/B and all5CastleB2rooms, same counts, replaced roster, real trigger/death/gate/clear/Arcana/reload; native caster AI cast without manually starting an action, Stage effect parent and unchanged enemy count. RoomC shares the tested mixed resource, not a separate full RoomC playthrough. Existing198room checks cover native Castle/CB2 route/checkpoint/secrets/loot/return; current20story checks cover dialogue -> existing unskippable boss showcase -> combat. Unchanged126wizard checks cover native art/AI/status/day-night. Room198 and boss20/Basement126 were run before the last projectile/camera/effect-parent refinements; final combat/edges/waves specifically cover those changes.

`hashes.json`:17final runtime source/trial pairs match. `invariants.json`: scene/path/count/Basement/N207 invariants. Screenshots show the roster, room waves and all10warning shapes; they support visual inspection, not timing/collision proof. Reproduction: copy project to a disposable directory with a distinct custom user dir containing N208 (and legacy CompactN190/BossN199/N207 guard tokens for corresponding regressions), import normally, then run `--path <trial> --script res://tests/castle_elite_combat_check.gd`, similarly edges/waves; use native rendered mode. Never run these against production user data. Load smoke is separate and not added to679.

## Historical failures and existing diagnostics

Retained, excluded history: first combat typed Player caused pre-autoload GameManager compilation; fixture now uses runtime Variant, no Player change. Exact owned hung process was stopped. Second combat79/80 used an80tick fan wait shorter than1.0s animation callback plus5m flight; fixture now waits120ticks. Earlier successful intermediate combat/edge/wave runs are superseded by selected logs. Old N181 boss-story check12/14 assumes immediate control after dialogue, obsolete after existing N199unskippable showcase; current N199presentation fixture20/20 passes. No production boss/story behavior was changed to satisfy stale expectations.

Selected logs retain8existing BattleFX invalid-UID text-path fallback warnings, the existing cheat-menu anchor warning, debug/same-state messages. There are zero selected failed assertions/SCRIPT ERROR/ERROR; this does not mean zero warnings. One read-only bookkeeping call looked for trial.json instead of trial-paths.json; corrected without source impact. Full diagnostic arrays are in results.json.

## Source inspiration and limits

Official [Guardian Tales director letter](https://www.guardiantales.com/news/4630) and [game site](https://www.guardiantales.com/) informed distinct combat roles and readable dangerous attacks worth dodging. Official [Supergiant update archive](https://www.supergiantgames.com/blog/6/) and [High Speed Update](https://www.supergiantgames.com/blog/gear-up-for-the-high-speed-update/) informed elite attack variants and challenge variety. Mechanics, numbers and timings above are local ProjectVNG tuning/inferences, not copied specifications or assets.

Natural full-campaign difficulty/fun/pacing, physical devices/controllers, Web/Safari/export and performance are unverified. No independent acceptance/sign-off, commit/push or publication. No map/library generator, tracked cache hand-edit/discard, art generation, slash/ice-shield or base Player/boss/spawner/Stage implementation changes in N208. Cumulative scope and every file purpose are recorded in file-purposes.json and docs/project-changes-2026-11-14.txt; manifest.json inventories all evidence artifacts except itself.
