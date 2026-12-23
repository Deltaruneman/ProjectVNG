# Space Castle regions

The campaign entrance remains levels/level_1/space_castle.tscn. The Garden gate and existing space_entry arrival still resolve.

The route crosses three exploration scenes before the separate Astral Regent scene. Each region has an arrival checkpoint, distinct connected islands, side areas, local clear rewards and reciprocal F doors. A local chart shows platforms, doors, living enemies and the player. The islands use the original Space Castle atlas, Manta animation and shared attack warnings.

| Scene | Areas | Enemies on first visit | Health | Damage | Cast warning |
| --- | --- | --- | --- | --- | --- |
| space_castle.tscn | Nebula Dock, patrol court, meteor garden, lost cargo, archive gate | 3 | 60 | 3 | 1.0 s |
| space_archive.tscn | Reception, memory vault, west archive, observatory, fractured corridor | 6 | 72 | 3.5 | 0.9 s |
| space_bastion.tscn | Supply station, guard court, void hall, west wing, star armory | 6 | 90 | 4 | 0.8 s |
| space_throne.tscn | Throne approach, Astral Regent arena, temporary pocket dimension | Boss | Existing Regent tuning | Existing Regent tuning | Existing attack-specific warnings |

These Space values exceed the inspected Time Castle elite maximum of 45 health and 2 base damage. Effective damage can depend on defensive modifiers. This is an initial balance choice, with difficulty tuning pending playtesting.

Manta pairs start their casts at staggered intervals. Each creature targets the player's location at cast start, leaves a warning ring, then blinks between two pads inside its own room. Leaving that room cancels targeting. Groups clear independently and unlock one chest each. Their flags use space_zone_REGION_ROOM and chest_loot flags. Existing space_regent_defeated, space_regent and Garden unlock flags remain in use.

Checkpoints retain the original space_crystal ID in the first region. Later crystals use space_region_1_crystal, space_region_2_crystal and space_throne_crystal. Reciprocal region doors have explicit spawn IDs. Each new scene has its own Stage lifecycle, player and projectile container. The boss scene contains no exploration Mantas.

Rendered integration evidence and limitations are recorded in specs/001-integrate-basement-stage/validation.md. tests/space_regions_check.tscn is guarded for a disposable ArcanaVisualTrial project and uses a separate save. The fixture scripts placements, pauses additional creatures for the single-hit sample and injects lethal damage for clear-state checks. It does not establish natural boss difficulty.

## New creatures and Regent combat

Comet Warden and Nebula Eye are original assets generated using the built-in imagegen skill, transparent PNGs, 1536 × 1024 each. Each sheet uses four columns and three rows. Runtime cell dimensions come from the image size, including fractional row boundaries. Rows contain four idle, four attack and four death poses. Each creature shares the room-bound targeting, health and death interfaces of Manta. Comet Warden uses a fixed 5.4 × 2 m lane warning and strike footprint. Nebula Eye uses the fixed 1.85 m blast radius. Mixed groups keep Void Manta and introduce the two new creatures throughout the three regions.

The Warden generation requested a stocky floating meteorite knight, navy armor, old gold trim, turquoise star visor, violet comet tail and crescent blade. The Eye generation requested a turquoise eye inside broken gold astrolabe rings, purple orb, small star specks and magenta tentacles. Both requested strict 4 × 3 equal-cell animation sheets, isolated full creatures, dark pixel outlines, consistent anchoring, no text and no outside game artwork. Generated source files remain under C:/Users/Ikari/.codex/generated_images/01a29e5b-0d22-7a61-80c5-d2e27e4d5ae1/. The project uses its own copied files comet_warden.png and nebula_eye.png.

Regent base damage rises from 1.6 to 2.2. Dash travel changes from 0.38 to 0.22 seconds. Dash warning changes from 0.98/0.78 to 0.72/0.56 seconds for phases one/two. Blink warning changes from 1.12 to 0.72 seconds and relay changes from 2.65 to 1.65 seconds. Recovery windows remain after every move.

The new portal combo starts with a distinct lane warning. A successful opener deals 25% base damage. Actual health loss confirms the capture, so dash protection, parry, shield and absorbed hits do not grab. Over 1.72 seconds the Regent alternates portal positions and strike flashes. Follow-up damage occurs at three spaced impacts, 28%, 28% and 50% of base damage, retaining the native damage and invulnerability rules. Movement settings are saved and restored after completion, cancellation, player death, boss death and node exit. The stage cancels capture if Core becomes active. Natural difficulty, broad equipment/status combinations and mobile performance remain playtest work.

## Airborne combo and camera extension

The captured player follows three vertical launch/slam arcs up to approximately 5 m above the floor. Actor movement is restored at release, and interrupted captures return to ground level. The native Hurt state can add its normal short hop after the final impact.

Stage-local combat_screen.gd overlays add screen-space zoom, chromatic displacement, radial speed lines, flashes and camera shake for portal impacts. The existing camera shake scale is respected. PlayerState invokes stronger feedback after real damage of at least 1.8 internal units. A procedural time_glass.gdshader fractures the screen into radial glass panels and disperses them over 0.72 seconds on natural Core expiry. The HUD stays outside these overlays.

Final rendered cameraJ run passed 47/47 checks, including airborne height, settled landing, heavy-hit shake, Core glass timing and cleanup. Core regression coreJ passed 19/19. Known startup music Tween and shutdown resource-leak reports remain documented in validation.md. Screenshots expansion_combo.png, expansion_heavy.png and expansion_glass.png show the integrated effects. These are scripted test views.
