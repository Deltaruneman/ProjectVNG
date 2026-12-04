# N204 image generation prompts

Built-in image_gen, transparent_background=true; two separate calls. Native skeleton images are reference inputs. Originals are copied unchanged into assets/monsters/skeleton/evolved. No bitmap postprocessing.

## skeleton_grandwarrior

Use case: stylized-concept
Asset type: production transparent pixel-art sprite sheet for an existing side-view fantasy dungeon game.
Primary request: skeleton_grandwarrior, the imposing evolved form of the small Skeleton Warrior in reference image 1. Keep recognizable pale bone skull and desaturated blue steel of the reference. Upgrade into a broad heavy armored skeletal grand warrior: oversized layered shoulder plates, horned closed helmet framing the visible skull, engraved breastplate, armored boots, tattered dark teal cape, large heavy steel falchion with gold hilt. Strong silhouette with equipment much bulkier than exposed thin-boned reference.
Reference image 1: style, identity, facing and animation motion reference ONLY. Create new evolved art, do not simply upscale the original.
Composition: EXACT regular grid 8 columns by 5 rows, all cells equal size, no gutters, no borders, no text. Transparent background. One complete character in EVERY cell. Side view facing RIGHT, fixed scale and same foot baseline in every standing frame. All weapons and cape completely inside each cell with generous padding. Pixel-art crisp hard edges and limited palette, no blur, no painted gradients. Character should look like a 48 to 64 pixel tall sprite drawn at integer enlargement, not a detailed painting.
Row 1: eight frames of idle, subtle breath/weight shift, sword raised at side.
Row 2: eight frames of walk cycle with visibly alternating armored legs and cape sway.
Row 3: eight frames of heavy sword attack: ready, draw back, raised overhead, peak windup, strong forward downward strike (impact at column 5), follow-through, recover, ready. No detached slash effects.
Row 4: eight frames of hit reaction: recoil then stagger and return.
Row 5: eight frames of death: stagger, kneel, collapse, armor and bones settle, last three frames corpse on floor.
Constraints: keep character identity/equipment/pixel scale consistent across all 40 frames. No new characters. No UI, numbers, labels, floor, shadow, watermark, backdrop, grid lines. Real transparent alpha around every sprite. Canvas landscape with width:height ratio 8:5.

## skeleton_grandmage

Use case: stylized-concept
Asset type: production transparent pixel-art sprite animation sheet, matching a side-view dungeon game.
Primary request: skeleton_grandmage, imposing evolved form of reference Skeleton Mage. Retain visible pale skeleton skull, blue pointed wizard hat and crooked staff identity. Make this a tall powerful archmage with an oversized angular blue pointed mitre/hat, high collar, huge dark blue and antique-gold layered shoulder armor, floor-length tattered midnight blue robes, gold runic trim, bone rib details, and a large ornate staff with an orange-red crystal. The equipment and layered robes create a visibly larger imposing silhouette.
Reference image 1: original identity/style/motions. New evolved form, consistent side view facing RIGHT.
Composition: EXACT regular grid 8 columns by 5 rows, equal cells, no gutters, border or labels, transparent background. One complete character in every cell, fixed consistent scale and same standing foot baseline. Staff/hat/robe stay inside cell with generous padding.
Pixel-art with crisp hard pixel clusters, limited palette, no smooth painting, no blur. Similar density to a 48-64 pixel tall game sprite displayed enlarged.
Row 1: eight idle frames, subtle robe movement and glow on staff crystal.
Row 2: eight walk frames, visible alternating steps and swaying robe/staff.
Row 3: eight spell-cast frames: ready, lift staff, lean back, charge at raised staff, thrust staff FORWARD (release at column 5), hold extended staff, lower, ready. No detached projectile, no giant spell effects.
Row 4: eight hurt frames, recoil, stagger, recover.
Row 5: eight death frames, stagger, kneel, collapse, bones/hat/robe/staff settle onto floor, last three frames corpse.
Constraints: consistent skull, armor, staff, clothing throughout all40frames. Real transparent alpha around all sprites. No text, numbers, grid lines, shadow, floor, UI, watermark or backdrop. Canvas landscape width:height ratio 8:5.

