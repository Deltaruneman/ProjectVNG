# Mobile Controls Task

**Status:** Implemented; N128/N129 native integration and exported-component browser emulation verified. Physical device/full-game export acceptance pending.
**Owner:** Bao (player movement, combat, skills, and skill UI).
**User authorization:** Bao directly requested a mobile joystick and touch actions that cover desktop gameplay controls.
**Feature scope:** Add a touch-only movement joystick and on-screen action buttons to the existing HUD. Reuse the supplied Joystick Pack under `assets/vendor/Joystick Pack/`. Keep each action routed through the current InputMap/gameplay handlers and preserve keyboard/mouse behavior.

## Acceptance criteria

- On touch devices, the left virtual joystick supplies analog movement in the same camera-relative directions as WASD/arrow keys. Releasing or canceling the joystick returns movement input to zero; joystick input also cancels automatic stair movement.
- On-screen actions cover attack, jump, carry, skill cast, active skill slots 1–4, weapon throw, dash, parry, ultimate, quick item, interact, inventory, skill tree, and pause/cancel.
- Hold/release actions (attack, carry, skill cast, active skill aim, and weapon throw) preserve their existing press/release behavior; taps trigger one-shot actions once.
- While holding a skill/throw action, a second touch in the open right-side play area updates the existing camera aim pointer; touching a control button does not move the aim point.
- Touch controls support simultaneous touches and never leave an action held after finger release/cancel. Pause remains reachable while the game is paused.
- Menus and gameplay UI can be tapped on touchscreens. Controls remain hidden on non-touch desktops, and existing desktop bindings/behavior remain unchanged.
- The supplied asset folder remains intact; gameplay/combat values, map scenes, enemy systems, save data, and input bindings are unchanged.

## Files and review boundary

- `ui/mobile_controls.tscn`, `ui/mobile_controls.gd`: touch-only controls, supplied joystick visuals, action button layout and press/release forwarding.
- `ui/hud.tscn`: mount the mobile controls in the existing HUD.
- `scenes/player/player.gd`: merge the joystick vector with the existing keyboard movement vector and automatic-stair cancellation check.
- `scenes/camera/camera_rig.gd`: expose a narrow screen-aim setter used by the mobile touch aim surface; fixed camera movement/framing remains out of scope.
- `ui/pause_menu.gd`: accept the existing `ui_cancel` action so the mobile pause control can open and close the menu.
- This task, its validation ledger, and `docs/project-changes-2026-11-14.txt`: scope and evidence record.

## Verification plan and limits

- Static review: confirm all advertised actions use existing InputMap names; review press/release cleanup, touch-only visibility, layout, and bounded diffs; run `git diff --check`.
- Runtime acceptance (not run unless requested): Godot playthrough on a touch device or touch simulator for joystick movement, concurrent joystick/action/aim touches, aim-release behavior, menu taps, pause/cancel, and desktop regression. Until observed, these behaviors remain unverified.
- No unresolved design question blocks the implementation. No independent teammate sign-off is claimed; implementation is within Bao's ownership.

## N128 — Reference-driven mobile combat update
User requests Soul Knight-like mobile action using current assets, and supplies a video with hold-to-repeat attack. This supersedes the old attack-button hold-to-charge behavior only: ATK becomes repeated short normal attacks, a separate CHARGE button retains held attack. Keyboard/mouse unchanged. Existing user authorization persists, no independent reviewer acceptance. AC: simultaneous joystick+attack, release/pause/dialogue/menu/hide cleanup, automatic nearby targeting, no accidental charge from ATK, and separately usable charge. Tests must exercise current Player state machine plus simulated touch buttons; real phone/export testing remains separate.

### N128 follow-up — Mobile Web detection and right-thumb layout
User confirms Web delivery: show touch controls on phones, hide on desktop (including touchscreen laptops). Use Godot runtime web_android/web_ios tags, native mobile tag; do not use touchscreen availability as a platform proxy. Reuse imported Texture2D resources so Joystick Pack loads from exported PCK. Arrange separate skill rows, right-thumb attack/jump/dash/parry cluster and context buttons without overlap. Blox Fruits Modern Controls public showcase and user video are design references; exact latest layout not independently reproduced. Validate desktop absence, separated hit circles, resource loading and existing Player flows; actual phone/browser remains separate acceptance. N126 fixture found B2 Room1 cover crossed grid cells; align those two props with cell centers to preserve physical clearance along graph routes.

### N128 final state
- [x] Native rendered actual Player/control integration: 18/18.
- [x] Exported real touch component: desktop and touchscreen laptop hidden; Android/iPhone browser emulation visible with packaged textures and two-touch movement+jump/release: 4/4 profiles.
- [x] Existing desktop hotbar/status UI preserved; touch hit circles separated; existing joystick textures reused.
- [ ] Physical phones, Safari/WebKit, full game export/performance, natural campaign and independent review not performed. See validation ledger for scope and diagnostics.

