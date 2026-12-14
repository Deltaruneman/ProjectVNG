# Smaller damage numbers and Basement regular-mob -20% — 2026-12-14

User explicitly selected HP and damage -20% for ordinary Basement mobs and excluded
bosses. Popup font 19 -> 15; outline 4 -> 3. User authorization covers the bounded
Bao health/UI and Duy regular mob slice; room callbacks are Lam/Quan interface
compatibility only. No independent owner acceptance is recorded.

Only the seven current wave archetypes in basement_1/2/3 receive x0.8 max HP/ATK,
once at instance initialization. Catalog bosses, boss/mini_boss groups, dummies,
barrels and boss-specific summons are excluded. Ordinary skeleton reinforcements
use their normal mob profile. Other stages retain original scene values. No boss
resources/scripts, wave counts, attacks/AI timing, EXP, drops or save schema changed.

Max HP now accepts float values throughout the health signal boundary. This keeps
2 -> 1.6 HP exact (20 -> 16 displayed) rather than rounding away the reduction.
Player/boss numeric values and normalized saves remain unchanged. Night HP keeps
its existing original rounding before the 0.8 factor: 25 -> round(18.75)=19 ->15.2.
Returning to day never heals or reapplies the nerf. Bars track the fractional cap.

| Regular mob | Internal HP before -> after | Display HP before -> after | Internal ATK |
| --- | --- | --- | --- |
| skeleton_warrior.tscn | 10 -> 8 | 100 -> 80 | 1 -> 0.8 |
| skeleton_mage.tscn | 2 -> 1.6 | 20 -> 16 | 1 -> 0.8 |
| skeleton_grandwarrior.tscn | 10 -> 8 | 100 -> 80 | 1 -> 0.8 |
| skeleton_grandmage.tscn | 2 -> 1.6 | 20 -> 16 | 1 -> 0.8 |
| evil_wizard_1.tscn | 2 -> 1.6 | 20 -> 16 | 1 -> 0.8 |
| evil_wizard_2.tscn | 25 -> 20 | 250 -> 200 | 1 -> 0.8 |
| wizard_grandlunar.tscn | 25 -> 20 | 250 -> 200 | 1 -> 0.8 |

## Observed verification

Godot 4.7.2 Compatibility in a tiny private project, real BaseCharacter, FSM/state,
phase script, boss catalog, new profile, damage Label and enemy bar scripts. A small
EnemyCharacter adapter supplies fields required by the real phase script without
loading AI, art, bosses or maps. Source/probe hashes match 10/10.

162/162 PASS, exit 0; both import and run stderr empty. Covers all seven scenes in
three stages, repeat application, actual day/night transitions/no healing, five
outside stages, all seven boss catalog identities, both boss groups, dummy/barrel/
boss-specific summon exclusion, real fractional health setter/signals and damage
text, 15px/3px sizing, gold/red colors, and fractional/dynamic enemy bars. Both final
popup frames inspected for legibility. Original display multiplier/lifetime/motion,
pause, label cap and colors remain intact (only the two size literals changed).

Static inherited-scene census agrees with the fixture. All 11 wave-referenced
enemy scenes in the scanned Basement resources are classified as eligible or boss.
Seven boss scene files are byte-identical to HEAD; profile call precedes phase/health
initialization. Production max-HP signal consumers use float; source diff/whitespace
review passes. The pre-existing three mist/test UID sidecars are retained untouched.

This verifies stat/profile/health/UI behavior with a lightweight actor, not a full
Enemy AI/Stage._ready pipeline or natural Basement/boss playthrough. No physical
mobile/Web, sustained combat/performance, full campaign or independent owner review.
Prior fog trial resource problems are not used as acceptance for this task. No
source project/cache import, production save writes, generators, staging/commit/push.

## Source file inventory

- scripts/basement_mob_balance.gd: new instance-only stage/regular-scene/boss guard, 0.8 HP/ATK and raw phase baseline.
- scripts/enemy.gd: apply profile before initial health and deferred phase; float maximum callbacks.
- scripts/base_character.gd: float max HP and health signal for exact low-HP reductions.
- scripts/day_night_enemy.gd: round original phase HP then multiply; no double scaling or healing.
- ui/combat_damage_number.gd: font 19 to 15, outline 4 to 3 only.
- scenes/ui/enemy_health_bar.gd: fractional progress step and current max capacity refresh.
- scenes/player/player.gd: float base max and signal callbacks; same player stat/regen/equipment values.
- ui/player_hud.gd: float max in health event and refresh.
- scenes/objects/poison_potion.gd: float max callback only.
- levels/level_1/basement_practice_extras.gd: float max callback only.
- levels/objects/room/basement_room.gd: float current/max callback; defeat policy unchanged.
- levels/objects/room/room_wave_spawner.gd: float max callback only.
- levels/objects/door/clear_portal.gd: float max callback only.
- tests/basement_mob_balance_check.gd: 162 focused regular/boss/outside/phase/fractional health/actual popup checks.
- specs/001-integrate-basement-stage/tasks.md: scope and task disposition.
- specs/001-integrate-basement-stage/validation.md: actual checks and limits.
- docs/project-changes-2026-11-14.txt: required cumulative planning/file/status/integration record.

## Evidence file inventory

- enemy-adapter.gd.txt: lightweight EnemyCharacter adapter extending the real BaseCharacter; omits AI/art/maps.
- probe-paths.json: private minimal project and exact copied-source list.
- import-stdout.log: minimal class registration/import output.
- import-stderr.log: minimal class registration/import output.
- probe-import.log: minimal class registration/import output.
- balance-stdout.log: accepted rendered fixture stdout/stderr/native log or exit code.
- balance-stderr.log: accepted rendered fixture stdout/stderr/native log or exit code.
- balance-native.log: accepted rendered fixture stdout/stderr/native log or exit code.
- balance-exit.txt: accepted rendered fixture stdout/stderr/native log or exit code.
- balance-results.json: 162/162 result and seven before/after rows.
- smaller-enemy-hit.png: inspected actual 15px yellow/red popup frame over synthetic actor art.
- smaller-player-hit.png: inspected actual 15px yellow/red popup frame over synthetic actor art.
- roster-and-static-checks.json: loaded-text inherited stat census, wave coverage, boss resource parity and ready-order review.
- source-hashes.json: ten source/probe SHA-256 pairs.
- README.md: scope, stats, reproduction, inventories, checks and explicit limits.

## Reproduce

Prepare a minimal Godot project with only the ten source files in probe-paths.json
at the same resource paths. Copy enemy-adapter.gd.txt as tests/balance_actor.gd.
Use a custom private user directory containing ArcanaBasementBalance-. Register
classes via --headless --editor --import, then run --rendering-method gl_compatibility
--resolution 960x640 --script res://tests/basement_mob_balance_check.gd. No autoloads,
production saves, map/library generators or external art resources are needed.
