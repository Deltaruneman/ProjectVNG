# Castle banquet and +20% HP/ATK — 2026-12-14

The user's correction explicitly includes bosses. The request authorizes this
bounded Lam/Quan map and Duy enemy slice; no teammate sign-off is claimed.

Four existing Castle elites (two warriors/two mages) are authored beside the F1
banquet tables. They exist visibly at scene load, without a wave provider, reveal
animation or wave UI. The new room opts into existing room pursuit on entry; it
has no gates or new progression requirements. Its defeat/clear keys use the
existing static-room persistence path. Existing upstairs/B2 waves are untouched.

All EnemyCharacter instances under castle.tscn, castle_b2.tscn and
castle_summit.tscn receive HP/ATK x1.2 once, including bosses and summons. Original
phase HP rounds before the factor; transitions neither heal nor stack it. Chronos
percent strikes use the same factor because they bypass attack_damage. Existing
damage patterns, cooldowns, drops, player values and other stages retain their
rules. The four additional ordinary enemies each retain their default 1 EXP;
clearing this optional group adds 4 EXP. Existing reward grants are unchanged.

## Executed verification

Godot 4.7.2 PC Compatibility, ANGLE AMD Radeon 780M. Reused a disposable full-resource
project at `C:/Users/BaoHo/AppData/Local/Temp/ArcanaVisualTrial-ffedc74a31874c58a2439992426461b3`.
Its custom user directory is `ArcanaVisualTrial-CastleBanquet-20261214`; fixture save
is `castle-banquet-fixture.json`. Production editor/saves/cache were not used for
test writes. Source/trial SHA-256 matches all eight included code/scene files.

- Rendered center arrival at (87, 1.04, 31): **126/126**, exit 0.
- Rendered entrance arrival at (87, 1.04, 20): **126/126**, exit 0. This is the
  current fixture. The previous run differs only in that one player position.
- Previous minimal Basement balance/phase/health/UI regression: **162/162**, exit
  0, with the new phase/profile scripts and original lightweight actor adapter.
- `git diff --check`: pass, existing CRLF normalization notices only.

Actual Castle checks cover all four authored actors before entry, full scale and
visibility, collider clearance from tables/floor, native Area3D activation, all
four acquiring a stationary player despite the ordinary two-mob cap, native attack
animations, actual hits reaching Player.HurtArea, release on room/floor exit, same
instance IDs, partial defeat then scene reload (three survivors), full clear then
reload (zero enemies), and unchanged unstarted upstairs wave providers.

Loaded real resources for 12 regular/boss/summon identities cover all three Castle
stage guards and repeat application. Actual Enemy ready/phase checks establish
warriors 30 -> 36 HP, mages 2 -> 2.4, ATK 2 -> 2.4, both F1/F2 Castle bosses
150 -> 180 HP and Chronos 180 -> 216. Lunar night HP is round(45 x .75) x 1.2 =
40.8; returning to day gives 54 without healing. Five other stages reject the
Castle profile. The real Chronos strike emits 24% max-player-HP damage for a
previously 20% strike. Player invulnerability keeps the fixture stationary; this
measures emitted damage, not survival difficulty. Native banquet contacts include
2.4 damage and the unchanged heavy-attack factor yields 4.8.

Both retained screenshots were inspected. They are from the final entrance test,
showing the actual Castle renderer before entry and during combat, with no wave
announcement. No source geometry/gate edits or generators were required.

## Known errors and limits

The full-resource headless diagnostic was **125/126**, exit 1: MageSouth did not
produce an attack animation with the headless camera/viewport. The two rendered
PC cases both exercised that mage's native attack successfully. Do not present
the headless diagnostic as a clean pass or claim all camera sizes are verified.

Rendered runs have zero SCRIPT ERROR lines and zero failed assertions, but emit
shutdown texture/font RID leaks, 4 resources still in use, ObjectDB/CanvasItem
leak warnings, vendor UID fallbacks and a Cheat Menu anchor warning. These leaks
are not repaired or proven baseline-equivalent by this task. Import exits 0 but
reports a missing vendor floor_tile_small.mtl and two leaked ObjectDB instances.
An earlier attempt using an older disposable project failed on missing current
HUD/VFX/script assets; it was abandoned and is not acceptance evidence.

Player placement is controlled, physics is disabled for the stationary hero,
invulnerability is enabled, unrelated Castle bosses are disabled, and Engine time
scale is 3. Persistence checks reload the scene with the saved flag dictionary;
they do not independently reload the JSON from disk or exercise Continue UI.
No natural full campaign, all B2/Summit boss fights, physical mobile/Web, sustained
performance or independent owner agreement is claimed.

## Included source and record files

- `levels/level_1/castle.tscn`: four authored enemies and local static-room bounds.
- `levels/objects/room/basement_room.gd`: default-off preplaced pursuit export.
- `scripts/enemy.gd`: apply Castle stats before initial health; opt-in local pursuit.
- `scripts/castle_mob_balance.gd`: once-only stage-local HP/ATK, baseline and factor.
- `scripts/day_night_enemy.gd`: unscaled phase baseline and post-round Castle factor.
- `scenes/enemies/chronos/chronos.gd`: scale native percent-based strike damage.
- `tests/castle_banquet_balance_check.gd` and `.tscn`: isolated actual-map fixture.
- `specs/001-integrate-basement-stage/tasks.md` and `validation.md`: status/evidence.
- `docs/project-changes-2026-11-14.txt`: cumulative scope, inventory and results.
- This README: reproducibility, effects, known errors and verification boundary.

## Evidence inventory and reproduction

- `castle-import-console.log`: disposable import output, including noted warnings/error.
- `castle-banquet-headless-console.log`: failed camera diagnostic (125/126).
- `castle-banquet-rendered-stdout.log` and `castle-banquet-rendered-stderr.log`:
  center test (126/126), including shutdown diagnostics.
- `castle-banquet-arrival-stdout.log` and `castle-banquet-arrival-stderr.log`:
  final entrance test (126/126), including shutdown diagnostics.
- `basement-regression.log`: focused Basement 162/162 regression.
- `banquet-before-entry.png` and `banquet-combat.png`: inspected final PC frames.
- `source-hashes.json`: eight source/trial SHA-256 pairs.
- `results.json`: exact trial, user directory, result and exit-code summary.

Use a disposable full project with current resources and a separate custom user
directory containing `ArcanaVisualTrial-CastleBanquet-`. Copy the eight source
files listed in source-hashes.json to the same resource paths. Register classes
in that copy only. Run Godot `--rendering-method gl_compatibility --resolution
1280x720 res://tests/castle_banquet_balance_check.tscn`. The fixture refuses the
production user directory. No staging, commit, push or deployment was performed.
