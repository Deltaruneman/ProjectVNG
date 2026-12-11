Scene cleanup proposal —2026-12-11
STATUS: pending approval; NO original source scenes/helpers deleted.
Review cleanup-review.txt. Automatic approval review rejected original310-file deletion until exact scope is approved. No bypass attempted.
Scope:109scenes (92tests+17demo/preview/unused),310trackedfiles,871448bytes (~851KiB). Standalone SceneTree checks, gameplay and required sample/helper/authoring sources retained.
To reproduce: from repo root run node tools/audit_scene_cleanup.mjs with a NEW output folder to avoid overwriting baseline; run node docs/validation/scene-cleanup-2026-12-11/validate-proposal.mjs to create another private candidate copy. This copies resources/cache and launches Godot but never deletes source files.
Observed: import0, scene98/98failures0/exit0, main-menu20frames/exit0; all retained-source/incoming-cache/trial-runtime hash comparisons match;310sourceproposals present and310absentfromtrial.
Limitations: headless load/instantiate/free does not run scene gameplay or visually verify any scene; no full travel/combat/ending/export/FPS/size/human acceptance.28importerrors are existing backup Git hooks treated as binary .sample resources; vendorUID/cheatanchor warnings and main-menu2ObjectDB/1resource shutdown diagnostics recorded. No source cache or real saves changed. Original legacy missing-reference baseline retained.

Every artifact and purpose:
- audit-summary.json — Compact inventory summary and scene/helper proposals.
- audit.json — Baseline path/UID/class/dynamic/binary dependencies, proposed removals, retained-source and incoming hashes.
- cache-copy.log — Robocopy source-cache read-only seeding output for disposable project.
- cleanup-review.txt — Readable complete310-file proposal for explicit user approval.
- import-engine.log — Godot import-engine raw diagnostic evidence.
- import-result.json — Lane process exit code and timeout/error state.
- import-stderr.log — Godot import-stderr raw diagnostic evidence.
- import-stdout.log — Godot import-stdout raw diagnostic evidence.
- main-menu-engine.log — Godot main-menu-engine raw diagnostic evidence.
- main-menu-result.json — Lane process exit code and timeout/error state.
- main-menu-stderr.log — Godot main-menu-stderr raw diagnostic evidence.
- main-menu-stdout.log — Godot main-menu-stdout raw diagnostic evidence.
- removal-manifest.json — Exact pending deletion paths, purposes, sizes, SHA256; all removals Git tracked.
- scene-load-engine.log — Godot scene-load-engine raw diagnostic evidence.
- scene-load-result.json — Lane process exit code and timeout/error state.
- scene-load-stderr.log — Godot scene-load-stderr raw diagnostic evidence.
- scene-load-stdout.log — Godot scene-load-stdout raw diagnostic evidence.
- trial-paths.json — Unique disposable-project, Godot and private-user paths;5862sourcefilescopied/310omitted.
- validate-proposal.mjs — Reproduce candidate copy with no source deletion; seed cache read-only, isolate user data, import/load98scenes/main-menu smoke.
- verification.json — Hash parity, source-presence/trial-absence counts,98scene checks and lane exit codes.
- README.txt — artifact inventory, reproduction and verification limitations.
