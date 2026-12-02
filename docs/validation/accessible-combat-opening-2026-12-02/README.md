# N151/N152 controlled gameplay evidence — 2026-12-02

Successful tests run in disposable `%TEMP%/ArcanaMeleeN124`, explicitly configured for custom user directory `ArcanaAccessibleN151`. Engine4.7.2, rendered Compatibility/OpenGL3 AMD760M. Guard replacements in old fixture copies only; source regression tests unchanged. Fixture saves remain isolated; see main validation ledger for first aborted pre-isolation startup caveat.

Final logs:
- n151-combat-final.log:64/64 rendered; nearest/behind/eligibility, eight real expanded contacts, body facing, per-strike lock/reacquisition, tap/hold and actual auto-aimed thrown damage.
- n151-melee.log:76/76 rendered, normal contact/dash/input/pointer fallback.
- n151-mobile.log:33/33 headless actual touch adapter + Player.
- n151-tactics.log:39 assertions,0 failures headless enemy/boss behavior.
- n151-range.log:147/147 rendered weapon/visual/shape/enchant lifecycle.
- n151-n152-waves.log:371PASS, WAVE_FAILURES=0 actual basement waves/gates/rewards/teardown.
- n152-opening-complete.log:22/22 rendered actual B1 onboarding and physical walk through exit.
- n151-n152-import-final.log:isolated final import, exits0.

Historical logs retain isolation-guard abort, eight reproduced stale body-facing failures and initial onboarding fixture wrong API; final logs supersede these. Existing shutdown resources/ObjectDB, vendor UID and anchor diagnostics remain, not silently accepted as solved. No physical phone/Safari/Web or natural campaign/reviewer acceptance.

Images: opening-arrival/practice/exit-wayfinding show final world boards, 3D bullseye and props; combo-accessible-red-arrows shows red marker; combo-accessible-diagonal is a controlled pose (not proof of slash timing); combo-range-sword-right shows rendered enlarged ground slash. Exact assertions prove timing/physics. See specs/001-integrate-basement-stage/validation.md for full scope/limitations.

N153/N154 final override: n153-proximity-final.log28/28 verifies5m reveal/6m hide. n154-information-box-final.log31/31 is the current final onboarding implementation: one complete no-leg context box reused at three anchors, proximity/content/actual Player milestones/exit/pause/progressed arrival. info-box-arrival/practice/exit.png are final screenshots; earlier opening-*.png show superseded physical boards and remain historical evidence. Combat/regression logs remain current (no further combat edits). Ledger recovery/integrity and full per-file manifest in implementation-record.txt and cumulative ledger. All phone/Web/natural usability/independent review limits remain.

N155 is current final: n155-concise-context-final.log33/33; concise-welcome/dummy/exit.png show short distinct context boxes (combat directly above dummy). At most6 core lines;5m reveal/6m hide. Practice-only bar/label no longer obscure combat text. N154 info-box-* dense guide screenshots/log are historical superseded presentations.
