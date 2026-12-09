# N207 — Evolved Solar and Lunar wizards

Direct user requests the same upgraded asset treatment as N204 skeletons for the two existing wizards, with clear day/night, sun/moon design. Implemented2026-12-04. No independent named owner/reviewer acceptance inferred.

## Art and native integration

- wizard_grandsolar: native red EvilWizard1 caster evolved into crimson/ivory robes, heavy gold ray armor/crown, chest solar disc and sunburst scepter.40frames:8idle/8walk/8cast/8hurt/8death.
- wizard_grandlunar: native violet EvilWizard2 staff fighter evolved into midnight-blue/violet robes, silver crescent diadem/shoulders, crescent clasp/staff around blue moon orb.48frames:8idle/8walk/8attack/8attack2/8hurt/8death.

Final images: assets/monsters/arcane/evolved/wizard_grandsolar.png (1585x992), wizard_grandlunar.png (1448x1086). Built-in ImageGen, two source-specific generation calls and one Solar alpha-cleanup edit; transparent_background=true. Full exact prompts: docs/art/wizard-evolution-2026-12-04/prompts.md. PNGs copied unchanged; no raster postprocessing. Raw generated alpha retains some near-transparent RGB edge noise visible in some previews; inherited alpha-cut0.2 excludes it in the inspected Godot render.88nonempty cells/alpha bounds in grid-analysis.json. author-resources.ps1 reads PNGs and writes Godot text only. Variable integer regions and per-frame foot offsets handle uneven sheet dimensions.

New inherited scenes wizard_grandsolar.tscn/wizard_grandlunar.tscn preserve nativekind/AI/stats/colliders/XP. Visible silhouette is approximately25percent taller: runtime Solar2.391m vs1.925m, Lunar3.800m vs3.040m (metrics.json). Original durations and loops retained. Solar cast callback0.625s; both Lunar impacts0.555556s. Existing alternating Solar bullet/ground spell and Lunar two staff attacks retained. Day/night mage/heavy profile applies through inheritedkind, return to day does not heal. Design motifs do not add phase-exclusive spawns, new world-clock rules/abilities or automatic evolution.

B2 b2_regular_waves.tres changes only two wizard scene references: original three waves retain3/4/6actors, one Solar and two Lunar across13native spawns. Skeleton references/counts unchanged. Optional b2_skirmish.tres changes only its duelist reference to Lunar: two N204 Grand Warriors+one Grand Mage+one Lunar, still4actors/one wave. No scene geometry/generator/boss requirement/save/reward ID edits. Native gate/death/room-clear/reload, boss-only chests and one normal-room Arcana offer preserved.

## Verification

Godot4.7.2 rendered native GL Compatibility/ANGLE AMD Radeon780M; disposable project reused with a new distinct ArcanaWaveN87CompactN190BossN199N201N204N207 user directory and fixture saves. Three lanes176passing assertions,3exits0,0failed assertions/SCRIPT ERROR/ERROR:

- wizard-first:126 — native resource/alpha/size/88crops/5+6states/durations/once-only callbacks, native Solar bullet attribution/zone/freeze/thaw, both Lunar actual damaging attacks/parry, day-night profiles/no healing, native lethal animation/once-only defeat/free.
- b2-main-first:26 — actual B2Room1 overlap, all3native waves/original3/4/6counts/combat-room ownership,1Solar+2Lunar, gate containment/reopening/native death/completion/Arcana once and reload.
- b2-annex-final:24 — N204 optional encounter native spawn/mix/gates/death/Arcana once/reload and old-guide absence, adapted only for Lunar reference.

Selected image inspection: native original/evolved comparison, Solar cast and both Lunar impact frames, B2main wave3with both themes, B2annex with previous skeleton upgrades. Existing HUD/objective/parry/rage changes preserved. Exact source/trial matches in hashes.json, diagnostics/counts in results.json, all included file purposes in file-purposes.json and evidence inventory in manifest.json.

Existing8BattleFX UID path fallback warnings/cheat-menu anchor warning and debug/same-state output retained in selected logs. No selected native script failures. Initial Solar generation had extensive near-transparent red RGB noise; one built-in cleanup pass reduced it, native alpha cut excludes remaining low-alpha edge noise. Text scene Vector3 constructor syntax corrected before first import/run. Normal Godot-generated .png.import/.gd.uid sidecars retained/copied from trial when absent; no source .godot cache hand editing/discard. Existing dirty work preserved.

Human art/newcomer acceptance, natural campaign/balance/performance, physical devices/controllers/Web/Safari/export and independent review remain unverified. Native phase-profile checks do not claim a natural full day/night campaign. Existing spell VFX/projectile design unchanged. No production saves/settings, map/library generators, external asset downloads, publication/export/commit/push. Restart a running game/editor import to load new references.
