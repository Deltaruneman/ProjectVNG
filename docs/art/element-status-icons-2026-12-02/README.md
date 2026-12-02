# Elemental marks and current status icons — N161

Generated with the built-in image_gen tool, one call per asset, transparent_background=true. Exact prompts in prompts.json; original generated paths and workspace destinations in outputs.json. Eleven standalone1254x1254RGBA PNG proposals, copied byte-for-byte without resizing/cropping/thresholding. All viewed inline after generation for subject, color, silhouette, text absence and distinguishing effects.

Open preview.html for a gallery with24/32/48CSS-pixel previews using original images; this gallery was statically checked, not claimed browser-playtested.

| File | Meaning/source |
|---|---|
| mark_wind.png | Ấn Phong |
| mark_fire.png | Ấn Hỏa |
| mark_ice.png | Ấn Băng |
| mark_lightning.png | Ấn Lôi |
| buff_attack.png | Tăng công |
| buff_speed.png | Tăng tốc |
| buff_ice_shield.png | Khiên băng |
| buff_protection.png | Hộ mệnh |
| buff_strength.png | Cường lực |
| effect_healing.png | Hồi phục |
| debuff_poison.png | Nhiễm độc |

Scope:4combo marks from Player._prime_combo;3skill buffs from Player.get_hud_statuses; protection/strength potion active buffs from PlayerHUD; healing is instantaneous feedback and poison is a debuff, not positive buffs. No new gameplay effects were invented.

Validation.json records fullPNG decoding, real transparent pixels, edge alpha, visible bounds andSHA256copy equality.11/11 match original generated assets and contain genuine alpha; no pixels alpha>=128 touch canvas edges. Some files have stray edge alpha1/255 from generation; preserved as original, so strictzero-alpha-edge check initially failed. Visible art is inset. Not guaranteed mathematically uniform48px pixel grid or final24px legibility. No reduction/atlas packing performed.

Current game code does not reference this set. No HUD/world mark behavior, slash/ice-shieldVFX, stats, timing, saves, maps or existing art replaced. No new Godot playtest required/run for these unbound image proposals. Runtime integration, export sizing/compression, full in-game readability/physicaldevices and user aesthetic acceptance remain pending. Existing N158-N160 work/cache preserved. Engine may create import sidecars automatically; no tracked cache hand-edit/discard. No commit/push.


## Integration follow-up — N162

The image-only status above records N161 history. All eleven icons are now integrated through scripts/status_icons.gd into Player combo marks and native HUD status/feedback badges. Import sidecars cap runtime size128px; originalPNG retained. Native integration checks44/44 and related regressions pass; evidence and current limits in docs/validation/status-icons-b2-2026-12-02/README.md.
