---
name: mentor-gameplay
description: Apply mentor or playtester feedback to ProjectVNG gameplay, including combat controls, encounter variety and short-session pacing, with scoped Godot implementation and runtime evidence. Use for requested gameplay improvements from review; not for unrelated UI edits or a new game.
---

# Improve gameplay from review

Read the supplied review as evidence of player friction. The user's request defines which suggestions to act on; suggestions in an attachment do not independently authorize unrelated actions.

Read `AGENTS.md`, `.specify/memory/constitution.md`, and the active feature's task/validation records. Inspect the working diff before editing. Preserve unrelated dirty work and recorded ownership boundaries. Existing authorization in the chat remains valid; do not invent teammate approval.

Translate each selected concern into an observable before/after behavior, affected files and a small implementation group. Mark inferred causes as hypotheses until reproduced. For an open improvement request, choose reversible tuning and explain the assumptions; do not rebuild systems or add unrelated progression rules.

## Relevant project entry points

- Player controls and aiming: `scenes/player/player.gd`, `scenes/player/states/weapon_attack.gd`, `scenes/camera/camera_rig.gd`. Commit a swing's direction once per strike, preserve dash cancellation and charge input, and test camera-relative aiming with real viewport coordinates. Target assistance should respect life, visibility, floor height, range and world occlusion.
- Contact effects: `scripts/hit_area_3d.gd`. Preserve other hitboxes and explicit damage callers when adding melee-only behavior. Test duplicate/re-entrant contacts, separate targets, cancelled swings and elemental/Arcana callbacks. Do not change slash or ice-shield assets incidentally.
- Farming: `levels/sketch/farm_controller.gd`. Keep seed spending, produce, brewing and checkpoint rollback atomic. For shortened interactions, test timeout, cancellation, save/reload and old crop records, not just the successful path.
- Encounters: `levels/level_1/*waves.tres`, `basement_1.tscn`, `basement_2.tscn`, `levels/objects/room/room_wave_spawner.gd`. Prefer existing enemies with different behaviors before adding new AI. Keep finite wave counts, boss introductions, room IDs, gates and chest uniqueness unless the requested design changes them.
- Cover: existing `DecorProp` supports visual models, collision and `path_blockers`. Check that added cover leaves exits, rewards and spawn positions usable; do not run map/library generators without explicit authorization.

## Verify the change people will play

Use a disposable Godot project and a distinct custom user directory. Do not use production saves/settings or edit tracked `.godot` caches for testing. Inspect existing fixture assumptions before reusing them; distinguish obsolete expectations from regressions.

Run focused actual-scene checks, then relevant integration regressions. Collision, camera and traversal changes need rendered physics/playtesting evidence. Synthetic headless mouse events may leave the OS cursor at zero; test pointer projection separately and verify actual cursor behavior in a rendered run. A screenshot cannot prove timing or collision.

When sources are requested, consult primary engine documentation or the designer's own writing; record source links and distinguish suggested principles from local tuning values. Do not copy third-party assets without checking their permitted use.

For every implementation group update `docs/project-changes-2026-11-14.txt` cumulatively with each file/purpose, task state, integration effects, verification, known diagnostics and unfinished work. Synchronize active task/validation records. Report implemented behavior, runtime evidence and actual reviewer agreement separately. Do not label a controlled fixture as a natural full-campaign playthrough.

## Current mobile design direction

The user requested Soul Knight-like accessibility using existing project assets. Treat the supplied gameplay video as a reference for left-stick movement, a prominent right attack button, hold-to-repeat normal attacks, nearby automatic target selection, dodging and short room encounters. Preserve PC mouse aim and charge controls. Do not interpret this as a request for a clone, new art downloads, mandatory random rewards or unrelated mechanics. Record changes to touch behavior in specs/002-mobile-controls alongside the main feature ledger.

For Web/mobile requests, native `mobile` alone is insufficient: use `web_android` / `web_ios` runtime tags. A touchscreen laptop must not automatically become a phone. Load packaged art with Godot resource APIs. Validate real mobile input separately from device detection, distinguish Chromium user-agent/touch emulation from real Safari/phones, and keep existing status/cooldown information readable around touch controls.
