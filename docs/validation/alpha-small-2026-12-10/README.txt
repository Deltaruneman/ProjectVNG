Alpha small fixes: Merchant sell empty state, Garden seed choice, Castle F1 East
Date: 2026-12-10. Branch: build3. Baseline HEAD: f7ea19f16ddfec13cb778c1da8ff49948aa5d148.

This is an isolated Godot 4.7.2 Compatibility test, not a full campaign playtest. A disposable project copy used separate APPDATA/LOCALAPPDATA, a custom user:// directory and a fixture save. The source .godot cache, real user save and pre-existing working-tree changes were not edited for these tests. source-hashes.json confirms identical runtime source/trial file bytes.

Final rendered results (1280x720): garden-render.log reports ALPHA_SMALL_GARDEN_RESULT 21/21 FAILURES=0; castle-render.log reports ALPHA_SMALL_CASTLE_RESULT 11/11 FAILURES=0. Both processes exited 0. Final headless runs also passed 21/21 and 11/11. The four PNGs were visually inspected. The empty Sell grid stays blank and retains right-hand detail. Seed options show full-width names and counts rather than 20 px strips; no harvest statistic appears. Castle East remains barred while the foot gate opens after simulated boss clear.

Garden fixture uses existing merchant/seed store and Inventory-facing garden_farm_v1 stock. It checks empty Sell and tab reopening, final-item sale confirmation/cancel/gold/UID/focus, seed purchase, actual F on plot, two crops, cancel, one-seed spend, repeat guard, exhausted stock and no-seed message. Castle fixture loads actual Castle, invokes the existing boss room _complete(true) for a simulated victory, checks East/foot gate before and after, uses actual F stair interaction to F2, then reloads.

Files: garden-fixture.gd.txt and castle-fixture.gd.txt are trial-only checks. garden-render.log/castle-render.log are final assertion logs; the corresponding *-errors.log retain diagnostic stderr. alpha-merchant-empty.png, alpha-seed-menu.png, alpha-castle-before.png and alpha-castle-after.png are runtime captures. source-hashes.json is the production/trial parity record.

History: initial Garden render failed 2/21 on 20 px seed buttons and old Buy-grid minimum size; the production layout fix made final 21/21. An earlier Castle render failed 2/11 because the existing Skill Tree popup paused the synthetic post-boss test; closing that popup in the trial fixture made final 11/11, with no production change for that test issue. The first disposable import lacked UID/class caches; copying them into the trial resolved transient resource parsing. Final logs still show vendor UID fallback and Godot shutdown texture/font RID, ObjectDB and resource-in-use diagnostics. No final Script/Parse Error was observed.

Not verified: natural boss combat, human keyboard/controller focus navigation, full campaign and real-save Continue. No reviewer or owner acceptance is claimed.
