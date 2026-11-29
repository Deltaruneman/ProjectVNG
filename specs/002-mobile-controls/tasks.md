# Mobile Controls Task

**Status:** Source implementation complete; mobile runtime verification pending.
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
