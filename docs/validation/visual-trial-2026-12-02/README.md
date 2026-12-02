# N158 — Basement visual trial, 2026-12-02

This is an opt-in presentation sandbox using an instance of the actual B1/Room2. The normal campaign entry point, authored maps, combat, enemy rules, collision geometry, camera and existing slash/ice-shield art are unchanged. It is not a production rollout or owner acceptance.

Run in PowerShell from the repository:

```powershell
& .\tools\run_visual_trial.ps1
```

The launcher reads the project and existing imported cache into a disposable temporary copy, configures a unique `ArcanaVisualTrial-*` custom user directory, resolves the existing three UID-only autoload references to their actual script paths in the copy, then opens the trial. The source editor/cache and production saves/settings are not used for writes. Copying can take a few minutes. Supply `-GodotPath` if executable discovery cannot find Godot. Direct F6 launching of the preview scene inside the production project intentionally refuses to run without the isolated configuration.

Inside the game window, press **F6** to switch original/trial. Normal movement, jump, attack and menus remain available; the preview player is invincible for appearance review. Room2 placement, skipped opening story and isolated save path are preview setup, not new campaign behavior. Moving out of the scene ends the preview adapter. Appearance applies only to this instantiated B1 floor, Room2 lights and local HUD; no source map resources are saved.

Candidate: cool muted stone floor with reduced texture contrast/saturation; copied blue-violet ambient environment plus two unshadowed room fill lights; warm amber torches; subtle cool player tint; ray-projected, soft cosmetic contact shadow that stays on real surfaces and fades with height; purple/antique-gold HUD, quieter empty slots, native pressed/highlight/cooldown information; smaller encounter heading. Existing touch controls/hit areas and HUD geometry are preserved. The adapter uses existing PlayerHUD internals deliberately for this scoped experiment; production reuse would need owner review and an explicit public presentation interface.

## Evidence and results

Final launcher `-Capture` completed with exit0 in a fresh disposable copy. Godot4.7.2 Compatibility, ANGLE/D3D11 AMD Radeon780M; actual rendered fixture **21/21 PASS**. `rendered-final.log` records original resource restoration, unchanged source environment/cells/collision shape resources, grounded/airborne/no-ground shadow, actual health changes, pressed/cooldown states, repeated restoration, actual F6 event routing, native HUD bounds at844x390 and540x960, real physics movement and jump/landing. No script/parse/runtime errors in that final run. This is a controlled fixture, not a natural campaign or physical-device acceptance.

`before.png` and `after.png` use the same physically grounded player position, paused character pose, frozen enemy physics and unchanged fixed camera. The live encounter text can refresh during the short interval. The two aspect-ratio captures occur after a deliberate1HP health test. Portrait keeps the pre-existing native HUD scale and is not a mobile responsive redesign. Images were visually inspected.

Existing BattleFX vendor UID fallback, CheatMenu anchor and repeated-state diagnostics remain. `initial-diagnostics.txt` distinguishes earlier bootstrap/fixture failures from the final pass. Source tracked `.godot/uid_cache.bin` changed while the existing editor was open; preserved intact, actor not independently established. No source cache was hand-edited or discarded.

Physical phones, touch input/Web/Safari, exported release, natural room/campaign balance, broad traversal, all materials/terrain and independent Bao/Lam/Quan/Duy/reviewer acceptance remain unverified. No existing201-check HUD suite rerun: production HUD source is unchanged and the dedicated21-check rendered fixture exercises the opt-in adapter. No map/library generator, external asset generation/download, commit or push. `manifest.json` lists all included files and purposes. Temporary copy/user directory are recorded in `trial-paths.json`; they are not source deliverables.
