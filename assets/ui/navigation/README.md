# Navigation art

Original transparent pixel art generated with the built-in imagegen tool for The Unknown on 2026-12-24. Source is a 1254×1254 PNG laid out in a 4×4 grid. Runtime import is capped at 512×512, lossless, without mipmaps. Regions use relative dimensions, so this limit preserves their boundaries. Each cell imports at 128×128, above the displayed HUD sizes.

Cells, row-major: gold route, purple alternate route, cyan player, gold goal; checkpoint, chest, boss, stairs; NPC, lock, cleared, compass; gold spark, purple spark, portal, herb.

`ui/navigation_art.gd` shares lazy AtlasTexture regions for 2D. Spatial materials use the underlying sheet with explicit UV scale/offset because 3D materials do not apply AtlasTexture regions. Nearest filtering and dark outlines preserve small silhouettes. Player and route colors have different shapes as well as different hues.

Integration: Basement and Castle world arrows/waypoints, ordinary expanded minimap markers, live player marker and Space regional chart. Existing special boss, merchant, quest-key and tiny-map symbols remain where their established meaning is more useful.

The source image is retained at full resolution. The imported uncompressed RGBA footprint is approximately 1 MiB instead of 6 MiB; this is a dimension-based estimate, not measured VRAM or FPS.

## Map UI frames & extra marker sheet (2026-12-25)

Generated pixel-art map UI assets processed via `tools/process_map_ui_assets.ps1`:
- `minimap_frame.png` (128×128): transparent-center 9-slice dark obsidian & burnished gold HUD minimap bezel with teal corner clasps.
- `minimap_crest.png` (24×24): top-center gold diamond compass ornament for the compact minimap bezel.
- `worldmap_frame.png` (192×192): transparent-center 9-slice gothic gilded iron-purple world-map border with amethyst filigree corners.
- `map_markers_extra.png` (512×256, 4×2 grid of 128×128 cells): Merchant pouch, Alchemy cauldron, Secret wall crack, Celestial heaven gate, and 4 boss markers (Demon Slime, Dark Fairy, Executioner, Necromancer).
