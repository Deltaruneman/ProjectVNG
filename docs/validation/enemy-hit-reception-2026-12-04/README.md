# N198 — Enemy hit reception during hurt and stun

User report: enemies appear not to take normal damage on the first hit and while stunned. Implemented shared enemy damage repair in the workspace; no commit/push or independent owner/reviewer acceptance.

## Confirmed cause and resulting behavior

Skeleton/Arcane handlers discarded ordinary hits in hurt; shared fallback flinch also rejected hits and the legacy crab Hurt state ignored them entirely. A skill stun pauses hurt playback, extending this accidental damage immunity. Native baseline reproduced a real Player melee hitbox contact with unchanged enemy HP. Further valid hits now remove HP while keeping the original flinch/stun duration; DOT, retaliation and boss no-stagger behavior remain.

Fallback flinch and skill stun now share the original processing/animation resume state. Either ordering cannot release the other early or leave physics disabled after expiry. Lethal hits release the stun processing hold so native FSM Dead can enter and finish. Three existing crab Dead collider typos (two node paths, disabled property) were repaired to allow correct death cleanup.

Explicit invincible, Arcane appear/dead guards and Player invulnerability remain. No Player hitbox/range/damage/timing/input/animation or slash/ice-shield asset change. Source attack/contact scripts match pre-change snapshots byte-for-byte.

## Runtime evidence

Godot4.7.2 native GL Compatibility / ANGLE AMD Radeon780M. Disposable ArcanaVisualTrial project; distinct ArcanaWaveN87CompactN190CombatN198 user dir and fixture-specific saves/settings only.

- Corrected baseline63/76,13failures. Forty ready first-click cases (starter blade/sword/axe/spear/dagger ×8directions, near1.8m, flat floor, prior recovery finished) already pass. Initial alternating misses were fixture clicks before existing combo-end recovery; no independent first-contact geometry bug was established.
- Reception final130/130,exit0: native first clicks/contact/HP, per-strike deduplication,6receiver variants, repeated damage in hurt/stun, no hurt-animation restart, both flinch/stun orderings, actual melee into stunned hurt target, lethal during stun, actual FSM Dead entry/removal, explicit invincible/appear/dead guards, actual dash cancellation and native burn tick.
- Existing tactics39/39,exit0: ordinary hit/parry interruption, retaliation taking damage, native attack contact/dodge, boss commitment/enrage and finite hazards. A small wrapper changes only the isolated-user guard; helper/native test body unchanged.
- Existing current combat65/65,exit0: right-click parry across weapons, native attributed protection/cooldown cleanup, heldJ actual contacts, existing prop collision assertions.
- Opening practice66/66,exit0: full hands-on basics, native sample wave, safe batch/whole-room aggro, checkpoint/death/disk state/no duplicate rewards/legacy progression preserved.

Selected total300passing assertions, no failed assertion/SCRIPT ERROR/non-shutdown ERROR. Final source/trial9changed runtime/testfiles and21dependencies match SHA256. Native fixture screenshots supplement, not replace, the HP/state/timing checks. Controlled fallback case duplicates a native actor animation library without hurt clips locally; source art is unchanged. Some enemy lethal checks use controlled attributed damage rather than a natural combat run.

## Boundaries and remaining limits

Affected gameplay users: shared EnemyCharacter fallback/stun/death processing; Skeleton Warriors/Mages and users of skeleton.gd; shared Arcane Wizards/Necromancer/legacy Executioner receiver; legacy crab FSM hurt/dead. Boss explicit commitment, Player iframes, input/weapon contact rules and existing tutorial/map/save/checkpoint resources are preserved. Direct user authorization covers this bug fix; it is not independent Duy/Bao/reviewer sign-off.

Existing BattleFX invalid-UID path fallbacks, cheat-menu anchor warning and occasional native same-state FSM print remain; exact final diagnostic lines in results.json. Historical fixture/setup failures and corrected assumptions are in fixture-history.txt and archived logs, excluded from acceptance. The old full weapon_combo suite remains outside this task; only unchanged helper methods are reused. Natural campaign/balance/performance, arbitrary contact/range/occlusion combinations, physical devices/controllers/touch/Web/export and independent user/reviewer acceptance remain unverified. Existing combo-end cooldown remains; clicks before it expires were not redesigned here.

No generators, production saves/settings, hand-edited/discarded source cache, publishing or commit/push. Incoming N190–N197 maps/UI/tutorial/AI prefab tuning and Editor-managed caches/UIDs preserved. Restart an already-running game to load repaired scripts.

## Artifact guide

manifest.json describes every artifact. results.json contains actual lane counts/exits/diagnostics; first-hit-metrics.json records40direction/weapon results including native strike indices; hashes.json and dependency-hashes.json identify tested source; invariants.json proves unchanged Player contact code. Before snapshots retain exact incoming source. Raw baseline/history/final logs separate failed experiments from accepted final runs.
