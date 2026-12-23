# Space Castle, Time Castle and combat art

Original PNG atlases generated with the built-in ImageGen tool and transparent backgrounds. Paths are relative to the project root. Godot selects rectangles at runtime. No outside game artwork is shipped.

The two routes trade a checkpoint against optional loot. Route choices in [Hades](https://www.playstation.com/en-au/games/hades/tips-and-tricks-to-survive-your-first-hades-encounters/) and the [Cult of the Lamb map art](https://pancakesamurai.artstation.com/projects/B3Gq3A) informed the layout. The [Portal overview](https://aweswikis.com/blox-fruits/wiki/fruits/portal/) and [ability guide](https://bloxfruits.puffermeme.com.tw/en/guide_fruit_portal.php) informed the idea of using linked gates, a dash and a temporary dimension. The Regent's combat script, timings and silhouettes are original.

The MIT PixelFX library is vendored in assets/vendor/pixelfx-main/pixelfx-main. Keep assets/effects/pixelfx/LICENSE-pixelfx.txt with the exports. The neutral 30 fps mana-burst and spell-charge sheets remain shared with the player. To regenerate the two new VFX sheets, run the following from that library and copy only the two PNGs into assets/effects/pixelfx/arcane under their respective names. The frame grids, rates and pivots live in scenes/enemies/spell_fx.gd.

```sh
node tools/render.mjs arcane/time-stop arcane/arcane-orb --zoom 1 --max 5 --fps 16 --sheet --no-actor --out records
```

## Gameplay captures

The elite poses and warning comparison use a controlled lineup in the Space Castle entry hall. The four elites normally spawn in Time Castle. The other captures show the actual stage, waypoint, HUD and encounter visuals with scripted positions and combat inputs.

## Space Castle

Saved to `levels/level_1/space_castle/space.png`. Original generation.

```text
One transparent PNG pixel-art sprite atlas for original fantasy 2.5D RPG Space Castle. Perfectly regular 4 columns by 4 rows, square canvas. SIXTEEN individual isolated sprites. ONE sprite centered in each equal square cell, fitting 85% cell height or width with generous transparent margins on all sides. NO shadows, floor, background, border grids, labels, words, letters or UI. High quality retro chunky detailed pixel art, strong midnight-purple ink outlines, limited clustered shading, gold edges, rich indigo, luminous turquoise and fuchsia, bright highlights. Readable at 64 pixels. Slightly elevated frontal view. All artwork original.
Row 1 is four full-body poses of SAME boss, the Astral Regent, a chibi floating armored sorcerer with black void face, two mint white eyes, tall gold three-spike crown, ivory and violet heavy shoulder armor with luminous teal diamond, flowing dark purple starry robe, two gold gauntlets. 1 idle facing front hands down 2 summoning BOTH arms raised holding bright turquoise magic 3 charging headlong to the left with one big glowing blade thrust out and cape streaming right 4 recoiling hit, kneeling, armor scattering, head tilted. Entire poses in frame and same scale.
Row 2 environmental architecture. 1 tall pale marble and gold fantasy palace spire with purple conical roof and tall pointed turquoise window. 2 wide ornate white gold castle gate arch with sapphire pinnacle and open dark starry doorway, front view. 3 angular floating purple crystal cluster above small gold plinth. 4 tattered deep violet celestial banner, four point star gold motif, on a gold pole on stone stand.
Row 3 magical effects, front view. 1 single turquoise luminous vertical elliptical portal, bright broken arc rim, spiraling into dark navy galaxy center. 2 identical shape neon rose portal with dark center. 3 bright violet comet orb with white core centered, no tail. 4 single magical cyan lightning starburst explosion.
Row 4. 1 perfect circular palace floor mosaic viewed directly from above with intricate gold eight-point compass star and deep blue tiles, gold border. 2 wide small rocky floating island with an ivory fairytale castle with many purple spires on top, background landscape sprite. 3 large lavender ringed Saturn planet angled. 4 single ornate large royal violet gold treasure chest with glowing teal star clasp, lid closed. Transparent space between every sprite.
```

## Astral Regent

Saved to `levels/level_1/space_castle/regent.png`. Reference edit using `levels/level_1/space_castle/space.png`.

```text
Draw a new animation sprite atlas of ONLY the floating crowned sorcerer boss in the top row of the reference image. Same exact character design, three-prong golden crown, deep purple and ivory armour, black void face and turquoise diamond, tattered purple floating cape. No other props from the reference. Transparent PNG, 4 columns by 4 rows of sprites, 16 FULL BODY poses with generous 12% transparent margin within each equal grid cell. No overlap, no shadows, no labels, no borders. Center his torso in each square. Facing front. Crisp chibi fantasy video game pixel art, deep navy outlines, distinct colored pixel clusters. Each horizontal row is one consecutive animation sequence, moving LEFT to RIGHT in time. Consistent crown, body size and feet alignment throughout sheet.
Row one 4 hovering idle animation frames: arms relaxed at sides, 1 cape at rest, 2 cape drifts to right, 3 cloak billows outwards shoulder armor raised, 4 cape drifts left. No magic.
Row two 4 summoning frames: starts hands together at chest around a tiny glowing turquoise spark, then raises both hands as two bright teal orbs grow above the palms, fourth arms high with large blue flames over gauntlets. Entire arms and fire fit within each square.
Row three 4 attack frames facing left: shoulders rotate, draws short turquoise sword up, swings in sweeping aqua crescent, lunges left thrusting sword and cape trails right, then stops in crouched recovery pose.
Row four 4 death collapse frames: recoil stunned, kneeling, slumped on ground and finally crown fallen on empty purple cloak, a few turquoise star motes drifting up. Ensure each row has 4 separate sprites. Real transparent background, no scenery.
```

## Time Castle

Saved to `scenes/enemies/evolved/clockwork.png`. Original generation.

```text
Generate a real 2D PIXEL ART game enemy sprite sheet on TRANSPARENT background. Exactly 16 whole separate sprites, perfectly regular 4 columns x 4 rows on square transparent canvas. One character per cell with clear margins of at least 12% on all sides. NOTHING touching adjacent cells. Consistent 3/4 side view slightly facing RIGHT in every cell. Dark chunky outlines and broad readable clusters of colorful pixels, SNES gothic chibi armored monsters, large heads and short bodies, strong silhouette readable at 72 pixels, raised weapons kept compact inside cells. Ink navy shadow, bright gold edging, 4-value shading. No ground, shadows, glow spilling over, words, guides, frames, borders or labels. A character animation sheet for Time Castle. Each horizontal row shows the SAME unique enemy character in FOUR consecutive poses: resting idle, stepping with left leg forward and cloak lifted back, stepping with right leg forward, winding up a powerful attack with weapon raised. Show CLEARLY DIFFERENT leg and arm motion between columns. Consistent head, weapon, costume and proportions throughout each row. No humans or skeletons. Entirely original designs.
Top row: squat chunky bronze clockwork royal guard automaton. Its entire face is a round ivory clock dial with dark black hands, ornate brass crown, crimson cape, carries oversized golden toothed axe.
Second row: tiny floating hourglass sand sorcerer wraith, big pointed scarlet hood with black void face and two amber eyes, holds a gold hourglass staff, orange sand in place of legs. Change hand and robe positions.
Third row: solar mage, round radiant gold spiky sun mask with two red slits, white and tangerine robe, floating miniature sun in hand, ivory and gold shoulder wings.
Bottom row: lunar duelist, dark midnight blue hooded knight with crescent-shaped polished silver horns, unlit face except two mint eyes, teal flowing scarf and a massive luminous cyan crescent scimitar. Sharp and elegant. All sprites in one sheet. Full color transparent PNG.
```

## Time Castle attacks

Saved to `scenes/enemies/evolved/strikes.png`. Reference edit using `scenes/enemies/evolved/clockwork.png`.

```text
Make a NEW spritesheet of additional pixel art animation frames using the 4 silhouettes from the first reference. Transparent PNG, square, EXACTLY FOUR ROWS OF FOUR SPRITES, regular 4 by 4 grid. Use the first reference for characters and style. Each row is a single character attacking to the RIGHT. Leave generous margins of transparent pixels between all cells, no scene or ground or printed guides. Entire visible silhouettes in frame. Keep all heads, clothing and proportions faithful. Clean bold game pixel art, crisp dark outlines, chunky clusters, transparent empty background. 4 different dynamic poses per character for animation. Each column is a time step. Column 1 big windup, body tilted back, weapon or spell behind the head. Column 2 early forward swing, weapon overhead, diagonally forward. Column 3 impact, lunging forward, weapon or casting hand thrust out low to RIGHT, a bright streak of light at the weapon tip. Column 4 exhausted hurt kneeling posture with shoulders drooping, head bowed, pale sparks scattering. 
ROW ONE clock-faced bronze warrior with gold crown, scarlet cape, gear axe, swinging axe with a golden arc. ROW TWO red hooded tiny black-faced mage thrusting golden hourglass staff, casting orange sand vortex. ROW THREE sun masked solar mage in gold and white robes casting a glowing fireball. ROW FOUR blue hooded dark lunar knight with twin silver horns performing a slashing crescent scimitar attack with bold turquoise energy trail. One figure per square. Four rows, four columns. No labels. No touching between adjacent sprites.
```

## Void Manta

Saved to `levels/level_1/space_castle/manta.png`. Original generation.

```text
An original fantasy game enemy animation sheet. Transparent PNG. Exactly 4 columns and 3 rows (12 frames), landscape canvas 4:3. One full body monster centered inside each equal square with generous 12% transparent margins, no cropped wing tips or overlaps, no labels, no shadows or scenery. Same exact character, same scale across the whole atlas. High quality indie action RPG chunky pixel art, a thick dark navy outline, clean stepped pixel clusters, high contrast readable at 65px. Front view, hovering in mid air. The creature is a small cosmic MANTA RAY familiar with huge swept triangular indigo wings studded with tiny stars, gold-edged armor, two small cyan horns, one brilliant mint cyclops eye centered on a small black spherical face, a long tapering violet tail and gold diamond accents. Cute yet menacing. Keep it simple and iconic. It does not have any legs. Main colors blue purple, gold ink and turquoise. 
ROW ONE four distinct sequential wing flap poses: 1. wings fully raised high in V shape, 2. wings half up, 3. wings fully spread horizontal, 4. both wings swooped down. Same open cyan eye, SAME size head.
ROW TWO four consecutive attack poses: 1. closes eye and curls wings inward, 2. opens a now hot magenta eye, 3. lifts both wings with pink electric sparks and wide glowing pink eye, 4. releases a short hot pink magic starburst from the eye forwards, towards viewer. 
ROW THREE four damage and defeat poses: 1 recoils, wings tilted, eye pinched, 2 spins over and curls, 3 dissolves to purple pixel fragments and the central eye, 4 tiny cluster of broken gold stars and purple sparks, no body left.
Perfectly regular 4x3 grid of 12 sprites with completely transparent spaces.
```

## Attack warnings

Saved to `scenes/enemies/threat_marks.png`. Original generation.

```text
Create an original transparent PNG square sprite sheet of exactly FOUR separate small pixel-art UI glyphs for fantasy roguelike hostile attack warnings. 2 columns and 2 rows of equal size. Each icon is centered precisely in its quadrant at (25%,25%),(75%,25%),(25%,75%),(75%,75%) of the image, each occupies about 32% of canvas width AND height, with generous totally empty space around it. Strong simple striking silhouettes readable at 22 pixels wide. Flat straight-on, symmetrical, chunky precise pixel steps at 32x32 pixel native resolution enlarged nearest-neighbor. All four use the identical palette: very dark oxblood chunky contour, deep scarlet shadows, coral red, luminous apricot-orange and ivory yellow hot highlights. High contrast crisp two-tone highlights. No gradients or outer glows. No backdrop, no shadow beneath, no border, no badge, no circles around the icons. Top left: a menacing stylized winged skull with bright glowing diamond eyes, short aggressive swept horns and 3 teeth, compact. Top right: a double stacked broad arrowhead chevron pointing straight UP with tiny detached speed specks behind, clear direction. Bottom left: a faceted red-and-gold hourglass with glowing cream sand and four tiny suspended particles. Bottom right: a single large thick ivory exclamation mark with a big separate diamond dot, flanked by two little lightning bolt shapes, forming a punchy hazard signal. No letters, no captions, no other elements, no grids or dividers. Actual transparent negative space.
```
