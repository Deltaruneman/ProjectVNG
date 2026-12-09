# N171 — Three SP per level (2026-12-02)

Implemented direct user request within Bao progression/skill UI ownership. SKILL_POINTS_PER_LEVEL now3. Existing GameManager reward loop and HUD level notice consume the constant; character-page title/description updated to3SP. Starting budget remains3SP; no retroactive grant or save-schema change. Prior level gates/evolved-size changes preserved.

Actual Godot4.7.2 Compatibility/ANGLE AMD780M rendered economy/combo regression:65/65,0 failures,exit0. Multi-level EXP overflow from starting3SP produces9SP atLv3; one level produces total6SP and does not bypass the Lv3 second-skill gate. Actual commerce/save/combo/skill-book checks pass. Final log has zero SCRIPT ERROR/ERROR/FAIL. Production source/trial2/2 hashes equal; economy guard adapted only in temporary copy to fresh N171 save/settings directory. git diff --check passes (newline conversion warnings only).

Known existing vendor UID fallbacks/anchor warnings remain; no new runtime errors observed. Natural full-campaign balance, Web/mobile and independent review not performed. No real-save test, source cache editing, generators, Web rebuild, commit/push. Incoming engine-generated tests/skill_tree_level_check.gd.uid preserved.
