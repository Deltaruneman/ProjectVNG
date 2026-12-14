# Restored translucent exploration clouds and gradual dissolve

2026-12-14, baseline 6862d841. User requests restoring white translucent clouds and
making them dissolve slowly. Lam/Quan presentation authorization; independent owner
review is not recorded. Prior attempt was interrupted and not retained on this branch.

Implemented two drifting white alpha sheets over the authored floor, at 0.65m and
1.2m. Their shared presentation mask eases from covered to clear over 1.2 seconds.
The faint floor haze uses that same mask. Binary logical masks/discovery remain
immediate; loaded visited regions/cinematic focus snap clear, conceal snaps covered.
Only active transitions upload visual textures. Normal pause freezes animation.
Distant-room sleep/wake, static caching, actor targeting, saves and map geometry are
preserved. Eight relevant existing methods compare unchanged against HEAD.

## Observed verification and limits

- Accepted independent renderer/transition probe: Godot 4.7.2 Compatibility,
  AMD Radeon 760M OpenGL, 8/8 PASS, exit 0, no stderr errors. It executes the exact
  shipped _advance_mist method extracted verbatim and the three production shaders.
  R8 reveal samples at 0.3/0.6/1.2s are 0.15294/0.49804/1.0. Quarter/half states,
  exact completion, removal of finished work, continued partial transitions and
  long-frame clamping verified. Covered, half and clear frames inspected: original
  floor remains visible through clouds and cloud contribution disappears progressively.
- This minimal probe uses a checkerboard plane. It does NOT prove actual-map
  integration, loaded history, room sleeping, cinematic focus, discovery or pause.
- Full B2 dissolve fixture could not find its expected unexplored corridor sample.
  Full fog/sleep fixture reports 15/30 with 15 failures. Original HEAD in the same
  trial gives the same 15/30 and identical failure labels. These are NOT green runs.
  The trial has missing imported element mark textures, pixelfx resources and map
  resources; dependent scripts fail to preload. No production assets/caches repaired.
  Earlier interrupted/setup logs retained separately as incomplete-*.log.
- Full-project shutdown RID/texture/ObjectDB/resource leak diagnostics also remain.
  Full rendered campaign, natural doorway fade, cinematic/pause/reload/sleep behavior,
  mobile/Web and GPU performance still need a healthy project trial. No full-game
  regression/acceptance or teammate sign-off is claimed.
- Source/full-trial hashes match 5/5 and the probe extraction equals current source.
  git diff --check passes. Pre-existing project.godot edits retained; no source cache
  editing/import, map generators, production saves, staging, commit or push.

## Reproduce

For the accepted minimal check, create a small project without autoloads, copy the
three shaders from levels/level_1 to the same resource paths, copy
probe-production-method.gd.txt as transition.gd and shader-probe.gd.txt as probe.gd.
Set a custom isolated user directory and run Godot --path PROJECT --rendering-method
gl_compatibility --resolution 960x640 --script res://probe.gd.

For integration, prepare a complete current disposable game project/private user
directory containing ArcanaFogPerf-, ensure imported resources load, then run
res://tests/fog_dissolve_check.gd and res://tests/fog_performance_check.gd using
Compatibility rendering. The B2 fixture tests start/quarter/half/complete, logical
immediacy, pause, refresh, reconceal, long frame and fog-controller history restore.

## Included evidence inventory

- trial-paths.json: incomplete-resource full project and private test-save paths.
- incomplete-dissolve-stdout.log: earlier cancelled full-project setup output; not acceptance.
- incomplete-dissolve-stderr.log: earlier cancelled full-project setup output; not acceptance.
- incomplete-dissolve-native.log: earlier cancelled full-project setup output; not acceptance.
- probe-production-method.gd.txt: actual shipped _advance_mist function extracted verbatim with only its state/constants declared.
- shader-probe.gd.txt: standalone rendered checkerboard/cloud test harness.
- probe-path.json: minimal probe project/private output paths.
- probe-stdout.log: accepted minimal rendered probe log or process exit.
- probe-stderr.log: accepted minimal rendered probe log or process exit.
- probe-native.log: accepted minimal rendered probe log or process exit.
- probe-exit.txt: accepted minimal rendered probe log or process exit.
- covered.png: minimal probe capture: covered at 0s.
- probe-results.json: accepted 8/8 temporal/renderer results and sampled values.
- step-1.png: minimal probe capture: 0.3s reveal.
- step-2.png: minimal probe capture: 0.6s reveal.
- step-3.png: minimal probe capture: 1.2s completely clear.
- dissolve-stdout.log: full B2 fixture output; no unexplored sample found in incomplete-resource map, not accepted.
- dissolve-stderr.log: full B2 fixture output; no unexplored sample found in incomplete-resource map, not accepted.
- dissolve-native.log: full B2 fixture output; no unexplored sample found in incomplete-resource map, not accepted.
- dissolve-exit.txt: full B2 fixture output; no unexplored sample found in incomplete-resource map, not accepted.
- fog-regression-stdout.log: full fog/sleep regression output; 15/30, not accepted.
- fog-regression-stderr.log: full fog/sleep regression output; 15/30, not accepted.
- fog-regression-native.log: full fog/sleep regression output; 15/30, not accepted.
- fog-regression-exit.txt: full fog/sleep regression output; 15/30, not accepted.
- fog-regression-results.json: full fog/sleep regression output; 15/30, not accepted.
- baseline-stdout.log: HEAD baseline full-project output; failed due missing resources/invalid fixture world.
- baseline-stderr.log: HEAD baseline full-project output; failed due missing resources/invalid fixture world.
- baseline-native.log: HEAD baseline full-project output; failed due missing resources/invalid fixture world.
- baseline-exit.txt: HEAD baseline full-project output; failed due missing resources/invalid fixture world.
- source-hashes.json: SHA-256 parity for five production/test source files in the full trial.
- comparison.json: baseline/new failure labels, unchanged methods and production-method extraction parity.
- README.md: scope, actual results, reproduction, inventory and explicit limits.
