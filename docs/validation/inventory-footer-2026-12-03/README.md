# N179 — Inventory action feedback/footer (2026-12-03)

Direct user bug report; Bao-owned UI only. Initial working tree was clean. No teammate/reviewer acceptance inferred.

## Cause and change

InventoryMenu's footer HBox gave all spare width to shortcut_hint. Its wrapping status Label had no horizontal expansion, resulting in a 1px allocation. Success/rejection text wrapped one character per line, increasing footer height and reducing the action scroll area; the stale enchant rejection increased the whole landscape panel height from508 to758 logical pixels. The actual baseline mouse flow reproduces potion success at207px footer height, full-health rejection186px, enchant success333px and stale enchant rejection627px.

ui/inventory_menu.gd now shares spare horizontal space between status and shortcut_hint (438px each in this fixture). Both use vertical center sizing to keep shortcut boxes compact. Feedback stays fully readable; final footer20px, status18px; panel924x508 at landscape. No item rules, enchant prices/offers, save schema, cheat routing, input bindings, other owner systems or production caches changed.

## Verification

Prepared a disposable copy using tools/run_visual_trial.ps1 -PrepareOnly. Trial C:/Users/BaoHo/AppData/Local/Temp/ArcanaVisualTrial-f6c7154460754eab8376f8c7ded5d059; isolated custom user directory with the same name under AppData/Roaming. SaveSystem uses user://inventory-footer-fixture.json. Source cache copied read-only and never hand-edited; no editor import/generator/production-save access.

Ran Godot4.7.2 console executable with --path TRIAL --rendering-method gl_compatibility --resolution 1280x720 --log-file LOG res://tests/inventory_footer_check.tscn. Actual Player scene, actual autoload InventoryMenu/child CheatMenu, viewport mouse motion/press/release through push_input with local coordinates. Initial desktop window is1920x1080 because existing GameSettings applies its default; fixture then resizes actual window to1280x720,720x720,720x1280 and1280x720. This is native resize coverage, not a mobile browser/device test.

- Historical footer-baseline*: initial fixture used Input.parse_input_event without viewport-local motion; clicks did not activate.33/59,26failures. These action failures were fixture errors and are not accepted bug evidence.
- Corrected footer-baseline-input*: same final fixture before production fix;30/59,29failures,exit1. Real consumable success/rejection/repeats and cheat-to-enchant clicks activated; geometry assertions reproduce reported regression. All three enchant clicks succeeded after the fixture scrolled to the buttons, while the scroll area became too small and the menu geometry failed. Exact stdout retained.
- footer-final*: same fixture with final production change;59/59,0failures,exit0. Actual potion heals and decrements inventory; full HP rejects without consumption; repeated uses; actual cheat button opens enchant; three purchases spend gold and refresh choices; stale choice rejects; all feedback/shortcut/panel/action-area assertions pass across native landscape/square/portrait resize; Esc releases pause.
- Four final screenshots saved; enchant success, potion rejection and portrait enchant screenshot visually inspected. Status fits, guide chips compact, actions accessible. Existing portrait menu stays narrow and tall; no mobile layout redesign.
- git diff --check passes; existing CRLF normalization notices only. Final production script and test/scene hashes compared between source and trial.

Known existing diagnostics also present before fix: vendor BattleFX invalid UID fallback warnings, CheatMenu opposite-anchor sizing warning,3 ObjectDB instances and1 resource still in use at engine shutdown. No SCRIPT ERROR or new runtime error; shutdown resource ERROR is retained, not represented as clean shutdown.

Physical phones, touch/Safari/Web exports, natural full campaign and independent review remain unverified. No Web build/publication, commit/push, map/generator/source-cache edits. Manifest lists every included path and purpose.