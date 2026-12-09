# N204/N205/N206 — Skeleton evolution, equipped-weapon parry and HUD cleanup

Implemented from direct user requests on2026-12-04. No independent teammate/reviewer acceptance is claimed.

## N204 — Assets and parry

Two built-in ImageGen calls used the existing Skeleton Warrior/Mage as references. Exact full prompts: docs/art/skeleton-evolution-2026-12-04/prompts.md. Final unmodified transparent PNGs: assets/monsters/skeleton/evolved/skeleton_grandwarrior.png and skeleton_grandmage.png. Each1586x992sheet contains40nonempty cells in8columns×5rows: idle, walk, attack, hurt, death. Heavy armor/falchion/cape and layered blue/gold robes/staff distinguish the larger variants. PNG alpha preserved; no bitmap editing. author-resources.ps1 reads alpha bounds and writes text Godot resources only. Variable integer crop rects avoid fractional-grid bleeding; frame offsets anchor feet. Separate inherited scenes preserve current native skeleton AI/stats/colliders and native attack/cast callback times0.7/1.0s. Optional B2 SealedArchive uses2Grand Warriors+1Grand Mage+1existing duelist, still4enemies/one wave/original room IDs. Existing boss-only chest policy and single normal-room Arcana offer retained.

Player parry raises the actual equipped weapon diagonally upward across the torso over0.07s, holds during the existing window, sweeps outward on confirmed success, then lowers. Neutral unarmed body braces subtly; no baked starter sword and no parry visibility-suppression lease. Ordinary guard cleanup restores body/equipment; independent visibility owners remain respected. Mechanics/window/recovery0.2/success0.35/cooldown unchanged. Eighty equipment/facing/camera combinations and actual input/pause/success/attack cancel/lethal exit checked.

## N205 — Remove the old guide

Removed ui/hud.tscn's legacy GuideLayer/ControlGuide subtree and resource reference, so both HƯỚNG DẪN and reopen? disappear. Removed obsolete onboarding auto-close loop. Dormant ui/control_guide.gd and its incoming edits retained. New result-based B1 practice objective/lessons/checkpoint/wave remain active;67native checks include progression, save/reload, bindings, wave and absence of old overlay.

## N206 — Objective and rage

Existing route objective now aligns with canonical Player/Hud/RageMeter left edge,4logical pixels below its actual bottom, converts between CanvasLayers, wraps and updates on resize. Objective/secret/practice rules unchanged. Player normal melee contact base rage12.5->10; miss0, cap100. Existing per-target/per-strike contact gating, skill gains and Arcana bonuses unchanged. Actual ten normal hits measured10/20/.../100; Fury remains+5with its existing cooldown. Layout checked in native B1/B2 at1280x720,720x720,720x1280.

## Selected native evidence

Godot4.7.2 GL Compatibility/ANGLE AMD Radeon780M. Disposable trial and distinct ArcanaWaveN87CompactN190BossN199N201N204 user directory; fixture saves only. Seven selected lanes total1087passing assertions,7exits0,0failed assertions/SCRIPT ERROR/ERROR. Exact lanes/counts/diagnostics: results.json.23source/trial SHA256 pairs equal in hashes.json. Initial six lanes precede additive N206 objective/base-rage changes; N206's40checks verify those boundaries. Selected:

- skeleton-verified:132 — native scenes/alpha/crops/five states/attack/projectile attribution/freeze/parry/death.
- parry-pose-final:720 —5weapons×4facings×4camera yaws, gradual raise/hold/deflection/restore.
- parry-edges-final-selected:34 — actual B1 edge damage once, real rightclick/recovery/pause/visibility owners/success cancel/lethal exit.
- review-combat-final-selected:70 — actual rightclick5weapons/success/heldJ/native contacts and existing furniture collision regression.
- b2-room-verified:24 — actual overlap/spawn4actors/gates/native deaths/room completion/Arcana once/reload and old-guide absence.
- practice-guide-final:67 — full current practice progression/new HUD and legacy overlay absence.
- objective-rage-final:40 — six native layout cases, ten real normal-hit increments, misses/cap/Fury cooldown.

Inspected rendered final comparison, B2 encounter, attack frames, parry poses, new practice HUD and raised objective in landscape/portrait. Selected screenshot filenames match these lanes. Some earlier screenshots retain pre-N205guide/old guard angle; current n204-guard-* and n206-objective images were recopied from final runs.

## History and limits

Initial helper used unavailable Python alias and unparenthesized PowerShell arithmetic in array literals; corrected before resources were authored. Skeleton-first fixture failed Image type inference; skeleton-second had uninitialized Player FSM and compared full native canvas rather than visible sprite. Corrected fixture, production Player damage untouched. Initial captures lacked light/retained old guide/spawn VFX; lit clean captures replaced. First guard angle pointed downward; native image inspection caught it, target corrected upward. B2-selected fixed75tick wait raced native warning/reveal; B2-final also retained obsolete normal-room chest expectation. Corrected fixture awaits native spawn and asserts incoming boss-only chest/current Arcana policy. Parry-edges-verified GPU capture consumed variable game time before fixed-delay recovery assertion; final fixture observes native physics phase without GPU readback in that timing path. All historical logs/exits preserved and excluded from final count.

Existing BattleFX UID path fallbacks, cheat-menu anchor warning, same-state/debug prints remain; selected per-lane diagnostics in results.json. Source Editor-generated normal PNG import/GDScript UID sidecars retained. Incoming tracked .godot changes preserved, no cache hand edits/discard. No map/library generators, source scene rebuilds, production saves/settings, export/publication/commit/push.

Human aesthetic/newcomer acceptance, natural campaign/balance/performance and physical devices/controller/Web/Safari remain unverified. Variants are visual evolution with inherited behavior, no automatic evolution system/new abilities. Full legacy Arcana book fixture not rerun; its normal-contact expected values updated, actual native contacts/Fury cooldown verified in focused N206. No independent named owner/reviewer agreement inferred. Restart a running game to load scripts/new HUD.

Every included file/purpose: file-purposes.json; per-artifact inventory: manifest.json. Before snapshots retain incoming affected code. Cumulative work log: docs/project-changes-2026-11-14.txt; active task/validation records updated.
