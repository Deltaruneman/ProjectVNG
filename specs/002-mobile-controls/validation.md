# Mobile Controls Validation

## Baseline before implementation

- Project: existing Godot game, viewport 480×270 with canvas-items stretch and expand aspect.
- Active tracked feature folder before this task: `specs/001-integrate-basement-stage/`; its validation ledger remains separate and untouched.
- Git status: the only pre-existing untracked path observed was the user-supplied `assets/vendor/Joystick Pack/` directory. It contains five background PNG variants and five handle PNG variants in Big/Medium/Small sizes. Preserve it without edits.
- Relevant existing controls: `left/right/up/down`, `attack`, `jump`, `carry`, `skill`, `active_skill_1..4`, `weapon_throw`, `dash`, `parry`, `ultimate`, `quick_item`, `interact`, `inventory`, `skill_tree`, and `ui_cancel`.
- Desktop movement is read through `Input.get_vector`; player actions use the existing InputMap and input event press/release handlers. Main gameplay HUD is `ui/hud.tscn`.
- Skill targeting reads the fixed camera's screen-space aim pointer, so mobile targeting needs a small camera API addition while keeping framing and camera controls fixed.
- Ownership: Bao directly requested the player-input work and owns player movement/combat/skills. No map/enemy/save/shared InputMap edits are planned.

## Acceptance checks

| Check | Status | Evidence |
|---|---|---|
| Existing action names preserved | PASSED (static review) | Mobile button declarations use existing InputMap actions; no `project.godot` remaps were added. |
| Desktop behavior preserved | NOT RUN | No desktop runtime regression was run. |
| Touch-only joystick and responsive control layout | IMPLEMENTED; NOT RUN | Source mounts touch controls in the HUD and hides them unless mobile/touchscreen is available. Runtime visibility/layout not observed. |
| Touch aim while holding an action, excluding control-button taps | IMPLEMENTED; NOT RUN | Source routes a second right-side touch to the existing `CameraRig` aim point and ignores joystick/button regions. Runtime targeting not observed. |
| Multitouch and action release/cancel cleanup | IMPLEMENTED; NOT RUN | TouchScreenButton forwards press/release actions; joystick clears on release. Multitouch/release behavior not observed. |
| In-game menu/pause touch interaction | IMPLEMENTED; NOT RUN | Mobile buttons call existing inventory/skill-tree actions; PauseMenu now accepts `ui_cancel`. Touch interaction not observed. |
| Godot mobile/touch runtime playthrough | NOT RUN | Not run in this task; runtime verification was not requested |
| Desktop regression playthrough | NOT RUN | Not run in this task; runtime verification was not requested |

Static source findings do not count as runtime verification. `git diff --check` passed after the implementation edits. No reviewer agreement is inferred.

## Working-tree note

The user-provided `assets/vendor/Joystick Pack/` was already untracked at baseline and was left unchanged. After source edits, tracked `.godot/uid_cache.bin` appeared modified even though this task did not edit that file or run Godot. It was preserved for review and was not reverted or hand-edited.

A separate N65 Skill Tree task/validation append and edits to `ui/skill_tree_layout.gd`, `ui/skill_tree_graph.gd`, and `ui/skill_tree_node.gd` appeared in the shared worktree during this work. Those files were not edited by this task and were preserved as unrelated changes.