## N129 — Two-thumb directional combat (2026-12-01)
Owner: Bao. User requests existing-asset Soul Knight-like gameplay/control improvements. Scope: mobile_controls, Player melee input adapter, focused mobile fixture. Existing dirty work preserved; no independent review agreement.
Acceptance before implementation: hold ATK retains auto-target/repeat; drag ATK selects camera-relative heading without a third finger or off-direction target snapping. Release/cancel clears repeat/heading. Movement finger remains captured outside its circle and cannot be stolen. Menu/dialogue/pause/hide/focus loss clears held actions and touch IDs; fresh touch required on return. Existing charge and PC pointer retained. Existing Joystick Pack supplies the aim handle.
Verification: real Player fixture with InputEventScreenTouch/Drag, concurrent movement/attack, direction, cancel/re-entry and menu cleanup; disposable-project rendered integration and melee regression. Physical phones/Safari and natural campaign remain separate. Status: in progress.

### N129 final state
- [x] Captured movement + attack sticks, center auto aim/manual drag, release/cancel and camera projection implemented using existing art.
- [x] Real Player fixture: 34/34 headless-local-input and final rendered; native held carry releases on pause; focus/dialogue/hide cleanup and fresh-touch re-entry covered.
- [x] Melee regression: windowed rendered 78/78, including actual OS cursor and per-strike direction.
- [x] Exported touch component: desktop/touch-laptop/Android/iPhone Chromium emulation 4/4, simultaneous movement+jump and movement+attack drag outside circles, touchCancel clears both.
- [ ] Physical phones/Safari, natural campaign/menu usability, safe-area/orientation acceptance, full game Web export/performance and independent review remain pending.


## N130 — Immediate held melee and combat feedback (2026-12-01)
Owner: Bao (input/combat/camera/FX); Duy shared enemy health signal integration under existing recorded N116/N117 cross-owner user authorization. No new teammate/reviewer approval claimed. User explicitly removes melee charge, superseding N128/N129 charge-preservation guidance on PC and mobile. Scope: weapon_attack.gd, player_state.gd, player.gd aim-ray adapter, mobile_controls.gd, camera_rig.gd, battle_vfx.gd, enemy.gd; existing pixelfx spawn/poof export; focused feedback fixture and mobile regression. Preserve existing dirty changes, slash/ice-shield assets, enemy death animations, loot, wave timing, saves and generators.
Acceptance before implementation: first normal swing starts on press; sustained PC/touch hold chains normal strikes and restarts after authored combo cooldown without charge/stamina cost; tap stops after one strike, release stops future repeats, dash cancels immediately, interrupted touch requires fresh press. Remove mobile CHARGE. Bounded short camera translation reacts to confirmed melee damage/player damage/death, keeps yaw/pitch and gameplay aim unchanged, clears on pause/control loss/snap and has exported intensity control. Enemy death adds one short world-anchored poof independent of enemy deletion, no false death on initialization/repeat health notifications, no loot/clear changes. Checks: disposable Godot/custom-user actual Player/CameraRig/Enemy scenes, sustained four-weapon input, touch integration, rendered shake amplitude/decay/aim and death lifecycle; relevant wave/impact regressions and diff check. Physical phones/Safari/natural campaign and independent review remain separate. Status: implementation in progress; runtime unverified.


### N130 final state — implemented and controlled-runtime verified
- [x] PC/touch press starts ordinary swing immediately; five weapons including starter blade repeat on sustained hold, stop on release and preserve end-of-combo cooldown. Tap does not buffer itself; dash cancels. Charge attacks and the dedicated touch charge button removed by explicit user instruction.
- [x] Damage-confirmed pixel contact spark/stronger finisher impulse, received-damage shake, one-shot enemy poof, stable gameplay aim and configurable/capped shake integrated using existing assets.
- [x] Godot4.7.2 Compatibility/ANGLE rendered feedback47/47, melee76/76 including actual OS pointer, mobile33/33; actual basement wave regression371 PASS and WAVE_FAILURES=0. Exported real mobile component Chromium/Edge emulation4/4 with17 mobile buttons and no page errors.
- [x] Contact sheets plus rendered death/mobile screenshots inspected; git diff --check passes (existing CRLF normalization warnings).
- [ ] Physical phone/Safari, natural full campaign feel/balance, complete-game Web export/performance and independent owner/reviewer acceptance remain unverified. Existing shutdown ObjectDB/resource warnings persist. No commit/push. Detailed evidence in validation.md and docs/validation/combat-feedback-2026-12-01/.


## N135–N137 shared gameplay follow-up (2026-12-01)
Garden merchant owns trading; bag no longer offers it. Tâm Bão now2s sustained nearby Lightning damage. Selected-element normal traits and Wind tempo apply through the same normal attack state for keyboard/mouse and existing held touch ATK; touch routing/layout unchanged. Native actual scene fixtures31/19/29 and melee76/economy62/farm68 pass. Physical touch/browser full-game behavior and natural balance remain separate acceptance. See main feature task/validation records; no independent sign-off.


