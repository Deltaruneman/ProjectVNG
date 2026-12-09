# N182 — NightBorne facing and blinking outline warnings

Direct user report: NightBorne direction reversed; boss warning hitboxes should be blinking outlines. Castle-only presentation scope, direct requested integration; no independent teammate/reviewer acceptance. Preserve incoming N179/N180/N181 and managed caches.

## NightBorne facing

N181 incorrectly used a shared left-native flip convention. NightBorne's head/forward weapon arc face right in original pixels; the resting sword trails left. castle_boss.gd now flips NightBorne for negative targetX, while Bringer keeps its existing opposite rule and pivot. Same locked attack direction/target and animation keys. Rendered baseline/final right-facing samples and actual right-swing arc inspected; new sprite arc points toward the Player. This supersedes N181's shared-facing assumption, not the unchanged combat contracts.

## Blinking warning outlines

boss_telegraph.gd builds hollow triangle strips with0.09m strokes: existing melee range/cone (half angle acos0.35), original2x5.5m dash lane,1.8m targeted cast/pillar rings. No interior fill/collision added. Slash/combo outline now follows the existing cone rather than depicting it with the former narrow filled rectangle. The initial magic cast ring marks the original target point; each actual pillar has its own matching ring. No target tracking or damage/range/cone/timing change.

Pulse period0.65game-seconds, about1.54Hz, alpha0.22..0.95 and moderate emission0.7..1.3. Bright/dim border stays readable without turning the whole area on/off. Only owning windup/pillar updates advance it; freeze/stun/pause hold pulse along with attack timing. Same parry/cancel/death/unload cleanup. Native mesh geometry was appropriate; no bitmap generation, asset recolor, slash/ice-shield or other boss changes.

## Verification

Godot4.7.2 native Compatibility/ANGLE, actual Castle/Player/camera/mesh, disposable project C:/Users/BaoHo/AppData/Local/Temp/ArcanaVisualTrial-8b43ebc038cc4c6597d86c6588e3e784, custom user directory ArcanaWaveN87CastleN181 and user://n181-fixture.json. Engine.time_scale2; logical480x270, existing native1920x1080 window. No production saves/source editor imports/cache hand edits. Controlled positioning and extended windup only inside presentation fixture to sample the pulse and inspect screenshots.

- baseline*:12/24 passing,12 failures,exit1. Same presentation fixture reproduces NightBorne left/right and right-attack mismatch, filled interiors, constant alpha and cast marker not at target. Exact pre-change production scripts saved as baseline-*.gd.txt. Baseline images/logs historical, not acceptance.
- presentation-first*:24/24,0fail,exit0. Both bosses' left/right conventions and visible committed attack frame; hollow triangle interior tests; actual physics-frame pulse; pause/freeze hold; cancellation cleanup; dash2x5.5footprint; target cast ring; actual pillar ring radius/pulse. Final face/attack/bright-dim/lane/cast/pillar captures inspected. Helper triangle tests use mesh faces in XZ; render inspection confirms hollow outlines.
- mechanics-final*:70/70,0fail,exit0. Existing actual animation damage/dodge/floor/parry/freeze/slow/burn/enrage, pillars/dash/combo/wall/LOS, death/cleanup and legacy boss flag/chest checks; one extra precondition verifies the dash sample is physically clear. Same real Player parry window and HurtArea source attribution as N181. Total94 passing native assertions in accepted runs.
- invariants.json: impact/spawn/attack/health/parry/cancel/death/etc functions byte-identical to pre-N182; boss and pillar physics loops differ only by owned pulse advancement. source/trial4/4 hashes equal. git diff --check passes, existing CRLF notices only.

History: mechanics-regression68/69,1displacement failure from the old fixed26-frame, furniture-adjacent dash fixture. Exact cause not independently isolated. Product movement/dash/hit code is unchanged (static invariant); fixture now uses a physically verified open lane and waits for actual dash phase rather than a fixed frame count. Final70/70 verifies committed movement and a separate actual wall-block case. This is fixture hardening, not a claimed product movement fix.

Known diagnostics: vendor BattleFX UID fallbacks, CheatMenu anchors and same-state debug notices persist. Presentation and baseline also report existing shutdown !is_inside_tree/get_global_transform from EnemyCharacter room body_exited cleanup after the completed checks; original shared enemy code untouched. All accepted runs retain ObjectDB/resource shutdown diagnostics; exact stderr kept. No final SCRIPT ERROR. These are not clean-shutdown or independent-acceptance claims.

No full campaign, balance/performance/all terrain, physical phones/touch/Web/Safari/export or independent review. No map/mesh-library generator, source cache hand edit/discard, publication, commit/push. Tracked UID cache has editor-managed incoming changes; SHA recorded only, preserved. Manifest identifies every included path/purpose, separate from N179-N181 incoming files.
