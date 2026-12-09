# Elemental transformation export

Reuses upstream PixelFX arcane/mana-burst (MIT; ../.. root LICENSE-pixelfx.txt) with a neutral palette. Source remains assets/vendor/pixelfx-main/pixelfx-main/src/fx/arcane/mana-burst.js, unchanged.

Render from library root: node tools/render.mjs arcane/mana-burst --sheet --opts '{"palette":["#292938","#57576c","#9999af","#dedeea","#ffffff"]}' --out <project>/assets/effects/pixelfx

55frames at30fps,208x150, pivot104,124; non-looping. Runtime uses exported timing/pivot, nearest filtering,1.6x playback and four element tints. Attached to Player, pausable and freed on finish, replacement or death. The retained contact.png is an export preview, not runtime art. Upstream checker passed1/1, zero warnings. Compared mana-burst and magic-circle-cast contact sheets before selecting the short ring burst. No stock preview character is used.