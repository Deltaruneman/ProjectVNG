# N159 — Three authored floor appearance/layout variants

User selected appearance/layout only. These are opt-in proposals using real B1/B2/B3 instances; campaign maps, floor/wall cells, room/gate/spawn/reward anchors, waves, enemy/stat/economy/save rules and production entrypoint are unchanged. No map/mesh-library generator ran. Lam/Quan production map review remains pending; no owner/reviewer agreement asserted.

```powershell
& .\tools\run_visual_trial.ps1 -Gallery
```

Use **F1/F2/F3** to visit a floor and **F6** to reload original/candidate at the same sample position. Reload resets the tour position/progress. Launcher uses a unique temporary project/custom user directory and source imported-cache copy. The default command without `-Gallery` still opens N158. Supply `-GodotPath` if discovery fails. Direct scene launch without the isolated configuration refuses to run.

- **B1, Hầm giam Hoàng hôn:** warm amber/brown stone, beds/supply stacks at perimeter, open center; three room clusters authored at actual room centers, second rotated180degrees.
- **B2, Kho lưu trữ Lam Ngọc:** cyan/teal stone and magic torches, paired shelf islands, desk/chair/supply clusters, brass-edged central runner; all three room clusters authored explicitly.
- **B3, Đại sảnh Nghi lễ:** plum/magenta stone, symmetric columns, central brass circle and processional runner, raised relic/altar on north edge; center kept clear.

Layouts are static `.tscn` scenes using existing vendored models and Godot primitives/materials. A private newly instantiated stage's Decor subtree is replaced before entering the tree. Large-cover footprint markers are derived at runtime for native path blocking; they do not generate map cells or mesh-library assets. Existing N158 style now accepts optional floor palettes/centers/torch roots while retaining its old defaults; torch flame materials are copied before recoloring.

Tour setup restores rooms as cleared, skips story processing and uses an invincible Player so geometry can be inspected. It hides/restores no production UI: only this tour's reward layer/enemy-chest indicators are hidden and automatically restored chests removed. Thus it is not an encounter/balance or reward acceptance run.

## Navigation limitation and isolated compatibility adapter

Original B2 and B3 pathfinders use lowercase `floor_`/`stair_`, while their actual MVP floor library uses uppercase `Floor_` names. Final rendered logs establish **0 original graph points** for those two native configurations. B1 already declares uppercase compatibility. The gallery adds `Floor_` to those private pathfinders and resets only their in-memory graph cache before building routes; BOTH original/candidate gallery modes use that adapter. This is NOT a fix to production maps or `grid_pathfinder.gd`, and no production AI regression is claimed.

## Verification

Godot4.7.2 Compatibility/ANGLE D3D11 AMD Radeon780M. Final rendered gallery **38/38 PASS**, no script/parse/runtime errors. Covers all3 palettes, unchanged authored floor/wall cells and protected transforms, immutable original materials/environment, real player-width capsule sweeps down the main lane in all7rooms, adapted native paths from each room center to every authored spawn/reward/gate, real Player movement through one representative aisle per floor, landscape HUD bounds, actual F1/F2/F3/F6 event routing and exactly one Player after each reload. Native path connection tests establish connectivity, not every segment's physical clearance or a full natural traversal. Each before/after pair uses same floor/sample/camera and physically settled frozen Player pose. All6images inspected.

N158 actual rendered regression **21/21 PASS** after common adapter changes, including original/trial resource restoration, floor/jump/no-ground shadows, real health, pressed/cooldown presentation, actual F6, two screen ratios, movement/jump/landing. Logs retained. Launcher -Gallery entry/isolation exercised on a fresh snapshot; initial capture had fixture failures and was stopped. Final corrected gallery and N158 were run directly from that same isolated snapshot. Do not claim a fresh final full launcher -Capture exit0. Snapshot source hashes matched source at handoff.

Historical first gallery: story triggered by tour clear flags, wrong static finder lookup from Player; corrected only in preview. Next36/38 exposed B2/B3 empty native graph; logged separately before isolated prefix compatibility. Original actor/menu/cache work preserved. Known vendor UID fallback, CheatMenu anchor and repeated-state diagnostics remain. Physical devices/touch/Web/export, natural campaign/balance, all corners/dash/jump/respawn and frame-time budgets unverified. Original .godot UID cache was incoming dirty and never hand-edited/discarded. No commit/push/production rollout.

The [official PlayStation Hades guide](https://www.playstation.com/en-au/games/hades/tips-and-tricks-to-survive-your-first-hades-encounters/) describes reusing recognizable chambers in changing orders. User explicitly selected visual/layout variety here, so this experiment keeps the existing route and adds no randomized ordering/reward branches. No Hades art was copied.

Exact included-file purposes are in manifest.json. The subsequent day/night question is advisory only; no time-cycle gameplay rules are implemented by N159.
