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

## N173 — Mobile joystick movement and matching Arcana control art (2026-12-03)
Owner Bao; direct user request and clarification: joystick itself responds but Player does not move. Scope mobile input/Player adapter and new decoration assets matching existing dark-plum stone, antique-gold, amethyst Arcana menu artwork. Preserve all incoming dirty map/enemy/dialogue/weapon/cache and cumulative-record work. No independent reviewer approval claimed.
Acceptance recorded before implementation: touch-only joystick changes actual Player position from idle/run in all cardinal directions without keyboard or attack; release/cancel/menu/focus interruption stops movement; simultaneous action remains usable; desktop input preserved. New transparent joystick base/handle and normal/pressed button artwork share the existing menu style, keep labels live and retain current action meanings/hit sizes. Checks: reproduce touch-only native actual Player behavior first, then focused regression, rendered screenshot inspection and exported-component browser checks when available. Physical phone/Safari/full-game Web acceptance remains separate.
Planned files: ui/mobile_controls.gd and scenes/player/player.gd only where diagnosis requires; tests/mobile_mentor_check.gd and tests/mobile_web_smoke.cjs for meaningful regression/evidence isolation; assets/ui/mobile_arcana_v1/* and docs/art/mobile-controls-2026-12-03/* for original generated art, prompts/preparation provenance; specs/002-mobile-controls/tasks.md and validation.md; this cumulative record; docs/validation/mobile-controls-2026-12-03/* for exact checks/evidence. Shared boundary: Bao-owned HUD/input/Player only; no map/enemy/autoload/InputMap/schema/generator edits. Status: diagnosis and asset generation in progress; no fix/runtime acceptance claimed.

### N173 scope extension — mobile HUD parity (2026-12-03)
User additionally requests adapting PC HUD appropriately to mobile, including skill images inside cast buttons and backpack/skill-tree icons. Bao-owned ui/player_hud.gd joins the scope. Reuse its computed skill/item textures and cooldowns via a narrow read-only presentation API; touch buttons mirror selected form/equipment/ultimate/counts/SP, while duplicate PC skill/menu/quick-item strip is hidden only on mobile. Preserve health/rage/EXP/status information and desktop behavior. Acceptance: actual skill textures/cooldowns follow equipment/form/progression, live bag/book icons are input-transparent, touch menu/actions still work and portrait/landscape remain usable. No teammate sign-off implied.

### N173 final user direction — simplify mobile controls
User requests a more minimal HUD retaining core actions. Primary controls: joystick, attack, jump, dash, first skill and interact; bag/book/pause plus one + toggle. Locked extra skill slots remain hidden until learned; selected ultimate appears when available. Parry, generic spell, separate throw, carry and quick item remain accessible under +. This supersedes displaying all17 actions at once, without deleting gameplay handlers or PC bindings. Existing current touch tests are updated to open + before testing carry. Native/browser regression and final screenshot inspection still required; no claim that the reported physical-device issue is fixed.

### N173 reproduced root cause and fix boundary
Live itch.io Android-Chromium touch after closing BOTH possession and practice dialogue reproduced: joystick handle drags, Player remains at spawn; live screenshots/log/URL retained. Packed Player movement adapter token inspection matches current source around lines924–930, so an outdated adapter is not established. Static cause: levels/stage.gd _ready mounts a fallback root Hud although Player already owns Hud. Both create mobile_controls group entries; reverse input order lets root HUD consume touch while Player reads the first Player/Hud entry. Native controlled before-fix reproduction confirms groups=2, first vector=(0,0), body displacement=(0,0,0), one expected failing movement assertion.
Fix stays within Bao-owned UI: PlayerHUD disposes a redundant fallback when the active Player already has its HUD; MobileControls child-ready guard prevents that fallback from joining the input group or capturing touches before deletion. No Stage/map/story/Player gameplay script changes required. Add duplicate-HUD regression before four-direction actual-body movement checks. Final rendered/native/Web verification still pending for this fix. Prior baseline actual-Player fixture/Web5/5 did not include the duplicate Stage fallback, and must not be cited as bug-fix proof.

N173 shared UI integration follow-up: final campaign screenshot exposed day/night icon falling back onto HP after redundant Stage/Hud removal. scripts/world_cycle_stage.gd has two UI-only lookups of Stage/Hud; resolve canonical Player/Hud first, retain legacy root fallback. No clock, lighting, map or encounter behavior changes. Update the six existing UI fixtures that addressed the redundant root HUD to Player/Hud. Verification: existing day/night indicator rendered regression including viewport/HP/help bounds, plus campaign screenshot. This is the Bao HUD integration boundary; no independent Lam/reviewer agreement or world-cycle design change claimed.


### N173 final task state
[x] Reproduced live and controlled duplicate-HUD failure; canonical HUD guards implemented.
[x] Minimal matching art/icons/+; learned skills/cooldowns; larger portrait controls; canonical day/night UI integration.
[x] Native51/51, exported real Player/fallback5/5 and full B1 Web body movement/release PASS; indicator49/49 plus final layout visual check.
[ ] Physical device/Safari/full campaign/performance and independent review remain unverified. Local ZIP ready only after final export/hash; no upload/commit/push. Detailed evidence ledger/README applies.

Final local ZIP90361101bytes; release startup/telemetry-absence PASS;7/7 source/trial hashes equal. See N173 README, final manifest and cumulative final delivery record.

## N176 — Off-center touch must retain normal auto aim (2026-12-03)
Owner Bao; direct current user report: normal attack does not auto aim on mobile Web. Preserve incoming dirty work. Static cause: touch-down immediately computes manual heading from the button center; any press beyond 30% radius bypasses target selection before an intentional drag. Scope mobile_controls.gd touch origin/drag/reset, focused actual Player native/Web regression, this task/validation/cumulative evidence. AC before implementation: tapping/holding anywhere inside ATK selects the nearest eligible target, small finger jitter retains auto mode, deliberate drag relative to touch-down retains manual heading, return to touch origin restores auto, release/cancel/interruption clears origin and heading, simultaneous movement and desktop unchanged. Verify baseline failure then native actual Player and exported Web browser touch at off-center positions; physical phones/Safari separate. No independent review or publication claimed. Status investigating.
### N176 final task state
[x] Off-center ATK press/hold uses auto aim; small jitter retained; manual drag uses touch origin and return restores auto; release/cancel clears origin.
[x] Baseline54/91 with37new expected failures; final actual touch-held native91/91,0fail. Actual exported Player/HUD/weapon browser5/5 profiles PASS;8off-center attack landings per mobile profile each damage target, two-touch movement/manual/auto/cancel covered.
[ ] Physical phones/Safari and natural campaign remain separate. Exact evidence docs/validation/mobile-auto-aim-2026-12-03/. No publication or independent sign-off.

## N210 mentor controls (2026-12-04; before implementation)
Two equipped actives+one ultimate Z/X/C; remove jump/skill3/skill4 touch controls and tutorial dependency. Preserve joystick/attack/manual aim/multitouch/cooldown contracts. Native Player/touch/responsive checks planned; physical phone/Safari/full Web export unverified. Main001 N210-N214 records scope/AC. No independent review claimed.


### N210 final touch/shared gameplay verification
[x] Two actives+ultimate matching Z/X/C; jump/skill3/skill4 and duplicate generic spell touch button removed. Book equips/switches owned spells; canonical HUD supplies icons/cooldowns. Preserved joystick/held ATK/manual drag/cancel/pause/focus/multitouch behavior. Native actual-touch lane91/91; shared focused57, practice67+edges8, waves512, boss129 and Castle traversal6 all pass. No physical phone/Safari/Web export/performance or independent owner/mentor acceptance inferred. Exact source/trial hashes, diagnostics and870total selected assertions in main001 and docs/validation/mentor-improvements. Retained known shutdown diagnostics; no source caches/production data/export/commit/push.

## N218–N220 menu/dialogue follow-up — 2026-12-05
Three reward cards stack vertically in portrait and remain native buttons; explicit confirm/occupied-slot replacement and close/defer are retained. Flying-book tutorial conversations reuse the existing boss/NPC Dialogic layout and manual advance, not a separate touch input router. Existing joystick/held attack/touch spell controls are unchanged by these groups. Native resized viewport/pointer and shared tutorial dialogue checked in main001; physical touch devices, Safari/Web export/performance remain unverified for this follow-up. No new mobile-specific acceptance or owner sign-off claimed.

## Mobile MOBA button layout — 2026-12-10 (before implementation)
Owner Bao; direct user request to optimize mobile buttons, move bag/skill-tree and utility buttons to bottom center, and arrange combat skills like a MOBA. Baseline Git clean. Scope: ui/mobile_controls.gd, focused existing mobile fixture and mobile task/validation/cumulative records; no teammate systems or shared gameplay API edits. No independent reviewer approval claimed.
AC: centered bottom utility dock (pause, bag, book, quick item, expand); large lower-right ATK with two active skills and ultimate on a surrounding arc; dash within right-thumb reach; secondary throw/parry/carry available via expand. Portrait/landscape keep all hit circles separated, in bounds and clear of joystick, including expanded state. Preserve actual icons/cooldowns, locked-skill visibility, held ATK/manual drag, multitouch, cleanup, menu/pause and desktop behavior.
Checks: disposable project/private save; real Player/touch regression plus rendered landscape/portrait/square geometry, utility taps, resize cleanup and screenshot inspection; git diff --check. Physical phone/Safari/full-game Web/performance and aesthetic acceptance remain separate. Status: implementation pending.

### Context buttons — user refinement before implementation
User requires MANG/DUNG hidden during ordinary play and shown only when usable. This supersedes carrying being a secondary/expand-only control: expanding must not force either context button to appear. Keep carry visible during the existing held-object/charged-throw state; detect pickup using Player's actual grab area and eligible states. DUNG follows existing enabled InteractiveArea3D handlers, landed recoverable weapons, farm action hints, and automatic-stair cancel. UI-only weak-reference source index reads current gameplay conditions, including dynamically spawned/freed interaction areas; no map/enemy/player implementation changes or owner-boundary expansion.
AC/checks add: no context targets => both hidden even expanded; enter/exit/disable/free actual area => DUNG follows availability and routes native interaction; real grabbable => MANG appears without expanding, actual pickup/held throw/pause/release lifecycle retained; remove target => hidden; real farm empty/growing/ready plot and merchant hints; thrown weapon and stair-cancel eligibility. Native full regression and final rendered evidence required. Initial layout run128/128 preceded this refinement and is historical.

### Mobile MOBA/context final state — implemented and controlled-runtime verified 2026-12-10
[x] Centered bottom utility dock and right-thumb ATK/skill arc; larger ATK/two actives/ultimate; portrait dock band, always-reachable quick item, secondary combat via expand.
[x] MANG/DUNG hidden without valid context even expanded. Actual grab/held throw, enabled interaction areas, current farm actionable hints, recoverable weapons and stair cancel drive visibility. No map/enemy/player gameplay implementation edits.
[x] Exact final disposable native Godot4.7.2 Compatibility/ANGLE Player/HUD/touch fixture152/152, five-size expanded geometry and actual bag/book/pause/carry/throw/area/farm/weapon/stair behavior. Final screenshots inspected. Seven runtime hashes match; fixture differs only in private-user guard. git diff --check completed before documentation finalization; final scoped check recorded in evidence.
[ ] Physical devices/Safari/Web, safe areas/natural campaign/full export/performance and independent reviewer acceptance unverified. Existing warnings/shutdown diagnostics retained. Farm visibility reads current F: actionable-prompt contract. No commit/push; detailed historical failures/timing corrections and evidence inventory in docs/validation/mobile-moba-2026-12-10/.


## B1 Tutorial pass A (2026-12-11)
- [x] Highlight the real lesson action and expose Parry with the extended group closed during PARRY. Restore ordinary layout at the next step, on Skip, and outside practice.
- [x] Validate the live Parry and DÙNG hit areas in an emulated Android Chromium Web session and resize the existing embedded canvas. Physical device review remains open.

## Compact B1 Tutorial brief (2026-12-11)
- [x] Pin the brief to the screen edge and preserve current touch-action highlighting. Full Skip moves to Pause.
- [x] Check Android-style touch emulation in landscape and portrait. Physical device review remains open.

## Test-Fix-1 Guide and spotlight (2026-12-11)
- [x] Compact embedded Guide, separate melee count and single-line feedback.
- [x] Move the Book spotlight Skip away from the fullscreen corner.
- [ ] Physical iPhone/Safari verification remains open.

## Test-Fix-2 Guide and Inventory (2026-12-11)

- [x] Center the shared Guide and fit both existing Skip captions without moving or reskinning their controls. Use the existing highlighted TÚI action for the new lesson.
- [x] Verify both embedded orientations, both Skip captions and a real touch on the Inventory HUD control in Chromium emulation.
- [ ] Check iPhone/Safari layout and reported reloads on a physical device.

## Test-Fix-3 Trial Skip and Book reset (2026-12-11)

- [x] Center the existing trial Skip caption and use current HUD art and Noto Sans for the skill reset prompt.
- [x] Validate both embedded Chromium orientations and tap Quay lại, Hoàn điểm and trial/whole Tutorial Skip in the isolated fixture.
- [ ] Verify layout and reload behavior on a physical iPhone separately.

## Test-Fix-4 Mobile HUD controls (2026-12-11)

- [x] Keep objective edges aligned with HP and avoid the joystick, attack hit area and existing utility buttons when resizing.
- [x] Check touch expansion and settings entry/exit on an embedded Chromium mobile viewport.
- [ ] Physical iPhone/Safari verification remains separate.

## Mobile Web optimization review — 2026-12-13 (before implementation)
Direct user request: review/optimize the game against the attached recommendations and investigate combat stutter. Attachment claims are hypotheses, not measured results or independent instructions. Baseline build3 git status clean. Constitution and active001/002 task/validation read. Owner Bao for player VFX/settings; shared boundary limited to GameSettings display defaults, loading-only render warmup and Web packaging. No Lam/Quan map/material/texture edits, Duy AI/boss edits, generators or inferred teammate acceptance.
Scope: scripts/autoload/game_settings.gd mobile-specific default render_scale0.5 using mobile/web_android/web_ios (preserve explicitly saved preferences and PC1.0, keep full-resolution2D); ui/combat_warmup.gd draw the previously omitted melee/ultimate custom shaders plus stripped visual copies of slash/shield and ember under isolated loading viewport, never audio/damage/game actors; export_presets.cfg restore output/* and add art_work/* exclusions after zero runtime-reference audit, retaining dynamic resources/all_resources; tests/web_performance_check.gd meaningful actual-loading/settings coverage; active001/002 task+validation, docs/validation/mobile-web-optimization-2026-12-13 evidence and cumulative ledger.
AC/checks before code: fresh mobile defaults0.5, PC1.0 and saved render scale preserved; existing scene transitions keep all warmup draws paused/covered and progress count exact, temporary visuals freed, reentry skips warmup, no runtime script/shader errors. Rendered disposable Godot4.7.2 Compatibility fixture and Web release/browser checks where available, private saves/settings only; inspect actual pack contents/size. Static audit estimates full atlas bytes and 3D texture import modes. Reduced3D pixel count is not a4x total-GPU/FPS guarantee. Do not blindly downscale sprite sheets (atlas coordinates depend on source dimensions), drop core first-use warmup, switch exported_scenes without dynamic-resource allowlist, or change foreign-owned map materials. Physical phones/Safari/sustained combat frame-time/independent review pending. Status implementation pending.
Mobile Web diagnosis refinement before final verification: current WeaponAttack._start_combo (scenes/player/states/weapon_attack.gd around202) loads melee/sword-slash, but prior curated warmup included only spear-sweep. Add actual sword-slash atlas to curated warmup and use it for melee custom shader draw; total36sheets+17sounds+7shader steps=60. Same actual-loading fixture automatically verifies added cache identity/coverage. Static also finds LIGHT_IMPACT_HOLD0.045 and HEAVY_IMPACT_HOLD0.065, with the attack update deliberately holding pose after damage; this is player-local impact feedback, not global SceneTree freeze or evidence of dropped render frames. Preserve intentional combat timing and flag repeated hit-stop sensation separately from first-use shader/upload stalls. No gameplay timing/AI/map changes. Earlier71/72assertion results are intermediate; final source must be rechecked.
Final Web packaging refinement before edit: production export revealed scenes/dev_preview/basement_1_char_test.tscn inherits removed basement_full.tscn; this is unused development preview content, not active NEW_GAME_STAGE. Read-only runtime reference search found only references internal to scenes/dev_preview (none from runtime scenes/scripts/UI/levels/assets/dialog/config outside that folder). Add Web-only scenes/dev_preview/* exclusion, preserving all preview sources, active map/Player assets and all other platforms. This avoids exporting obsolete preview dependency and duplicate experimental sheets. Pack baseline retains original filters, so final reduction includes output/art_work/dev_preview pruning. Scope stays packaging, no map/AI edits or owner acceptance. Reaudit final pack and recheck clean-context mobile title startup; previously final73/73 actual-Stage browser fixture verifies unchanged runtime source, and final10/10 source/trial hashes must still match. Existing FIRST_STAGE/basement_b3 legacy references remain unrelated unverified routing; no campaign-fix claim.
### Mobile Web optimization final state — 2026-12-13
[x] Implemented Bao/shared loading/display scope: fresh mobile/web_android/web_ios render scale0.5, PC1.0, saved preference retained and full-resolution2D unchanged; warm actual missing sword-slash atlas and3custom shaders/4visual scene types under loading (60total steps), stripping vendor audio/scripts/game actors. Common textures/audio remain cached; final36-sheet RGBA estimate85756160bytes(81.78MiB), not a measured VRAM reduction.
[x] Web-only output/art_work/dev_preview exclusions; no runtime external preview references found, source art/maps/AI/materials and other export platforms untouched. Same-runtime-source local pack171759228 ->159170396bytes, reduction12588832bytes(7.33%); final excluded-folder inventory0, required probes6/6, export and both audits exit0, fresh final title startup PASS.
[x] Final isolated rendered Godot4.7.2 ANGLE73/73; actual Stage/Player/HUD Web release Edge159 Android emulation390x844 also73/73, errors[], runner exit0. All60warmup steps paused/covered, correct applied mobile0.5 and PC1.0, saved0.75override retained, cache reuse/cleanup/reentry/title/error recovery verified.10/10source/trial hashes and normalized production preset match. Native OS exit not separately captured. Browser fixture precedes final unused-preview filter only; unchanged runtime hashes/final production audit/startup recorded.
[x] Static diagnosis: normal attack used sword-slash absent from oldwarmup; source deliberately holds pose/movement45ms ordinary/65ms finisher after hits. No timing tuning; distinguish intentional feedback from actual dropped frames.22uncompressed MegaKit textures (entire-library RGBA estimate310MiB, not live memory) and2warmup sheets>2000px justify further asset work; blind Import Size Limit would invalidate pixel atlas rectangles/pivots.
[ ] Physical Android/iPhone/Safari, cold/warm sustained combat frame-time, actual VRAM/RAM, natural campaign/legacy basement routing and independent owner/reviewer acceptance remain unverified. Texture/material changes with Lam/Quan and atlas/cache-budget work deferred; no invented sign-off or guaranteed4xFPS/memory-saving claim.
Known diagnostics retained: vendor UID/anchor/duplicate snapshot UID warnings; native/browser shutdown GL/font/texture/RID/ObjectDB/retained-resource diagnostics. Earlier obsolete dev-preview inheritance export error absent after final preview exclusion. Legacy FIRST_STAGE/basement_b3 references unchanged; no unrelated map fix. Earlier setup import/template failures and71/72results retained as historical; final selected runtime no Script/Parse/Compile/Shader Error. No production save/settings/cache hand edit/discard, generator, staging/commit/push or publication. Full file inventory/purposes and conditions: docs/validation/mobile-web-optimization-2026-12-13/manifest.json and README.md. Final whitespace check follows final docs.

## 2026-12-22 | Player control follow-up
- Bao input scope under the gameplay request. Preserve touch auto and manual drag, scale melee drift with joystick strength and keep dash priority. Test Player with mobile controls at 20% and full strength plus touch cancellation on a private Godot copy. No mobile layout or detection change. Independent physical device review pending.


- [x] Analog melee, drag and release verified on Windows via injected touches. See validation.md for the 2026-12-22 results. Phone and Web playtests pending.


### 2026-12-22 | UI clarity
- [x] Bao HUD and menu layout under the UI review request. Implemented and checked in simulation, see validation.md. Check touch simulation at 844x390 and 540x960 for area label, progression, book and title layout. Preserve input mapping and device detection. No physical device or independent approval assumed.

### 2026-12-30 | Test-Fix-17-Mobile
- [x] Bảo · HUD và thao tác theo hình 1, 3–10, 14. Nhận diện theo nền tảng có sẵn, tách hướng dẫn chạm, giữ phím PC. Di chuyển theo điểm chạm, tách Thủ khỏi vùng hướng dẫn, hỗ trợ Thần lực đang trang bị. Kiểm thẻ thương nhân, Cổ Thư, thanh boss và menu trên bản sao có mô phỏng chạm.
- [x] Lâm/Quân · tích hợp hướng dẫn hồi máu, hai sàn ẩn, HUD và ánh sáng leo tháp ở hình 2, 11–13. Giữ nguồn HP, AI, cờ nhận thưởng và InputMap. Xem validation.md và nhật ký dự án cho phạm vi kiểm.
- [ ] Chưa thử Android/iOS thật hay bản xuất Web, chưa có review riêng của các chủ sở hữu.

### 2026-12-31 | Combat Game Feel
- [x] Bảo · Yêu cầu của tác giả bao gồm phản hồi trên mobile. Kiểm biểu tượng khi nhấn/nhả, tích lực, hồi chiêu và giới hạn rung thiết bị. Giữ vùng chạm, InputMap, ngắm và HUD, kiểm mô phỏng tách biệt thiết bị thật. Chưa có duyệt riêng.

- [x] Hoàn thành phần mã, kiểm 9/9 ở bản mô phỏng, xem validation.md. Android có quyền vibrate, cài đặt rung thiết bị mặc định tắt.
- [ ] Cần thử rung và phản hồi tay trên thiết bị thực, Web và xem lại bởi Bảo.
