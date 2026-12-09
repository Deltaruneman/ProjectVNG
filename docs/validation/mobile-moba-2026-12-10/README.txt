Mobile MOBA HUD/context buttons — 2026-12-10

Implemented in Bao-owned UI presentation only, by direct user request.
Bottom-center dock: pause, bag, skill tree, quick item, expand.
Lower-right larger ATK; two equipped actives and ultimate on an arc; dash below-left.
Portrait reserves a bottom dock band above screen edges.
MANG and DUNG visibility overrides expand: absent targets stay hidden.
MANG uses the existing PlayerCarryState target finder in idle/run or the actual held object; hidden during automatic stairs.
DUNG follows enabled current InteractiveArea3D overlap/eligibility, the current farm's actionable F: prompt, recoverable landed-weapon eligibility, or existing automatic-stair cancel.
A UI-only weak-reference index tracks initial and dynamically added/freed area/farm sources. No map/enemy/player gameplay implementation, InputMap, stats, save schema, autoload or generator changes.
Native touch actions release on relayout, pause/control loss, and existing lifecycle interruptions.

Authoritative final validation:
Godot 4.7.2 native Compatibility/ANGLE, actual Player/HUD/weapon state machines and touch dispatch; disposable project in trial-path.txt with unique private user directory of the same basename. Source cache was copied read-only; runtime did not write production saves or source cache.
native.log/native-console.log: MOBILE_MENTOR_RESULT 152/152 FAILURES=0.
Process ended; detached launch did not retain native OS exit code.
Seven runtime source/trial SHA256 pairs match; fixture differs only in allowed private-user guard (source-hashes.json/results.json).
Five sizes: 480x270, 844x390, 720x720, 390x844, 540x960. Every button including hidden/expanded context positions and expand itself is in bounds, separated and clear of the joystick.
Existing desktop absence/hotbar, touch movement, off-center auto aim, held ATK, manual drag, multi-finger ownership, cancel/menu/pause/focus cleanup and icon/cooldown/form regression passed.
New checks: dock/arc, quick-item availability, native expand/throw, relayout release; actual bag/book/pause open-close; real mushroom pickup/hold/charge/release throw and pause; actual interaction enter/leave/dispatch/disable/free; actual farm empty/growing/ripe plot and merchant; actual dropped weapon vs airborne; native stair cancel.
Final collapsed/expanded landscape and portrait plus context-use/carry screenshots captured. Selected images visually inspected; no MANG/DUNG in ordinary play, context controls appear only in their relevant captures. Fixture background is a controlled test floor, not campaign acceptance.

History (retained, superseded):
native-first*: 128/128 layout-only before user context refinement.
native-context-first*: 136/145; fixture pressed carry before previous attack finished and tested menus/physics while book was still transitioning.
native-context-timing*: 141/145; carry wait fixed, book still owned pause.
native-context-deferred*: 146/147; context/menu checks passed after waiting for actual book close; held-carry assertion ran before deferred FSM transition completed.
native-context-complete*: 152/152 after proper state waits and actual carry throw/stair checks; preceded the final explicit hide-carry-during-stairs guard.
native*: final exact production UI 152/152. Only fixture timing/state setup changed for historical failures; do not treat earlier failed assertions as acceptance.

Diagnostics/limits:
Vendor resource UID text-path fallbacks, cheat-menu anchor warning, fixture same-state warning and shutdown GL texture/font/ObjectDB/resources-in-use diagnostics remain; no final Script/Parse/Shader Error. Shutdown diagnostics are retained rather than silently removed.
Farm adapter reads the existing canonical F: actionable hint; changing/localizing that farm prompt contract requires updating the UI adapter.
Physical phones, Safari/WebKit, safe areas/notches/home indicator, natural campaign ergonomics/balance, full-game Web export/performance and independent aesthetic/owner/reviewer acceptance remain unverified. No export/upload/commit/push.
Reproduce: use tools/run_visual_trial.ps1 -PrepareOnly; update only copied fixture private-user allowlist to returned customUserDir, then run returned Godot with --path <trial> --rendering-method gl_compatibility --resolution 1280x720 res://tests/mobile_mentor_check.tscn. Captures are written under that private user directory.
