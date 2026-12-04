# N184 — Editable Castle B2 GridMap

User requested GridMap authoring so they can edit Castle B2. Started2026-12-03; resumed2026-12-04 after automatic approval review exhausted its usage allowance. The rejected Editor launch was not executed; no approval bypass was attempted. User explicitly asked to continue. Direct user-authorized Lam/Quan level representation and local controller integration; no independent teammate/reviewer agreement is claimed.

## Implemented authoring representation

The saved castle_b2.tscn now contains the complete level. Its runtime script only connects existing room progression and return-spawn logic; it has no layout constructor. Main and secret floors are persistent GridMaps. Walls are2m paintable GridMaps with a B2-only wall_tiles.tres; player-only upper safety collision is built from the saved painted cells on load. A local GridPathfinder subclass includes both sides of painted walls while leaving the shared pathfinder/enemy scripts untouched.

TowerFlights contains12 saved GridMaps using stair_tiles.tres: six physical stair modules and six landings. The original treads, sloped collision, safety geometry and open sightlines are retained. Modules are whole flights/landings, rather than individual paintable treads. TowerAscent/RoutePoints contains ordered editable Marker3D nodes; the route reads these markers at runtime, and summit return follows the final marker. Existing default30-second duration and cancellation/pause behavior remain.

Five rooms, triggers, gates, wave providers, spawn/reward anchors, native checkpoint, transitions, decor and four secret passages are serialized nodes with stable persistence IDs. Hidden rooms are visible in the editor; passage controllers hide them at runtime until discovery. Scene properties use exported node references and PackedScene NodePaths. Friendly scene-node names replace temporary generated names. Editing instructions: docs/castle-b2-editing.txt.

The one-time conversion only wrote the isolated trial before reviewed scene/resource copies entered the workspace. It is archived as materialize_castle_b2.gd.txt, not an active rebuild path. Existing Basement and mesh-library generator scripts/libraries were never run or overwritten. architecture.gd/tower_geometry.gd remain historical N183 helpers; B2 no longer calls them to build its layout. Summit final design remains deferred.

## Editor save/reopen checks

Godot4.7.2 Editor opened the actual saved scene, added a remote floor tile and wall tile, moved one route marker and saved a separate trial-only fixture. Re-instantiation preserved all three edits;1598→1599 floor cells, all12 stair GridMaps, hidden-room editor visibility true. editor-accepted.log and exit0 record the headless Editor result. A dummy-renderer thumbnail texture-null diagnostic occurred during save; the scene saved/reopened successfully. A rendered Editor check is tracked separately below when complete.

## Runtime edit persistence checks

editing-runtime.log:28/28 rendered native assertions, captured exit0. Loads the actual Editor-saved fixture and verifies persisted floor/wall paint, wall-aware path cells, ordered route markers, edited endpoint return spawn and12 visible stair/landing GridMaps. Actual Player collision probes hit painted walls at1.2m and6m heights. A re-saved copy with that wall erased retains floor paint and has no wall/safety collision at either height after reload. Test copies live only in the isolated trial/user directory.

## Timed GridMap stair checks

stairs.log:24/24 rendered assertions, captured exit0. Actual original F ascent, separate summit arrival, animated return and descent, default8m/s and controlled12m/s stats, global pause, F cancellation/resume, unchanged normal stats/cleared transient override. The native navigation graph and twelve module geometry are exercised. Wall time default ascent30.602s, descent30.193s; upgraded interrupted trip31.497s including pause/wait. Active simulation times are recorded in timing.json. This is a controlled isolated fixture with cleared room flags and1x timing; it is not a natural campaign.

## Gameplay checks

rooms.log:203/203 rendered native assertions, exit0, after materialization and before the later B2-only painted-wall navigation adapter. Final-source room regression is recorded separately below after completion; do not count this earlier run as final-source coverage.

## Verification boundary and history

Disposable project: C:/Users/BaoHo/AppData/Local/Temp/ArcanaVisualTrial-8b43ebc038cc4c6597d86c6588e3e784. Custom user-dir ArcanaWaveN87CastleN184. No production saves/settings or managed .godot cache edits. Runtime scene/scripts are compared against trial hashes. Two newly saved MeshLibraries gain Editor-generated UID headers in the trial; equality must be checked with those header UIDs normalized as well as reporting raw hashes.

