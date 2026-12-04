# N207 built-in ImageGen prompts

Two source-specific generation calls and one targeted Solar alpha-cleanup edit. transparent_background=true throughout. Reference inputs are native EvilWizard1/2 idle sheets. Final PNGs copied unchanged into project; normal alpha-cut sprite rendering is used.

## Solar generation

Use case: stylized-concept
Asset type: transparent production pixel-art sprite animation sheet for a side-view fantasy dungeon game.
Primary request: wizard_grandsolar, powerful evolved version of the red Evil Wizard in reference image1. Make DAY and SUN unmistakable in equipment and silhouette, not merely a yellow recolor. A living humanoid archwizard, dark face beneath a sun-ray crown, large antique-gold layered sunburst shoulder armor, ivory and crimson floor-length robes with broad gold ray-pattern hems, large circular solar medallion on chest, a tall ornate golden scepter topped with a clearly readable sun disc and eight short rays around a bright amber center. Sun-shaped crown rays, heavier armor and broad cape make an imposing evolved silhouette.
Reference image1: original red mage identity, game pixel style, standing side-view facing RIGHT; reference only, new upgraded art. Keep humanoid wizard, no skeleton skull/bones.
Composition: EXACT regular 8-column by 5-row grid of equal square cells, no gutters/borders/labels. One complete wizard in EVERY cell. Fixed scale, consistent equipment and same foot baseline across standing frames. All crown/staff/cape inside its own cell with generous padding. Landscape canvas ratio8:5.
Style: crisp pixel art, hard clustered pixels, limited gold/ivory/crimson/amber palette, suitable for a48–64pixel tall game sprite shown enlarged; avoid fine photorealistic detail or smooth painting.
Row1: eight idle frames, subtle breathing and robe sway.
Row2: eight walk-cycle frames, alternating feet and cape movement.
Row3: eight casting frames: ready, draw scepter back, raise scepter, gather sunlight, charged windup, thrust scepter forward (release at column6), hold forward, recover. No detached projectile, no giant VFX.
Row4: eight hurt frames, recoil/stagger/return.
Row5: eight death frames, stagger/kneel/collapse, fallen sun crown and robe settle, last three corpse frames.
Constraints: real transparent alpha everywhere outside characters. No background, floor, shadows, detached floating symbols, text, UI, watermark or grid lines. No blue pointed hat, no moon/crescent, no skeleton. Maintain coherent golden SUN SHAPES through all40frames.

## Lunar generation

Use case: stylized-concept
Asset type: transparent production pixel-art sprite animation sheet for a side-view fantasy dungeon game.
Primary request: wizard_grandlunar, evolved form of the violet Evil Wizard2 staff fighter in reference1. Emphasize NIGHT and MOON through clearly shaped equipment. Living humanoid shadow-faced archwizard with pale blue eyes under a dark navy hood, a large SILVER CRESCENT diadem, broad layered silver crescent shoulder armor, midnight-blue and violet robes with sparse silver star embroidery, a chest crescent clasp and an imposing ornate combat staff topped by a large silver crescent embracing a small cool blue orb. Crescent shapes must be readable at game sprite scale, not tiny ornament. Tall broad imposing upgraded silhouette, long split cloak and reinforced boots. Keep human wizard identity, NO skeleton skull or bones, no sun motifs.
Reference image1: original violet staff-fighter identity and pixel-game style, new evolved artwork. Side view facing RIGHT.
Composition: EXACT regular grid8columns by6rows of equal square cells, no gutter/grid lines/labels. One complete wizard in each of48cells. Fixed scale and same standing foot baseline. Each staff/diadem/cloak stays fully inside its own cell, ample padding on all sides.
Crisp pixel art with hard clusters and limited palette,48–64pixel game-sprite detail shown enlarged; no painting/blur or colored mist outside the character. Solid opaque character against completely transparent alpha, no particles, no aura.
Row1: eight idle frames, slight cloak and breathing motion.
Row2: eight walking frames with alternate feet and cloak sway.
Row3: eight horizontal staff attack frames: ready, draw back, windup, windup, accelerate, SWEEP FORWARD impact at column6, follow-through, recover. Keep crescent visible.
Row4: eight alternate heavy staff attack frames: ready, two-handed raise, raise overhead, windup, descend, DOWNWARD IMPACT at column6, low follow-through, recover. Distinct from row3, same staff.
Row5: eight hurt/recoil/stagger/recover frames.
Row6: eight death frames: stagger, kneel, collapse, staff and cloak settle, last three corpse frames.
Constraints: coherent face/crescent equipment/size all48frames. Fully transparent background with alpha0 outside character silhouettes, no colored transparent noise. No detached spell effects, background, floor, shadows, captions, watermark or UI. Landscape canvas ratio4:3 (8cells wide by6cells tall).

## Solar cleanup edit

Use case: background-extraction
Edit target: the attached SOLAR WIZARD sprite sheet.
Change ONLY the background alpha around the40characters. Remove every red speck, red noise, red glow and red halo OUTSIDE each character silhouette; make those pixels completely transparent alpha0 with no RGB leakage.
Preserve exactly the existing8columns×5rows grid, frame layout,40poses, full sun crown/sun staff/gold armor and crimson/ivory robe pixels INSIDE the wizard. Preserve scale, framing, foot baselines, all animations. Do not redesign or recolor the wizard, do not remove the red cloth on the character. No shadows or effects. Final result is a CLEAN production transparent sprite sheet containing only40sharp pixel-art character cutouts, no background colors, no red checker/noise/particles between cells.

