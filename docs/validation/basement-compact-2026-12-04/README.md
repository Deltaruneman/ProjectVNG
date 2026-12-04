# N190 — Compact Basement


### N190 final map state — implemented and controlled-runtime verified (2026-12-04)
Compact main-preserving exploration: one mixed optional wave +nearby B1 lever/B2 two seals, adjacent vault clues/boss walls, explicit post-victory F shortcut, next-main-objective/gold cue. First B1 combat footprint768->384m2 with tighter trigger/spawns/decor. Existing main story/room/boss/checkpoint/reward IDs retained. Incoming181painted floor/64wall changes and7wall removals compare exactly true.
Final native assertions: 788passing, all final lanes0failure/0SCRIPT ERROR; compact182, edit/safety19, Slime71, waves501, story15. Native default8speed measured junction->room2.2s B1/3.5s B2; fight-to-mechanism connector1s each, including fixture overhead. These are local measured routes, not a human next-door-recognition or fun study. Disk-save/death/partial seals/unique loot/shortcuts/main exits checked.
Historical parse/helper/blocked endcap/incorrect secret-gate-open assertion/fixed-step timing units, interrupted D: disconnection, old stun timing/late spawn-spacing observations and Dialogic synthetic interruption race recorded separately. Final source behavior has not been accepted by independent reviewer; natural fullcampaign/difficulty/performance/devices/Web remain unverified. Existing UID/anchor/shutdown diagnostics remain. No shared Player/AI/GameManager/inventory/save-format edits for N190; no original library/generator/cache hand edit, production saves/export/commit/push. N191/N192 review UI/combat work remains pending and authorized separately.

Sources: https://www.guardiantales.com/?lang=en and https://www.nintendo.com/us/store/products/guardian-tales-switch/ . They establish environmental interaction/hidden-path inspiration; exact room sizes/times are local decisions.

Final lanes and actual timing in results.json; source snapshots/layout-scope/incoming-invariants preserve before and incoming edits. Old loop fixtures archived and shared helpers extracted; active test entry point now targets compact layout. Independent human playtesting still needed to establish readability and subjective combat quality.


## Superseded mechanism and final integration
N193 replaces the former F-only lever/two seals with authored crate puzzles (B1minimum4pushes, B2minimum9). N194 adds the hinged native reward chest; N195 moves area names to lower-left HUD. Current total1444passing focused/integration assertions and limitations, exact manifest and source/trial hashes: [current review record](../review-usability-2026-12-04/README.md). Historical N190182/788 results above document that earlier version; they do not establish the new crate solution or new HUD.