Earlier conversion helper had an inferred-type parse error, corrected before successful serialization. Initial Editor helper incorrectly inferred a return value from save_scene_as (void); fixed, then re-enabled after Editor auto-disabled it. The second Editor launch without the plugin enabled was stopped and is not accepted. Historical logs remain distinct. Automatic review usage-limit rejection prevented the next rendered Editor attempt until the user resumed on2026-12-04.

No changes to shared Player/combat/AI/save schema, original Castle/Basement maps, bosses or camera code in this group. No publication/export/commit/push. Natural balance/full campaign/performance, controllers/devices/touch/Web/Safari and independent review remain unverified. Major redesigns require moving room triggers/gates/spawn/reward anchors and stair route markers with the geometry; arbitrary new layouts are not automatically validated. Summit content is still awaiting the user's description. Existing vendor VFX UID fallback/cheat-menu anchor/shutdown resource diagnostics remain classified in logs.

## Final native checks — completed2026-12-04

rooms-final.log:203/203 assertions, OS exit0, with the final B2-only painted-wall pathfinder. Five actual native encounters/two waves each, real enemy room/pathfinder binding, closed/open physical gates, HUD/reward uniqueness, four F secret discoveries, physical loop traversal, doors/HP carry, contact checkpoint, disk save/load, real death recovery and persistent loot/room/discovery/tower flags pass. The later stair-visual repair changes only tile meshes: collision-invariant.log verifies every original BoxShape size and transform is unchanged.

stairs-final.log:24/24 assertions, OS exit0, after correcting tile visuals. Active game seconds: default30.0167, descent30.2500, upgraded/pause/cancel/resume30.0333. Final wall seconds30.597 /30.110 /31.157, with the interrupted trip including pause/wait. Final timing-final.json supersedes timing.json. Inspected stair-mid-final.png confirms that actual steps and the open balustrade render correctly under the Player; earlier stair-mid.png/gridmap-stairs.png show the failed visual conversion and are historical, not accepted imagery.

editing-final.log:40/40 assertions, OS exit0. Repeats the28 edit/save/load/physical collision checks and adds12 module-local mesh-bounds assertions to catch displaced treads. The exact Editor-saved fixture survives runtime/re-save with wall paint, erased-wall physics, route marker editing, endpoint return and correct module bounds. Total final rendered native assertions267/267 (203+24+40); earlier runs are not double-counted.

editor-rendered.log: real rendered Godot Editor opened B2, displayed Floor as an editable GridMap/palette, painted1598→1599 floor cells plus a wall, moved a route marker, saved a separate trial fixture and re-instantiated those edits successfully; OS exit0. editor.png shows the actual editing interface before the tread-visual correction, not an overview. The existing tests/world_vfx_anchor_check.gd preload references missing res://world_vfx_anchor.gd and produces an unrelated project-test parse diagnostic during Editor scanning; its real helper is under scenes/player. This unrelated source/test was not changed. Earlier headless Editor thumbnail-null diagnostic is separate from successful save/reopen.

## Visual conversion defect and verified repair

mesh-audit.log found flight vertex bounds displaced toward world origin (up to~70m), although their collision was correct. The headless dummy RenderingServer did not retain the newly built MultiMesh instance transforms. stair-visual-fix.gd.txt reconstructs the exact48 tread transforms for each of the six flights from the CPU ramp basis/endpoints and re-bakes only the visual item meshes. All12 corrected local mesh bounds pass; collision shapes/poses remain equal. Original one-time conversion plus this correction are archived for history, not an active rebuild workflow. Library headers generated by Godot Editor have now been retained in the two new B2 assets; all included runtime/source files match trial raw SHA256 values in hashes.json.

Eight static checks pass in invariants.json; git diff --check passes (line-ending normalization notices only). No SCRIPT ERROR in the three final native fixture logs. Existing VFX UID fallbacks and cheat-menu anchor notices remain. Final shutdown diagnostics: rooms12 ObjectDB/1 resource, stairs13/1, editing10/1; not reported fixed. Source-managed .godot/uid_cache.bin198906bytes and scene_groups_cache.cfg297bytes observed and retained without hand edit/discard. Source/trial edits do not touch the shared Player/combat/AI/pathfinder implementation, original Castle/Basement maps, save schema, existing mesh libraries or camera. The B2-only pathfinder is an additive subclass. No production saves, existing generators, export/publication/commit/push or independent reviewer acceptance.
