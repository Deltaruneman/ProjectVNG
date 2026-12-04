# N183 — Castle B2 and open stair climb

Direct user request, 2026-12-03. User chose F automatic ascent (~30 active game seconds), then explicitly requested removing inter-floor visibility cover so players can enjoy the climb. Lam/Quan map scope; existing Duy enemies/configuration and Bao optional Player stairs interface are user-authorized integration. No independent named reviewer agreement is claimed.

## Implementation and integration

Castle's existing castle_to_next door retains its castle_f2_cleared lock and now reaches castle_b2_entry. B2 has a safe contact/F checkpoint, five finite two-wave chambers (Hall, Armory, Archives, Observatory, Sanctum), a branching loop with native physical cover, and four concealed side vaults. Native room gates, enemy awareness/navigation, Arcana rewards, unique chest IDs and existing persistence are reused. Clear all five rooms to open the north tower.

The tower has six physical sloped flights with 288 visible stone treads and actual flat landings. Flights extend northward with10m separating each turn, rather than stacking surfaces over the player. Every flight stays visible at every height. Camera-facing balustrade visuals are open; player-only safety collision remains. No height-based visibility toggle remains. The fixed native action camera follows actual Player movement.

F starts/resumes the physical route; F or movement cancels. Pause freezes the route. Player.start_automatic_stairs gains an optional third duration argument; omitted/zero preserves its previous movement-speed-based behavior. A transient speed override resets on stop, without changing saved progression or normal movement stats. Summit arrival uses castle_summit.tscn, an arrival/return scaffold only. Its return door lands on the B2 top platform and permits descent. Summit final content remains deferred to the user's later description.

No shared enemy AI, global checkpoint policy, save schema, old Castle floors/bosses/IDs, Basement scenes, camera code, mesh libraries, slash/ice-shield or source generators were changed for N183. New layout is deterministic scene authoring code, with native resources. Source editor-managed caches were preserved without hand edits/discard. Production saves are untouched. No publication/export/commit/push.

## Validation conditions

Godot4.7.2 Compatibility/ANGLE native rendered runs in the disposable project recorded in setup.json, isolated custom user-dir ArcanaWaveN87CastleN183. Native input events, actual Player physics, gates, enemy HurtArea damage, native saves and animated transitions are exercised. Stair fixture seeds already-cleared room flags to isolate timing; room fixture separately clears actual waves using controlled lethal hits. Fixtures use invincibility/teleport placement to set up individual checks, and the room fixture uses3x simulation. Stair timing runs at normal1x. These are controlled integration tests, not a natural full-campaign playthrough or balance acceptance.

Final results will be appended after final source-matched runs. Earlier logs remain historical evidence and are not acceptance.

## Failure history and fixes

- stairs-first: real physical blockage at the first landing after4.54s. Landing floor extended backward over an ascending ramp. Fixed by ending/starting ramps at landing edges and routing across real flat surfaces.
- stairs-second: full30.28s traversal completed, but summit transition failed. The interaction eligibility probe changed the next direction on reaching the top before completion handling. Fixed by storing the active trip's direction separately. Early fixture also attempted property access after a failed load; guarded subsequently.
- stairs-third: initial uninterrupted ascent and separate summit arrived successfully. Later user steering superseded its stacked/hidden-flight visual layout.
- rooms-first: missing explicit Trigger/CollisionShape3D node name prevented native enemy room binding; fixed the new level node contract. Brick-floor collision was1m above the main floor; aligned tile24 locally. Fixture reused a PackedVector3Array after Player consumed it; save destination before traversal.
- rooms-second / rooms-final: native wave/secret/save/death checks passed, but a fixture straight route intersected a pillar, then clipped the corridor wall at its edge. Route probe now goes around existing cover through the corridor center; no cover was removed to satisfy it.
- stairs-full-first: duration passed; fixture set movement_speed alone while native stat refresh restored its authored8m/s base. Fixture now sets its controlled base for the upgraded case too. Its premature return left the run alive; stopped only that isolated process. No production movement-stat change was made for that fixture correction.

## Limits

