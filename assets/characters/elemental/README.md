# Player character sheets

The shipped default is `default_tier1_v2.png`: the blue-black-hat reference chosen by the user. New game, no element and respec all use this neutral tier1. V1 is a retained superseded draft with an incorrect gray face highlight; Player never references it.

The eight elemental sheets are unmodified transparent production copies of Quan's 38-row preview sheets:

- fire_tier2.png: scenes/dev_preview/sheets/fire_t2_ref_v4_sheet.png
- fire_tier3.png: scenes/dev_preview/sheets/fire_t3_ref_v1_sheet.png
- ice_tier2.png: scenes/dev_preview/sheets/ice_t2_ref_v3_sheet.png
- ice_tier3.png: scenes/dev_preview/sheets/ice_t3_ref_v2_sheet.png
- lightning_tier2.png: scenes/dev_preview/sheets/lightning_t2_ref_v2_sheet.png
- lightning_tier3.png: scenes/dev_preview/sheets/lightning_t3_ref_v4_sheet.png
- wind_tier2.png: scenes/dev_preview/sheets/wind_t2_ref_v1_sheet.png
- wind_tier3.png: scenes/dev_preview/sheets/wind_t3_ref_v5_sheet.png

Existing weapon_evolution_tier() remains authoritative: zero learned ultimates = neutral tier1, one = current element tier2, two = current element tier3. Selecting or casting a lower ultimate does not downgrade. No save fields or combat values added.

All frames are64x64, four columns (front, side, back, empty); left mirrors the side. Player's appearance component derives per-instance idle/air/parry/six-stage-death mappings from player_anims.tres without changing the shared resource. Separate weapon geometry remains visible because these bodies contain no drawn weapon.

The versioned neutral sheet is built by tools/build_default_player_sheet.gd from the exact palette in art_work/player_fire_preview/ref_tier1_v5_magenta.png and supplied weapon-free Fire tier2 motion geometry. It removes detached elemental particles/flames and uses a neutral collapse death. V2 distinguishes shared skin/hair highlights by position so the face remains warm skin instead of gray. The original references and sheets are unchanged. Run the builder only in an isolated ArcanaElemental project/private user directory; review user:// output before copying a new version into assets. Metrics/contact and native runtime captures are in docs/validation/player-elemental-forms-2026-12-09. Supplied sheets retain the documented grip limits in hurt/air rows; art and natural play need independent review.