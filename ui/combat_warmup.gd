extends Node
## Curated runtime combat assets, not the vendor libraries or every level.
signal progressed(completed: int, total: int)
const FX := preload("res://scenes/player/battle_vfx.gd")
const PIXEL_EFFECTS := [
	"melee/spear-sweep",
	"impacts/hit-spark", "impacts/impact-frame", "impacts/parry",
	"spawn/poof", "spawn/soul-rise", "spawn/respawn-beam", "pickups/collect-burst",
	"arcane/spell-charge", "ice/frost-nova", "lightning/electrified", "status/slowed",
	"projectiles/orb-white", "projectiles/orb-fire", "projectiles/orb-ice", "projectiles/orb-lightning",
]
const PVFX_EFFECTS := [
	"smoke/dash-dust", "status/burning-aura", "status/frozen-chill", "ice/freeze-encase",
	"wind/wind-blade", "wind/whirlwind", "wind/wind-gust", "explosions/fire-nova",
	"explosions/big-explosion", "fire/lava-burst", "fire/fire-pillar", "fire/meteor-strike",
	"ice/frost-breath", "ice/ice-spike", "lightning/static-burst",
	"lightning/lightning-strike", "lightning/chain-lightning", "impacts/shockwave-ring", "shadow/void-implosion",
]
const SOUNDS := [
	"Attacks/Sword Attacks Hits and Blocks/Sword Attack 1.ogg",
	"Attacks/Sword Attacks Hits and Blocks/Sword Attack 2.ogg",
	"Attacks/Sword Attacks Hits and Blocks/Sword Attack 3.ogg",
	"Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 1.ogg",
	"Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 2.ogg",
	"Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 3.ogg",
	"Attacks/Sword Attacks Hits and Blocks/Sword Parry 1.ogg", "Chopping and Mining/chop 1.ogg",
	"Spells/Spell Impact 1.ogg", "Spells/Spell Impact 2.ogg", "Spells/Spell Impact 3.ogg",
	"Spells/Fireball 1.ogg", "Spells/Fireball 3.ogg", "Spells/Firespray 1.ogg",
	"Spells/Ice Throw 1.ogg", "Spells/Ice Freeze 1.ogg", "Spells/Ice Wall 1.ogg",
]
var prepared := false

func prepare() -> void:
	if prepared:
		return
	var total := PIXEL_EFFECTS.size() + PVFX_EFFECTS.size() + SOUNDS.size()
	var completed := 0
	var succeeded := true
	var viewport := SubViewport.new()
	viewport.size = Vector2i(32, 32)
	viewport.world_3d = World3D.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var camera := Camera3D.new()
	camera.position.z = 4.0
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.0
	viewport.add_child(camera)
	var flat := Sprite2D.new()
	flat.position = Vector2(16, 16)
	flat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	viewport.add_child(flat)
	var world := AnimatedSprite3D.new()
	world.shaded = false
	world.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	world.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	viewport.add_child(world)
	for source: String in ["pixelfx", "pvfx"]:
		var effects: Array = PIXEL_EFFECTS if source == "pixelfx" else PVFX_EFFECTS
		for effect_id: String in effects:
			# One sheet/manifest per frame also works without Web thread support.
			await get_tree().process_frame
			var frames := FX.prepare_frames(source, effect_id)
			if frames == null:
				succeeded = false
			else:
				flat.texture = frames.get_frame_texture("default", 0)
				flat.scale = Vector2.ONE * 24.0 / maxf(flat.texture.get_width(), 1.0)
				world.sprite_frames = frames
				world.frame = 0
				world.pixel_size = 2.0 / maxf(flat.texture.get_width(), 1.0)
				# Loading alone cannot force the first GPU upload/2D shader draw.
				await RenderingServer.frame_post_draw
			completed += 1
			progressed.emit(completed, total)
	for sound: String in SOUNDS:
		await get_tree().process_frame
		if FX.prepare_sound(sound) == null:
			succeeded = false
			push_warning("Combat warmup: missing sound " + sound)
		completed += 1
		progressed.emit(completed, total)
	viewport.queue_free()
	prepared = succeeded
