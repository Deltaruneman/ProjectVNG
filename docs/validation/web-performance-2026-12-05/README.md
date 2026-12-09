# Web performance — 2026-12-05

Status: implemented and locally verified in native Godot and Web release; deployed-device lag and independent reviewer acceptance remain unverified.

User reports both first-use/entry stutter and sustained low FPS on Web. Baseline working tree clean. Constitution and active 001/002 task/validation histories read. Bao combat presentation/HUD and loading integration; scope is resource preparation and redundant HUD presentation work. No map, encounter AI, generator, collision, save format, gameplay rules or export-thread change. Shared review boundary: loading pause/error lifecycle (GameManager integration) and BattleVFX resource caches; current user authorizes this optimization, no independent owner sign-off inferred.

Acceptance recorded before implementation:

- Common combat sprite sheets/metadata and combat audio are retained in reusable caches before the loading cover releases gameplay; yield between preparations on single-thread Web.
- Submit combat texture frames for an actual 2D/3D draw under the cover, without playing attacks, audio, damage or other gameplay side effects. Prepare only the curated runtime combat set, once per process; no full-project preload.
- Loading progress covers preparation; title returns and recoverable errors preserve existing pause/input/save behavior.
- Idle HUD does not repeatedly emit StyleBox changes for unchanged slot/rage styling; press/release, cooldowns and highlight still refresh each frame.
- Check isolated Godot import, focused rendered resource/HUD/loading fixtures, release Web export and browser timings where tooling permits. Record timings as local evidence, not deployed-device guarantees. Compare sustained HUD work with unchanged behavior; no arbitrary FPS claim.

Outstanding: no live deployment URL; device/browser causing lag unknown. Live-device profiling and sustained gameplay FPS remain required before declaring the user's deployed lag resolved. Physical phones/Safari and independent review remain pending.

Scope addition before export change: first production pack audit found 9,988,553 bytes of development snapshots under `output/git-push-safety-2026-12-04`, including duplicate PNG/fonts/JSON. No `res://output/` references in runtime UI/scenes/scripts/levels/dialog/config. Add `output/*` to the Web exclusion only; retain source snapshots and other platforms. Review boundary: Web packaging, no runtime resource or gameplay edits. Acceptance: final pack has zero output/tests/tools/docs/specs entries and retains the new loading/warmup/combat/HUD scripts; production title starts in a fresh browser context. Capture pack-size delta and startup evidence.

## Implemented files and integration

- `ui/combat_warmup.gd` and native `.uid`: curated 16 PixelFX + 19 PVFX effects and 17 audio streams, prepared between frames and held by the same caches used in live combat. A temporary 32x32 SubViewport with its own World3D submits the first atlas frame in 2D and billboard 3D, then is freed. No attack actors, audio playback or gameplay timers are started by the warmup.
- `ui/scene_loading.gd`: loading progress reserves 85–99% for preparation on first Stage entry; pause and opaque cover remain active until preparation finishes. Title returns skip preparation and later Stage entries reuse the caches. Existing failure/pause release paths retained.
- `scenes/player/battle_vfx.gd`: preparation API reuses existing metadata/SpriteFrames loaders; combat sounds now keep imported AudioStream references instead of resolving/loading them for each hit.
- `ui/player_hud.gd`: avoid setting equal slot background/border/width values and avoid repeating unchanged rage text/theme styling. Per-frame cooldown, key press/release and highlight evaluation retained.
- `export_presets.cfg`: Web only excludes `output/*` development snapshots; no sources removed, other platforms and thread settings retained.
- `tests/web_performance_check.gd`, `.gd.uid`, `.tscn`: actual NEW_GAME_STAGE transitions, progress coverage/pause, cache identity/resources, temporary viewport cleanup, HUD style-change counts and immediate dash styles, title/reentry/error recovery in a private user directory.
- `tools/check_web_performance.cjs`: loopback-only static server and fresh Edge/Chromium context; capture console/errors/result, startup screenshot; browser/server close in finally. Supply an existing Playwright module and browser executable; no dependencies installed.
- This README, main 001 tasks/validation and cumulative project record: scope, evidence, review boundary, results and limits.

## Verification and measurements

Godot 4.7.2 Compatibility/ANGLE, AMD Radeon 780M, 1280x720. Disposable project `C:/Users/BaoHo/AppData/Local/Temp/ArcanaWebPerf-20261205`; source cache was not imported or hand-edited; production saves/settings untouched (see late cache observation below). Fresh browser contexts, Edge/Chromium 158.0.4370.45, local HTTP, single-thread Web release using the existing preset. No deployment/network/device equivalence assumed.

