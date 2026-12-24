# Navigation trail

Original restrained guiding diamond authored with the bundled MIT pixelfx painter. See the retained upstream license in `assets/vendor/pixelfx-main/pixelfx-main/`. The existing gem-spin effect was previewed for its faceted gold/glint direction; the final mote has its own drawing source.

Re-export from project root:

```powershell
node assets/effects/pixelfx/ui/navigation-trail/export.mjs
```

The script renders soft, bright and final studies into the ignored trial directory, then exports the selected 160×128 RGBA sheet and metadata. It checks deterministic output, color-pixel bounds and an exact loop seam. Export: 18 frames, 32×32, 5 columns / 4 rows, 12 fps, 1.5 s loop, center pivot (16,16). Godot uses nearest filtering, no mipmaps and frame offsets staggered down the path.

`ui/navigation_trail.gd` reuses at most 12 Sprite3D nodes per arrow. Samples lie 0.75 m apart after a 1 m start offset, covering at most 9.25 m. They follow existing connected Basement paths and preserve corners. Castle supplies only the nearby physically clear bearing, limited to 3 m. This renderer never finds paths. Visibility follows the owning arrow; the distant goal retains world depth testing.

This is a cosmetic guide. It does not change collision, navigation, gates, progression or player motion. Space islands retain their authored chart instead of receiving a line across gaps.
