# Tower of Arcana — Art Style Guide

## Purpose and status

This guide gives new and revised art one shared direction while the existing game is
being integrated. It is based on a static review of project documentation, asset
organization and Godot settings on 2026-12-22. It is a working production standard,
not evidence that every existing asset has been visually reviewed or corrected.

## Shared direction

### 2026-12-23 · Map reference in 2.5D

Use **The Unknown** in `assets/characters/elemental/default_tier1_v2.png` as the
current scale and silhouette reference. The older Foxy captures predate this design.
The [standalone Godot gallery](art/map-2d/Arcana-25D.zip) demonstrates the proposed
direction. Extract it and open its project.godot in Godot 4.7.2. Run with F5, move
with WASD and switch rooms with 1–4. These are staging rooms with free movement.

| Key | Room | Visual anchor |
| --- | --- | --- |
| 1 | [Basement](art/map-2d/basement.png) | Blue slate, amber fire, cyan checkpoint |
| 2 | [Garden](art/map-2d/garden.png) | Green clearing, warm oak, harvest colors |
| 3 | [Castle](art/map-2d/castle.png) | Pale stone, burgundy carpet, gold trim |
| 4 | [Summit](art/map-2d/summit.png) | Indigo stone, celestial brass and ice blue |

Place artwork on the floor for rugs and plots. Anchor upright cutouts at their
feet, with a contact shadow and a clear center lane. Keep the distant skyline
slower than the near layer. Compare the view [behind the apple tree](art/map-2d/garden-behind.png)
with the view [in front](art/map-2d/garden-front.png). Foreground props fade when
their projected bounds cover the hero.

### Campaign map art

The five original sheets, extra furnishings and rim plants are in
`assets/map/arcana_25d/`. Use the measured
regions in `atlas.gd` for reuse. `Art.prop("checkpoint")` returns an AtlasTexture
when Art is the preloaded atlas script. The sheets vary slightly in cell spacing.
The ZIP above preserves the original gallery. The campaign uses its own
camera, plot states and encounters. These captures show the integrated scenes.

| Map | What to review |
| --- | --- |
| [Garden](art/map-2d/campaign/garden.png) | The central flower arch leads to B3. The merchant is on the left, brewing on the right. The three front plots are plantable. Mushroom stands across the aisle. |
| [B1](art/map-2d/campaign/basement_1.png), [B2](art/map-2d/campaign/basement_2.png), [B3](art/map-2d/campaign/basement_3.png) | Read the dark breaks between stone edges as blocked ground. Keep lamps, ferns and crystals low so the player remains visible. |
| [Castle](art/map-2d/campaign/castle.png), [open gate](art/map-2d/campaign/swing.png), [Castle B2](art/map-2d/campaign/castle_b2.png) | The painted door leaves follow the original hinges. The foreground portal fades when it overlaps the player. |
| [Summit](art/map-2d/campaign/castle_summit.png) | A brass edge outlines the floating platform. Keep the clock numbers and attack cues unobstructed. |

The built-in image generator supplied the seven original sheets. The reference
screenshots informed placement and depth. The game uses no cutouts from those
screenshots. The illustrated replacements are applied on stage entry. Editor
placeholders and shared collision sources remain in the project.

**Cozy dark-fantasy pixel art presented in a readable 3D dungeon.** Pixel art carries
the game's identity through characters, props, icons and combat effects. Three-dimensional
rooms provide depth and navigation; their materials, lighting and silhouettes should
support the pixel-art foreground rather than compete with it. Keep the mood warm and
arcane, with indigo shadow, restrained gold/amber light and clear elemental accents.

## Rules for new and revised content

- Prefer crisp, clustered pixels, stepped contours and a small number of deliberate
  colors per material. Use a strong dark outline where it improves separation from rooms.
- Match the on-screen pixel size and detail density of nearby gameplay assets. Avoid
  mixing fine high-resolution texture detail with chunky sprites in the same focal group.
- Preserve nearest-neighbor sampling for pixel textures and integer-like scaling where
  the viewport allows. Do not blur or smoothly filter pixel art.
- Keep silhouettes readable at normal gameplay zoom. Distinguish gameplay-important
  enemies, interactables, pickups and warnings by shape and value as well as hue.
- Use the environment's material and lighting palette to frame sprites: dark cool stone
  in shadow, warm controlled light around points of interest, limited emissive accents.
  Avoid noisy surface detail or broad bloom that erases sprite edges.
- UI uses the established parchment/stone, indigo, violet and gold vocabulary. Keep
  typography and controls crisp and legible at the smallest supported layout; decoration
  must not obscure state, cost, interaction or warning information.
- VFX use short, readable pixel clusters and a clear start/peak/fade. Element colors may
  vary, but outline, pixel density, contrast and duration should feel like one family.
- Animation sheets keep consistent frame scale, baseline, facing and transparent padding
  within each character. Follow the asset's established rig/sheet contract.
- Third-party or legacy content may remain where replacement would break ownership,
  licensing, gameplay readability or integration. When used together, tune presentation
  (scale, tint, lighting, outline or framing) before replacing source art.

## Existing anchors and known variation

- Pixel-art characters and authored effects are the identity anchor. Existing sprite
  sheets and the current slash and ice-shield implementations are protected dependencies.
- Pixel icons and HUD art already use explicit pixel-oriented treatment; retain that
  sampling and the established readable parchment/stone UI.
- The project also contains modular 3D environment assets, imported sprite packs and
  generated art with differing detail density. Their presence is a static inventory
  finding; the visual severity and exact offending assets need scene-by-scene review.
- This guide does not declare a single numeric master palette, sprite resolution, camera
  pixel grid or universal outline width. Those values must be derived from representative
  gameplay captures and agreed against existing asset constraints before bulk conversion.

## Review checklist

For each new or revised asset, record its source/license and intended in-game scale. Check
it beside a representative player, enemy, room and HUD capture at normal gameplay zoom.
Review silhouette, pixel density, palette/value contrast, sampling, lighting/emission,
animation alignment and gameplay readability. Validate in the actual scene before calling
the result integrated; a source image preview alone does not establish runtime appearance.

## Initial audit boundary (2026-12-22)

Static review identified mixed 2D pixel-art and 3D modular presentation and several
different asset sources. No runtime scenes were launched for this pass; no asset was
recolored, replaced or marked visually verified. A complete unification pass should first
capture and review title, representative dungeon rooms, combat, inventory/skill UI and
mobile layouts, then make owner-scoped changes per asset family. Map/environment changes
need Lam/Quan coordination; character/player changes need Bao; enemy art needs Duy. No
peer aesthetic approval is recorded by this document.
