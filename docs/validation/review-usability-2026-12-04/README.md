# N190–N195: Basement và review gameplay

Implemented in the shared checkout; no commit/push or independent reviewer acceptance. Current native checks: **1444 passing assertions**, zero failed assertions and zero SCRIPT ERROR in the selected lanes below. These are controlled native fixtures, not a natural full-campaign or human fun/difficulty acceptance.

## Final behavior

- Basement retains the main route/checkpoints/story/boss/reward IDs. B1 first combat floor is24x16m instead of32x24m. Optional content clusters one mixed wave, a nearby crate puzzle, concealed rewards and the preserved secret boss, with an explicit F return to the main junction. Gold route cue/objective updates after rooms clear.
- B1 crate puzzle requires at least4pushes around a wall; B2 requires at least9pushes with two crates and a shared top passage. F pushes from the adjacent side; facing disambiguates two nearby crates. Native moving colliders, green reset, undo and two requested hint levels. Partial boards survive death/disk saves; old completed annex flags restore solved boards and old opened chests cannot pay again. Older unfinished simple-seal state has no equivalent new board and begins the new puzzle at its initial configuration.
- Inventory pins equip/use/quick-slot buttons above independently scrolling text, reflows item columns, explains Q versus in-bag use and keeps explicit Close/Esc. Noto Serif headings/Noto Sans body have Vietnamese glyph coverage. A reproduced panel-height feedback loop is fixed by re-laying out after container minimum-size/width changes.
- Right-click is parry. Nonlegacy weapons use the neutral body and their real equipped guard pose, preserving the parry window/success/cooldown. J explicitly selects keyboard aim context; holding J repeats existing attacks. Native contact feedback already exists and was exercised, not replaced or advertised as new.
- Real imported furniture bounds exposed undersized prison-bed, research-desk and archive-box colliders. Only those two shared layout prefabs were corrected. Foxy pivot, slash/ice shield, attack damage/AI logic and incoming enemy tuning were retained.
- Floor-clear reward chests now use the existing KayKit wood/iron3D model, smoothly hinged lid, restrained light/shadow and existing chest-open sound. Same save-before-animation roll,0.45s opening, pending pickups and unique IDs. Old Sprite3D stays hidden for callers; this applies to all users of FloorClearChest, including Castle.
- Room/area names now occupy a stage-local lower-left HUD above the hotbar. Basement B1/B2/B3, Castle ground/upper floor, Castle B2 and summit are wired. Existing combat bounds are reused; saved AreaNames nodes expose display_name/custom bounds/visibility. Hidden names do not leak before reveal, floors remain distinct and old HUD frees on transition. World name tags were removed; F/puzzle/mist/action hints remain beside their objects. Paused menus/talk/death/loading hide the name.

## Selected native validation

| Scope | Passing | Evidence |
| --- | --- | --- |
| Compact map, puzzles, secrets, bosses, return, checkpoint | 213/213 | [log](basement_compact_check-accepted.log) |
| Crate solving, greedy order, undo/reset, death/save, native chest F | 127/127 | [log](puzzle-accepted.log) |
| Scene editing and fall/boundary safety | 19/19 | [log](editing-final.log) |
| Two-phase Demon Slime mechanics/HUD | 71/71 | [log](slime-final.log) |
| Native finite waves and spawn accounting | 501/501 | [log](waves-final.log) |
| Story/main transitions | 15/15 | [log](story-accepted.log) |
| Inventory visible actions and Vietnamese glyphs | 14/14 | [log](ui-revised.log) |
| Equipped parry, held J, native furniture collision | 65/65 | [log](review_combat_check-final.log) |
| Inventory potion/enchant/footer/Esc regression | 59/59 | [log](inventory-footer-accepted.log) |
| Legacy weapon grip/parry pose | 80/80 | [log](parry-pose-final.log) |
| Hinged chest visual/reward check | 4/4 | [log](chest-accepted.log) |
| Lower-left area HUD and six-stage lifetime/floor checks | 45/45 | [log](area_name_hud_check-accepted.log) |
| Castle B2 rooms/secrets/return regression | 203/203 | [log](castle_b2_rooms_check-accepted.log) |
| Native 30-second stairs, pause/cancel/arrival regression | 28/28 | [log](castle_b2_check-accepted.log) |

Isolated native rendered Compatibility/ANGLE on AMD780M; actual viewport events, movement/physical barriers, native damage/waves, F interactions, death/checkpoint and disk read where named. Scene-edit fixture actually saves/reopens copied scenes. Window resizing is desktop landscape/square/portrait, not real phone testing. Independent push BFS: node tests/box_puzzle_reference.cjs →4pushes/15explored states and9pushes/72explored states. JSON fixture records the corresponding physical-walk solution.

