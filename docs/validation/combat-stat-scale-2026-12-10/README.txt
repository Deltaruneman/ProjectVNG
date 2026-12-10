Combat stat scale and floating damage — 2026-12-10

Implemented:
- Shared x10 display units for HP, damage, shield, healing, item/enchant/evolution bonuses, character skill descriptions and live skill damage.
- Fresh Player normalized maxHP10 displays100/100; former base5 is intentionally doubled per explicit user choice. Other combat values/formulas stay normalized. Times, ranges, speed, percentages, rage, stamina and save schema unchanged.
- Red Player/gold enemy actual HP-loss feedback, floating/fading0.85s, world-projected sprite-top anchor, independent of actor deletion, capped64labels including same-frame bursts. Initialization, heals, invincibility, parry and fully absorbed damage emit none. Partial shield absorption and lethal overkill display actual HP loss. Poison direct health subtraction adds matching feedback without changing infection/death rules.
- Existing saves keep absolute normalized HP (e.g.2.5 displays25); Continue does not automatically heal to new100capacity. No production saves touched.

Reproduce:
PowerShell: Set-Location D:\VNG\ProjectVNG
& ./docs/validation/combat-stat-scale-2026-12-10/run-checks.ps1 -Lane Headless
& ./docs/validation/combat-stat-scale-2026-12-10/run-checks.ps1 -Lane Scale
& ./docs/validation/combat-stat-scale-2026-12-10/run-checks.ps1 -Lane Tree
& ./docs/validation/combat-stat-scale-2026-12-10/run-checks.ps1 -Lane Health
Runner reuses the existing disposable project recorded in trial-paths.json; Setup creates a fresh disposable copy if needed. All source gameplay scripts/UI/scenes/tests overlay before each lane. Source project not launched. Private APPDATA/custom user directory; engine Godot4.7.2 Compatibility/ANGLE for rendered lanes. Window hidden. Logs/OSexit retained per lane.

Observed final results:
- Headless actual Player/enemy/HUD:35/35,0failures,OSexit0.
- Rendered same fixture:35/35,0failures,OSexit0; actual input-triggered melee, halfHP hit, full/partial shields, parry, invincibility, colors, rise, pause, actor deletion, expiry,100hit burst64cap, hidden/offscreen suppression, shieldHUD, maxHP upgrade, poison tick, inventory details, actual private checkpoint save/load included.
- Existing actual skill-book/progression/current-skill scaling fixture updated solely for x10 expected descriptions:125/125,OSexit0.
- Existing actual maxHP purchase/capacity/respec fixture updated for displayedHP:10/10,OSexit0.
- Rendered total170 assertions; optional headless35 duplicate behavior assertions. No Script/Parse/Compile/Shader Error in final four native logs. Existing vendor UID text-path fallbacks, cheat-menu anchor warning and shutdown GL/font/ObjectDB/resource leaks remain; not introduced/fixed by this scope.
- Sixteen source/trial SHA256 pairs match. Source project.godot, uid_cache.bin and scene_groups_cache.cfg unchanged from baseline. git diff --check passes, pre-existing CRLF normalization warnings only.
- Inspected final rendered received red5 with95/100HP; gold10 above actual struck dummy; selected armor shows+20HP while summary ATK10/max110. Captures are the actual viewport size2880x1800 (OS/window stretch), despite requested resolution1280x720. Portrait/physical phone not tested.

Limitations/review:
Natural full-campaign balance, all enemy attacks/bosses, physical mobile/Web/Safari/export/performance and independent owner/reviewer/art acceptance unverified. Historical fixtures pinned to former fiveHP balance were not run/rebaselined; focused new fixture records the user-authorized100HPbaseline. Boss numeric amount remains hidden by existing presentation policy; its prepared text uses the same display conversion. Existing saves keep normalized absoluteHP, not percentageHP; no migration or automatic heal. No generator/source cache hand edits/production-save/commit/push. No teammate sign-off claimed.

History:
Initial read attempts hit sandbox path/cwd restrictions; approved shell access succeeded before implementation. Initial30/30 fixture passed headless/rendered, then extended to cover poison, native inventory and actual checkpoint JSON round-trip; final35/35 supersedes30/30 output. No failing implementation/runtime lane occurred. Prior screenshots/logs from other tasks are untouched.
