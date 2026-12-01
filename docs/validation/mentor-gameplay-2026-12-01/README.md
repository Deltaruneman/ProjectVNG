# Mentor gameplay validation — 2026-12-01

Final passing evidence:
- melee_feel_check-rendered.log: 78/78, real cursor/camera and melee contact/buffer checks.
- headless.log and mentor_gameplay_check-rendered.log: 68/68 each, farm persistence/rewards and actual scene cover/player/enemy routing.
- mobile_mentor_check-rendered.log: 18/18, real Player plus simulated touch adapter hold/charge/cleanup/layout.
- basement_wave_check-rendered.log: 371 PASS lines, WAVE_FAILURES=0, six-room wave progression/gates/rewards.
- progression-regression.log: 61 checks, zero failures.
- mobile-web-run.log and mobile-web-results.json: 4/4 Chromium emulation profiles, real exported touch script/scene/images with Player/CameraRig stubs; Android/iPhone visibility and actual two-touch joystick+jump/release; desktop/touch laptop hidden. Not physical phone or Safari verification.

Screenshots: combo-mobile-mentor.png shows actual Player HUD/control integration in a controlled test camera. mobile-web-android.png/mobile-web-iphone.png show the isolated exported component. mentor-timing.png/mentor-harvest-result.png show farm UI; mentor-cover-b1.png/mentor-cover-b2.png show existing scene assets. combo-n124-melee.png records melee fixture. The blank background of the Web smoke is intentional; this is not a game build.

Historical development evidence is retained: mobile-headless.log (old charge setup failure), routing-debug.log (old stuck-enemy failures), mobile-web-diagnose.log (exploratory exporter run and cleanup diagnostics), and earlier *-errors.log files. Final *-rendered-errors.log files accompany current native runs, except melee uses melee_feel_check-errors.log from its matching run. Historical failures are superseded, not silently counted as passing.

Known vendor UID fallbacks, CheatMenu anchor warnings and shutdown ObjectDB/resource-in-use diagnostics remain. Full game Web export/hosting, physical phone performance, Safari, natural campaign balance and independent owner acceptance are not verified.

Reproduce browser smoke with Node and Playwright available: set MOBILE_CHECK_PLAYWRIGHT to the Playwright package directory if not on Node's module search path; optionally set MOBILE_CHECK_WEB_TEMPLATE to an installed no-thread debug Web zip; run node tests/mobile_web_smoke.cjs <Godot-console-executable>. The fixture creates ArcanaMobileWebN128 beneath the OS temporary directory, exports a small PCK and serves only loopback. Windows Edge must be installed. No production saves or export paths are used.
