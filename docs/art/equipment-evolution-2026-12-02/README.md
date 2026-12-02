# Armor and weapon evolution — N163

Open preview.html to compare each exact original sprite with Evolution I and II, followed by the three armor types. Selected PNGs are in assets/items/equipment_evolution_v1. Generated with built-in image_gen, transparent_background=true, one call per item/variant. No CLI/API key, manual raster repainting, resize or background-removal script used. Godot import limits runtime textures to128px; original1254px generated PNGs retained unchanged.

User requested evolutions based on original art. Four original32px AtlasTexture cells were exported pixel-for-pixel by Godot from the existing glow sheet. Evolution I uses the matching original reference; Evolution II uses both the original and selected first evolution. Exact prompts in reference-evolution-prompts.json and second-evolution-prompts.json. Initial prompts.json retains three selected armor prompts plus eight superseded generic weapon drafts; those generic weapon drafts were never integrated. outputs.json lists only the final eleven selected images. Reference original PNGs are in references/.

Rules accepted by user: character's current chosen element has0/1/2 learned ultimates -> weapon evolution0/1/2. First gives+1damage, second+2 versus base; tempo/reach/width/critical traits unchanged. Selecting an already learned ultimate does not change tier. Buying slot2 first still means one learned ultimate. All four active main weapon families, including later acquisitions, follow the character; respec reverses tier. Kiếm cũ remains original. UID, canonical base definition, enchants/count remain stable; evolution is derived, not stored as duplicate items.

| Armor | Item ID | Effects | Garden price |
|---|---|---|---|
| Giáp Lữ Hành | armor_light | +1 maxHP, +0.5m/s |60Gold|
| Giáp Hộ Vệ | armor | +2 maxHP, -0.25s skill cooldown |80Gold|
| Giáp Thành Đồng | armor_heavy | +3 maxHP |100Gold|

Armor has generated inventory/shop/drop art and real equipment stats. Equipping never heals or stacks bonuses. Existing Foxy body animation sheets are unchanged. Native chest selection can include the new armor definitions; Garden offers deliberate purchase with stats visible before buying. Old saves' armor ID remains valid.

| Selected PNG | Purpose |
|---|---|
| armor_light.png | Armor item art |
| armor_guard.png | Armor item art |
| armor_heavy.png | Armor item art |
| sword_evolution_1.png | Reference-based weapon evolution |
| axe_evolution_1.png | Reference-based weapon evolution |
| spear_evolution_1.png | Reference-based weapon evolution |
| dagger_evolution_1.png | Reference-based weapon evolution |
| sword_evolution_2.png | Reference-based weapon evolution |
| axe_evolution_2.png | Reference-based weapon evolution |
| spear_evolution_2.png | Reference-based weapon evolution |
| dagger_evolution_2.png | Reference-based weapon evolution |

109/109 focused native assertions pass, plus normalmenu4, Garden34, melee76, lowthrow10, combo62, HUD201. A legacy inventory fixture remains155/174 with19failed expectations; the controlled run without new armor/guardian cooldown/art reproduces the identical19 (153/172). It expects older SP-enchant/cost, catalog count10, range/resonance/EXP/menu rules. This is not an all-tests-green claim. Detailed evidence and limitations in ../../validation/equipment-evolution-2026-12-02/README.md.

Image audit confirms all eleven trueRGBA/transparent PNGs and no alpha>=128 pixel clipped at canvas edge; mathematically uniform logical pixel grid and user aesthetic acceptance are not claimed. No source cache/saves edited for tests; new import sidecars generated in isolated editor and copied into project. Fresh imported resources verified128px; original source editor cached import state not force-modified. Web build not regenerated; no commit/push.