## Evidence and editing

- [Room name HUD](area-name-basement-landscape.png), [portrait](area-name-basement-portrait.png), [Castle](area-name-castle-portrait.png).
- [New chest](chest-new-closeup.png), [open](chest-new-open.png), [inventory](after-review-ui-1280x720.png), [portrait inventory](after-review-ui-720x1280.png).
- [B1 puzzle](puzzle-b1.png), [B2 puzzle](puzzle-b2.png).
- Exact file/purpose inventory in manifest.json; source/trial hashes in hashes.json; retained incoming-cell/project/unchanged other-stage GridMap evidence in incoming-invariants-final.json. Asset provenance/license files in asset-provenance.json and assets/fonts/Noto/SOURCES.json.
- Edit docs/basement-expansion-editing.txt and docs/castle-b2-editing.txt guidance. Names are editable at AreaNames/<region>/display_name; source_bounds uses current BoxShape3D Trigger bounds. For another shape, use local region_size/position instead.

## History, diagnostics and limits

Earlier N190182/788 total checks used the simple lever/two seals. N193 replaces those, retaining compact geometry, identities and the two secret bosses. Historical results remain in ../basement-compact-2026-12-04; current results above supersede old mechanism assertions. Initial map/fixture parse/endcap/timing fixes, interrupted D: mount, header-only runner and Dialogic synthetic-cancel race are archived there.

UI baseline12checks reproduced4failures from hidden actions. First UI font import ran before imported font data; a subsequent runner correctly rejected an accidentally empty custom-user-dir override before touching saves. The accepted trial was explicitly isolated again. Combat first runner used an invalid PackedByteArray.hash fixture call; later snapshots sampled parry one physics update too early and exposed keyboard mode selection; both were corrected. First crate runner assumed walking-push auto-follow, then exposed ambiguous F between two crates; real walking and facing arbitration now pass. A new typed Array assignment was corrected before acceptance. Initial compact re-run walked through new board walls/room edge; the fixture now follows the real doorway. Removing copied skirmish resource UIDs prevents collision with old resource identities.

The historical weapon-combo-final lane failed26of157 and called a removed private API. It expects hold-to-charge, older airborne strikes and old FX APIs, whereas current HEAD uses hold-to-repeat and current attacks. No production weapon_attack.gd change was made in this task; temporary guard widening was reverted. It is **not counted as passing**, and that legacy suite still needs synchronization before it can serve as a complete combo regression. Current five-form actual right-click guard, real held-J contacts, cleanup and80legacy grip/parry checks pass.

Existing BattleFX UID path-fallback/cheat-menu anchor warnings and shutdown ObjectDB/resource diagnostics remain; lane-specific counts are in results.json. No selected lane SCRIPT ERROR or non-shutdown ERROR. Source editor PID9212 stayed open. Managed .godot/uid_cache.bin and scene_groups_cache.cfg changed during normal indexing and were retained, never hand-edited/discarded. Normal .uid/.import sidecars are recorded separately.

Incoming181floor additions/changes,64wall additions/changes and7wall removals all compare preserved. Incoming project settings compare unchanged except the declared GUI theme. Incoming enemy scene tuning, NPC art/docs and output files were not authored or cleaned up by this task. No original Basement/library generator, mesh library edit, production-save/settings verification, export/publication/commit/push.

Subjective combat enjoyment, newcomer orientation/difficulty, arbitrary future map redesign, natural full campaign/balance/performance, controllers, real mobile/touch/Web/Safari/export and independent teammate acceptance remain unverified. Furniture tests cover the measured instances, not every possible future prop. The final summit content remains the user's deferred separate design.

## Primary references

[Guardian Tales reset/box-puzzle support](https://gdtsasia.zendesk.com/hc/en-us/articles/54680037320601-Stuck-on-a-level-or-quest-now-what), [GDC puzzle-design session description](https://gdcvault.com/play/1013851/Puzzle-Writing-Best), [Nintendo developer interview](https://www.nintendo.com/en-gb/News/2024/September/Ask-the-Developer-Vol-13-The-Legend-of-Zelda-Echoes-of-Wisdom-Chapter-2-2659795.html). These inform clear local rules/experimentation/recovery, not copied levels or official ProjectVNG measurements. [Noto Sans](https://github.com/google/fonts/tree/main/ofl/notosans), [Noto Serif](https://github.com/google/fonts/tree/main/ofl/notoserif) supply OFL1.1 fonts. Existing sound terms checked at [TomMusic's own listing](https://tommusic.itch.io/free-fantasy-sfx-and-music-bundle); local KayKit License.txt records CC0 for the model.
