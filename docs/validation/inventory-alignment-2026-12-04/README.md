# N196: Inventory alignment repair

Implemented in the shared checkout; no commit/push or independent reviewer acceptance.

Final native rendered checks: **207 passing assertions** (alignment134, potion/enchant/footer59, stage equip/use/Close/glyph14); all three final exits0 and no failed assertion or SCRIPT ERROR.

The real title strip is now a padded header row. Grid cells are uniform88x88; icon/caption/count coordinates follow the cell bounds. Text/actions/tabs/key hints are centered with adequate insets; the duplicate tab tooltip is removed. Equal-height equipment labels keep Q from moving only the consumable cell downward. Slightly tighter loadout spacing shows all stats without scrolling. Long captions use ellipsis and the right detail area retains the full name.

## Validation conditions

Godot4.7.2 native GL Compatibility / ANGLE AMD Radeon780M. Existing disposable project at C:/Users/BaoHo/AppData/Local/Temp/ArcanaVisualTrial-8b43ebc038cc4c6597d86c6588e3e784, isolated user dir ArcanaWaveN87CompactN190; per-fixture saves. Source UI matched the initial before snapshot before copying changes. Source/trial hashes for the changed UI and two new fixture files match. Shared theme/art/assets/input/gameplay/save code were not edited. Incoming N191 pinned actions/Vietnamese fonts remain.

Alignment fixture covers consumables/equipment/farm at1280x720,1836x935,720x720,720x1280, full loadout/stats, title/balance/Close bounds, equal grid squares, child containment, centered icons and button labels, Q-row alignment and pause release. Existing footer fixture verifies actual mouse potion use/rejection/repeat, native cheat-to-enchant, gold spend/stale rejection/feedback, resize and Escape; existing review fixture checks actual stage equip/use/Close with a long Vietnamese description and glyph coverage.

Baseline source reproduced84failures of98assertions. An intermediate strengthened row-equality fixture failed6/122 due0.5logical-pixel allocation for odd-width rows; final loadout comparison permits<=1logical pixel in width while preserving matching top/height, and grid cells still require identical square bounds. Later loadout visibility check passes. Historical runs are retained separately, not counted as acceptance.

## Artifacts

See manifest.json for every artifact and its purpose, results.json for final per-lane results/diagnostics and hashes.json for source/trial equality. baseline-1836x935.png is pre-fix. consumables-1836x935.png is the final comparable image; all12page/size captures are final. Final landscape, portrait, equipment/farm captures inspected.

## Limits and existing diagnostics

Controlled native desktop fixtures establish these bounds/interaction checks; physical devices/mobile/touch/controller/Web/export, natural campaign and independent user/aesthetic acceptance are unverified. Existing BattleFX invalid-UID path fallbacks and cheat-menu anchor warning remain; exact final diagnostics are in results.json. No final script error. Temporary D: disconnect caused OS433 and delayed preparation; recovered before source copy/hash checks. First interrupted fresh trial was not used. No source cache hand edit/discard, generator, production-save/settings write, publication, commit or push. Already-running game needs restart to reload the changed autoload.
