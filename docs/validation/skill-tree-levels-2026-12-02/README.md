# N169 — Skill-tree level gates

Direct user request, Bao ownership. Four active skills unlock at character levels1/3/5/8; ultimates at5/10 across wind/fire/ice/lightning. All purchase eligibility now uses player level, with existing other character/evolution numeric thresholds retained (minimum1). SP prices, prerequisites, form choice and refunds remain. Existing learned skills are not revoked on load.

Focused Godot headless:167 checks,0 failures,exit0. Includes all24 active/ultimate nodes below/exact level, excess/missing SP, prerequisite/form/max-rank checks, save/respec, actual UI second-skill locks/action/tooltip atLv2/Lv3 and overview/reset text, plus base/evolved size/catalog hitbox checks. Rendered existing economy/combo fixture:65/65,exit0; actual Player/Enemy combo/economy/save and skill book still pass with updated level expectations.

# N170 — Evolved weapon size

Shared catalog pixel size grows evolved-only world width1.12 ->1.40 (25%) for both tiers and sword/axe/spear/dagger. Existing held/thrown/restored-floor consumers use this function; base/legacy art and gameplay reach/hitbox/damage are unchanged by size edit. Rendered equipment fixture:109/109,exit0, actual ultimate purchases, equip art/size, real attacks, respec, save/load/checkpoint, restored floor weapon/pickup and armor/shop integration. Explicit level10 setup replaces the former high-SP-only full-tree fixture setup.

# Execution and limitations

Actual Godot4.7.2 Compatibility/ANGLE AMD780M in disposable project with fresh custom N169 save/settings directory (trial-paths.json). Total341 assertions across three accepted runs; zero FAIL/SCRIPT ERROR/ERROR in final logs. Source production/fixture bytes6/6 match isolated run (source-hashes.json). Economy and equipment guards adapted only in disposable copy as trial-paths.json describes. Floor merchant fixture now seedsLv10 with its existing100SP budget, but merchant regression was not rerun. No source editor/cache/save modifications or Web rebuild/generators/commit/push.

Initial focused test helper named seed conflicted with Godot built-in seed; parse failure preserved as focused-initial-parse-console.log. Renamed prepare_progress and reran successfully; no production-code parse error in final runs. Existing vendor UID fallbacks and Control anchor warnings remain. Natural full campaign balance, touch/Web/Safari/performance and independent reviewer agreement remain unverified. Images use existing controlled grants/storyflags/invincibility/teleport fixture setup, not a natural campaign. Inspected skill-book and sword tier2 screenshots; chest can partially obscure weapon in latter.

See manifest.json for every included file and purpose.