## N138 — Reference-style control guide popup (2026-12-01)
Owner Bao. User requests an instruction popup matching attached visual reference. Add independent HUD canvas: dark translucent card, gold border/title, white labels/cyan instructions below health. Accurate PC InputMap/mobile instructions, non-modal input-transparent body, close and reopen buttons, session-only collapsed state, hidden during menus/dialogue/death. Responsive bounds avoid joystick and action circles. No save/input bindings, combat, map, generator or ownership changes. Actual HUD fixture and existing mobile regression plus rendered screenshot inspection required. Preserve all previous dirty changes/caches. Status in progress; physical phone/Safari and independent reviewer acceptance remain unverified.

### N138 final task state — implemented and controlled-runtime verified
- [x] Reference-style non-modal dark/gold control card under health; white/cyan rows, close button and question-mark reopen. Body ignores mouse/touch. Session-only collapse survives actual Player/HUD recreation; no save/settings mutation.
- [x] PC uses current InputMap bindings and refreshes remaps; mobile reads actual action labels, explains joystick and auto/manual aim plus held normal attack. Hidden during dialogue, pause/menus and death; responsive separate canvas avoids joystick/action circles in rendered landscape/portrait.
- [x] Godot4.7.2 Compatibility/ANGLE actual HUD fixture21/21 and existing actual mobile integration33/33 pass. Three screenshots inspected. Detailed conditions/limits in validation.md and docs/validation/control-guide-2026-12-01/.
- [ ] Physical phone/Safari, natural full-game usability and independent reviewer acceptance remain unverified. Existing vendor UID fallback, anchor and shutdown diagnostics persist. Prior dirty changes/caches preserved. No commit/push.


## N151 — Accessible combat and enemy pressure (2026-12-02)
User requests aggressive enemies/larger detection, red chest-style offscreen enemy arrows, nearest-enemy normal attacks, auto tap skills/manual held aim, eight-direction slashes and +50% melee. Bao combat/HUD; Duy integration under explicit current request and recorded N116/N117 authorization. No teammate/reviewer agreement inferred. Baseline git clean. Scope Player/WeaponAttack, EnemyCharacter instance tuning, DarkFairy, reusable indicator/HUD, guide, fixtures/docs. No map/generator/save changes.
Acceptance before implementation: normal attack picks closest live visible same-floor unoccluded enemy regardless of cursor/movement; continuous world angle supports eight compass headings; existing body art follows facing each strike; reacquire between strikes. Hit width/depth and offset1.5x after equipment/enchant. Tap skill auto aims within12m; hold>=0.3s retains pointer/manual aim. Enemy sight1.75x, movement1.1x, attack interval0.8x for detection mobs; DarkFairy18m/1.1s. Red arrows reuse chest geometry, clean up inactive/dead/hidden/other-floor targets; gold chest unchanged. Disposable/custom-user actual scenes: pursuit, diagonal expanded contacts, animation/strike lock, tap/hold, arrow lifecycle/render, melee/mobile/tactics regressions. Existing fox art has four body facings, no diagonal sprite drawings; slash/weapon/hit direction continuous. Physical device/natural campaign/independent review pending. Status in progress.

### N151 final state (2026-12-02)
- [x] Normal attack chooses nearest eligible enemy around Player and faces each new strike; mobile center hold auto targets, explicit attack-stick drag retains manual heading. Width/reach/offset1.5x, continuous slash/hit angle supports eight directions; existing body art has only four drawings.
- [x] Tap skill chooses nearby enemy, existing0.3s hold retains manual camera aim; skill body follows target. Real Player fixture64/64 rendered, including actual thrown weapon damage; existing touch fixture33/33 headless. Combat/tactics/range/wave regressions pass (main ledger).
- [ ] Physical touch/browser/full-game balance and independent review unverified. N152 opening-world boards read mobile action labels; no touch adapter/layout/InputMap changes. Optional guide collapses behind ?. Main task/validation and cumulative record carry evidence/limits.

## N153/N154 nearby information follow-up
- [x] Scene-local box derives touch action names; single no-leg box, full core guidance,5m reveal/6m hide. B1 rendered31/31.
- [ ] Physical phone/Safari and natural mobile readability remain unverified; touch adapter/layout unchanged. Main ledger records full evidence and source cache/ledger recovery notes.

N155 final override: concise context guide (<=6 lines), welcome near spawn/combat directly above dummy/exit; input labels retain existing mobile adapter. B1 rendered33/33, physical mobile readability remains unverified. No touch routing/layout change; main feature ledger carries details.

N156: shared normal hit width/reach/offset2.25x base (another50% current), bounded acquisition radius follows; touch routing/manual attack drag unchanged. Focused actual Player64/64 rendered and existing touch integration33/33 headless pass; physical mobile balance/readability unverified. Red markers0.5x; common room awareness details in main ledger. No independent owner acceptance.