Summit design/content is intentionally pending user description. Natural difficulty, full campaign, performance, real controllers/touch/phones/Web/Safari and export are not validated here. No independent teammate/reviewer sign-off. Existing vendor VFX UID fallback notices, cheat-menu anchor notices and shutdown leak/cleanup diagnostics are tracked in logs; final run diagnostics will be summarized separately. The pre-existing missing basement_full.tscn legacy fixture remains outside this change.

## Castle B2 gameplay checks — final

rooms-open-final.log:203/203 assertions pass on the final open-flight source. Five real physical room triggers, both finite waves in each room, native room awareness/pathfinder for35 actual spawned enemies, physical closed/open gates, native wave HUD, one chest/Arcana reward per cleared chamber. Four real F discoveries refuse pre-clear, open physical passages, suppress hidden-chest HUD leaks and keep unique loot rolls. Actual Player movement traverses entry/Hall/Armory, Hall/Archives/Sanctum and the Observatory loop to the tower around cover. All five actual clears unlock the tower. Animated original Castle→B2→Castle doors preserve arrival IDs and fractional HP. Contact checkpoint, disk save/load, actual lethal death/respawn, checkpoint gold rollback, cleared rooms/discoveries/tower state and nine original chest item rolls survive as tested. Setup is controlled; enemies are defeated through HurtArea damage rather than ordinary skilled combat.

## Open stair visibility and timing — final

stairs-open-first.log:24/24 assertions pass. Every physical flight is permanently visible; no per-height hide method remains (static invariant true). Inspected final open-stair-mid.png shows the native camera/player, current stairs, landing and underlying castle hall without the previous floor mask or overhead flight covering the player. Open-stair-descent.png is the departure platform sample, not a middle-flight overview. Early stair-mid images document the superseded occluded/hidden layout.

At normal1x simulation: default authored8m/s stat ascent30.0167active game seconds (30.370wall seconds); descent30.2500active (30.121wall); controlled upgraded12m/s ascent with pause/F-cancel/resume30.0333active (30.927wall including pause/wait). Both speeds retain their normal movement stat and override resets to-1. Pause holds both position and active timer. Summit arrival and actual animated return spawn at the top work; descent returns to B2 ground without a scene change. Seeded already-cleared flags isolate stair timing; actual room clearance is verified separately above. Measured values in timing.json. Fixture logs printed FAILURES=0; these two asynchronous launch wrappers did not retain an OS exit-code file.

## Castle/Basement regression — final

regression.log:132/132 assertions pass, captured OS exit0 in regression-exit.txt. Separate trial user-dir ArcanaWaveN87CastleN180. Existing Basement automatic floor checkpoint/death/Continue/return behavior, fractional HP/inventory progression, existing Castle boss flags/clear gates/rewards, real old two-argument automatic stair traversal, three existing Castle3-wave chambers/HUD/chests/Arcana and checkpoint reload remain functional. Intentionally missing_spawn probe warns as expected and preserves the previous good checkpoint. No old checkpoint migration fix is claimed.

## Final static review and diagnostics

359/359 native assertions total (203+24+132). Seven preservation/scope invariants pass in invariants.json. Included runtime scenes/scripts/configs and the new fixtures match trial SHA256 hashes; regression fixture equality checked too. Existing Castle is byte-equivalent to its pre-N183 backup after removing only the two target properties and updated door note. Existing Player is byte-equivalent after removing the optional timed-stair additions. git diff --check passes (Git line-ending normalization notices only). Inspected final archives-wave-final.png and reliquary-final.png show the actual library encounter and revealed brick vault.

No final SCRIPT ERROR or parse error. Existing BattleFX text-path UID fallbacks and cheat-menu anchor notices remain. Shutdown diagnostics: stair fixture13 ObjectDB/1 resource; room fixture15/1; regression25/1. These are not reported fixed. Import-first completed successfully with existing notices. Source editor PID6404 remained running; observed .godot/uid_cache.bin198708bytes and scene_groups_cache.cfg297bytes are retained without manual edit/discard or reviewer acceptance. No production saves/settings, generators, Web rebuild/export, publication, commit or push.
