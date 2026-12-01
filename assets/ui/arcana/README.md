# Arcana menu artwork

Applied 2026-12-01 from the five original UI previews generated in this chat with the built-in imagegen tool. Direction: dark plum stone, antique gold bevels, small amethyst accents, front-view fantasy RPG UI with no baked text. Live labels, input, inventory/commerce and progression remain Godot controls.

`source/` preserves the approved original panel, four button states, three tab states, quiet background and twelve-icon grid. Each source PNG is byte-identical to its generated original. The source background is used directly for menu overlays; the main menu keeps the approved day/night tower background.

`tools/prepare_arcana_ui.gd` performs deterministic region extraction and normalization only. Invoke Godot headless in an isolated copy with `--script res://tools/prepare_arcana_ui.gd -- <absolute assets/ui/arcana directory>`. It writes 21 slices. It does not run at game startup or generate map resources.

- `panel.png`: 480x338 primary nine-patch; 14px sides/bottom, 70px top preserves the header recess.
- `panel-body.png`: 480x248 quiet frame made from the lower panel and mirrored lower border for the top; 14px nine-patch margins, used for detail/stat/empty-slot frames.
- `button-{normal,hover,pressed,disabled}.png`: 320x68; 12px nine-patch margins; focus uses the hover edge with draw_center=false.
- `tab-{inactive,active,hover}.png`: 320x48; 14px nine-patch margins. Active gold tabs use dark text; inactive/hover tabs use light text.
- `icon-{inventory,book,combat,shield,potion,gold,settings,trophy,map,craft,celestial,exit}.png`: 64x64 transparent cells; aspect-preserving centered content. Used where the menu action or empty equipment slot matches; existing gameplay item and skill art remain authoritative.

`ui/arcana_theme.gd` caches image/style resources and adapts legacy menu skin names. No image extraction or resizing happens at runtime. Content margins retain callers' layout values. No teammate review or physical-device acceptance is implied by this asset preparation.
