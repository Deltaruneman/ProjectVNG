# N129 mobile directional controls — evidence

Final checks: final-rendered.log34/34 (Player + actual viewport multitouch); melee-windowed.log78/78 (real OS cursor/combat); mobile-web-results.json and web-run.log4/4 (exported real controls, stub actors, Chromium device emulation).
Historical checks: headless.log26/34 had fixture coordinate injection errors; headless-local-input.log34/34 corrects them. rendered.log34/34 predates pressed-texture correction. melee-rendered.log74/78 was a hidden helper run whose four OS pointer failures pass in the normal windowed run without gameplay/fixture changes.

Native reproduction: disposable project copy with config/use_custom_user_dir=true and config/custom_user_dir_name="ArcanaMeleeN124". Run Godot with --path <copy> --rendering-method gl_compatibility --rendering-driver opengl3_angle --windowed --resolution 960x540 --scene res://tests/mobile_mentor_check.tscn (or melee_feel_check.tscn). Do not target production saves or tracked project cache.
Browser reproduction: node tests/mobile_web_smoke.cjs <Godot-console-executable>, with MOBILE_CHECK_PLAYWRIGHT pointing to Playwright and MOBILE_CHECK_WEB_TEMPLATE pointing to web_nothreads_debug.zip when needed. Exports disposable ArcanaMobileWebN128, serves loopback only.

Screenshots are controlled fixtures. Physical phones/Safari, natural campaign/menu usability and full-game Web export/performance remain unverified. Known vendor UID/anchor and shutdown resource diagnostics remain; no independent reviewer acceptance.