| Check | Before HUD | Optimized HUD |
| --- | ---: | ---: |
| Native 600 refresh calls | 50,526 microseconds | 28,200 microseconds |
| Web release 600 refresh calls | 61,000 microseconds | 34,200 microseconds |
| Unchanged slot/rage StyleBox change signals | 9,600 | 0 |

These are single-run, same-fixture HUD microbenchmarks (about 44% less elapsed work), not full-game FPS measurements. The before variant substitutes HEAD's original HUD only; both variants have the new warmup/resource cache. Therefore these comparisons do not measure a before/after improvement in loading or first-use stutter.

- Isolated import exit 0. Final native fixture **67/67**, exit 0; Web release **67/67**, runner exit 0 and no captured script/parse/page errors. Before-HUD comparison **66/66** native and browser (omits only the new zero-redundant-change assertion).
- All 52 preparation steps ran behind the visible loading cover while paused. SpriteFrames and audio identities are reused. Temporary viewport removed; title return/reentry skip preparation; invalid resource return releases pause and transition lock.
- Native first entry 23,680 ms, browser 23,708 ms including scene loading/instantiation/preparation/fade; no isolated warmup duration or before-loading baseline measured. Do not claim shorter loading. Cached SpriteFrames lookups native 4–14 microseconds; browser timer quantization gives mostly 0 or 100 microseconds.
- Curated textures: **84,341,760 bytes (~80.43 MiB)** estimated as width × height × RGBA4, not measured GPU or total process memory. Includes full sheets, excludes audio/AtlasTexture overhead and the rest of the game. Cached resources stay resident across title returns. Initial 40-sheet candidate estimated ~117.8 MiB; five unused legacy effects removed before final verification. Does not warm all vendor particles, custom ultimate shaders or every enemy/level resource.
- Final release pack **128,388,932 bytes**, down **10,020,016 bytes** from the first same-source production pack (138,408,948). Final audit zero output/tests/tools/docs/specs entries, all four changed runtime scripts retained. Full detailed pack audit remains in the trial directory; compact summary/hash in `pack-audit.json`.
- Production release export exit 0. Fresh browser production startup passed; `production-startup.png` visually inspected: correct title/menu, no fixture controls. Eight source/trial file hashes match, including unmodified production project settings and final export preset.
- Whitespace diff check passed. No generators, source-cache cleanup, stage/commit/push or host publication.

## Evidence and known diagnostics

`browser-after.json` / `browser-baseline.json`: full release fixture console, browser version/results/errors. `native-after-v3-console.log`, `native-after-v3-stderr.log`, `native-baseline-console.log`, `native-baseline-stderr.log`: native assertions/metrics/diagnostics. `import-console.log`: isolated import. `export-production-console.log`: final production export. `production-startup.json` / `.png`: final browser startup and inspected menu. `pack-audit.json`: final size, hash, exclusions, runtime scripts and groups. `source-trial-hashes.json`: tested/build/source equality. New evidence files serve only those purposes.

First fixture attempts are excluded: v1 queried the lazily created loader before requesting a transition; v2 selected the obsolete FIRST_STAGE constant pointing at removed basement_full.tscn. Corrected fixture uses NEW_GAME_STAGE, matching current New Game behavior; no production routing change made. Their logs remain in the trial directory. No failed/intermediate run is counted as acceptance.

Vendor UID fallback and cheat-menu anchor warnings remain. Native final runs emit RID/GL texture/font/ObjectDB/resource-in-use diagnostics at shutdown; production export retains 8 CanvasItem RID, 63 ObjectDB and 4 resources-in-use shutdown diagnostics. Exit 0 does not mean error-free shutdown. No full campaign, editor-suspension, physical touch, Safari, low-memory device, live network or sustained combat FPS verification; no independent teammate/mentor sign-off.

Godot references used for design: [Web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html), [pipeline/first-draw limitations](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html). The implemented standard sprite draw warmup is not a guarantee against every later custom shader or GPU stall.

### Final artifact/cache observation
ZIP exported/web-optimized.zip is 116,551,071 bytes; 9 root entries, index.html at root and embedded index.pck length matches final 128,388,932-byte pack. Production browser console includes denied automatic requestFullscreen without a user gesture; menu works in normal canvas, as inspected. No script/parse/page errors claimed from that notice.

Late Git status reports .godot/scene_groups_cache.cfg and .godot/uid_cache.bin changed after earlier clean-cache observations. No task command imported or hand-edited source caches; the existing editor was open, so automatic editor refresh is a hypothesis, not independently proven provenance. Preserve these changes; no reset/cleanup. Purpose of these generated files is scene group indexing and resource UID indexing, respectively. These are observed cache updates, not reviewed gameplay implementation; independent review pending. This supersedes any earlier broad claim that source cache bytes remained unchanged throughout the task. All eight tested runtime/config source hashes still match the isolated build; no new code change or rerun needed for documentation/cache observation.
