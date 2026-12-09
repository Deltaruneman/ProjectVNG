# Mobile Arcana controls v1

Built-in image_gen generation, 2026-12-03. Four original transparent PNGs match the existing Arcana menu: dark plum stone, antique gold bevels, small amethyst accents. No baked labels. The existing vendor Joystick Pack is preserved.

Runtime assets:
- joystick-base.png — 128x128 movement base.
- joystick-handle.png — 64x64 moving thumb and attack-direction handle.
- button-normal.png — 128x128 shared action-button skin.
- button-pressed.png — 128x128 held/pressed state, aligned to the normal state.

The byte-original generated images are in docs/art/mobile-controls-2026-12-03/source/. Exact final prompts, source mapping and built-in mode are in docs/art/mobile-controls-2026-12-03/prompts.json. tools/prepare_mobile_arcana.cjs only finds alpha bounds, shares a crop between both button states and scales with nearest-neighbor sampling; no art is regenerated. Set ARCANA_SHARP and ARCANA_PNGJS to installed package paths if those modules are not in Node's search path. preparation.json records dimensions, alpha and crops; contact-sheet.png is the inspected preview.

MobileControls imports these as Texture2D resources for PCK/Web exports. PC HUD supplies resolved skill/equipment art and cooldowns. Bag/book reuse existing assets/ui/arcana icons. Locked secondary skill slots stay hidden until learned; + exposes parry, generic spell, separate throw, carry and quick item. Player/Hud is authoritative; redundant legacy Stage/Hud is disposed before it can intercept touch input. Desktop bindings and gameplay handlers remain intact. No independent reviewer or physical-phone acceptance is implied.