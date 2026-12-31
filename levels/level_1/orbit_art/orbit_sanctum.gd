extends Stage
## Khu IV · Tâm Điểm Quỹ Đạo — Dedicated circular boss sanctum for Boss Orbit,
## mirroring Tower of Space's Ngai sao (space_throne.tscn / space_castle.gd).

const ARCH := preload("res://levels/level_1/castle_b2/architecture.gd")
const GVFX := preload("res://levels/level_1/orbit_art/gravity_vfx.gd")
const ORBIT_BOSS := preload("res://levels/level_1/orbit_art/orbit_boss.gd")
const CHEST := preload("res://levels/objects/experience_point/floor_clear_chest.tscn")
const DOOR := preload("res://levels/objects/door/door.tscn")

const CLEAR := "orbit_boss_defeated"
const ARENA_CENTER := Vector3(0.0, 1.0, 0.0)
const ARENA_RADIUS := 12.0

@onready var islands: Node3D = $Islands
@onready var boss: ORBIT_BOSS = $Orbit
@onready var hint: Label = $Guide/Hint

var _sky_gradient: Gradient
var _lock: StaticBody3D
var _seal: MeshInstance3D
var _victory_door: Node3D
var _cleared := false
var _minimap: Control


func _ready() -> void:
	$Return/Spawn.position.z = 4.0
	GameManager.flags["orbit_visited"] = true
	_build_sanctum()
	_decorate()
	_cleared = GameManager.is_door_unlocked(CLEAR)
	if _cleared:
		if is_instance_valid(boss):
			boss.hide()
			boss.queue_free()
			boss = null
		_reward(CLEAR, ARENA_CENTER)
		_spawn_victory_exit()
	elif is_instance_valid(boss):
		boss.defeated.connect(_victory)
		boss.singularity_changed.connect(_set_singularity)

	super._ready()
	if _cleared:
		$ArcanaStory.queue_scene("orbit_ending")
	for layer in [get_node_or_null("Player/Hud/EnemyIndicatorLayer"), get_node_or_null("Hud/EnemyIndicatorLayer")]:
		if layer:
			layer.hide()
	$MentorGuide.set_process(false)
	$MentorGuide.hide()

	_build_sky()
	_minimap = Control.new()
	_minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Guide.add_child(_minimap)
	_minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_minimap.offset_left = -86
	_minimap.offset_right = -10
	_minimap.offset_top = 8
	_minimap.offset_bottom = 79
	_minimap.draw.connect(_draw_map)


func _build_sky() -> void:
	var sky := TextureRect.new()
	_sky_gradient = Gradient.new()
	_sky_gradient.colors = PackedColorArray([Color("0d0520"), Color("2c1050"), Color("5a228c")])
	_sky_gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var tint := GradientTexture2D.new()
	tint.gradient = _sky_gradient
	tint.fill_to = Vector2.DOWN
	sky.texture = tint
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$GameplayBackdrop.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _set_singularity(intensity: float) -> void:
	if _sky_gradient == null:
		return
	var base := [Color("0d0520"), Color("2c1050"), Color("5a228c")]
	var ascended := [Color("070112"), Color("2c053f"), Color("821268")]
	_sky_gradient.colors = PackedColorArray([
		base[0].lerp(ascended[0], intensity),
		base[1].lerp(ascended[1], intensity),
		base[2].lerp(ascended[2], intensity),
	])


func _build_sanctum() -> void:
	# Approach deck (south of the circular arena)
	var approach_at := Vector3(0.0, 1.0, 16.8)
	var approach_span := Vector2(10.0, 11.6)
	_rect_floor(approach_at, approach_span, false)
	for side in [-1, 1]:
		_rail(Vector2(side * 5.0, 11.2), Vector2(side * 5.0, 22.6))
	_rail(Vector2(-5.0, 22.6), Vector2(5.0, 22.6))

	# Circular Boss Arena disc (diameter 24m)
	var disc_mesh := CylinderMesh.new()
	disc_mesh.top_radius = ARENA_RADIUS
	disc_mesh.bottom_radius = ARENA_RADIUS
	disc_mesh.height = 1.0
	disc_mesh.radial_segments = 48
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://levels/level_1/orbit_art/masonry.gdshader")
	mat.set_shader_parameter("span", Vector2.ONE * ARENA_RADIUS * 2.0)
	mat.set_shader_parameter("bridge", false)
	mat.set_shader_parameter("ferry", true)
	disc_mesh.material = mat
	var slab := MeshInstance3D.new()
	slab.mesh = disc_mesh
	slab.position = ARENA_CENTER - Vector3.UP * 0.5
	islands.add_child(slab)

	var disc := StaticBody3D.new()
	var solid := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = ARENA_RADIUS
	cyl.height = 1.0
	solid.shape = cyl
	disc.add_child(solid)
	disc.position = ARENA_CENTER - Vector3.UP * 0.5
	islands.add_child(disc)

	# 48-segment perimeter rim collider around the circular disc (leaving south entrance open)
	for i in 48:
		var a := (float(i) + 0.5) * TAU / 48.0
		if cos(a) > 0.91:
			continue
		var edge := Vector3(sin(a), 0.0, cos(a)) * ARENA_RADIUS
		ARCH.body(islands, ARENA_CENTER + edge + Vector3.UP * 4.0, Vector3(ARENA_RADIUS * 0.15, 9.0, 0.34), 1, Basis(Vector3.UP, a))

	# Arena entrance lock (closes once Orbit activates)
	_lock = ARCH.body(islands, Vector3(0.0, 5.0, 11.4), Vector3(10.0, 9.0, 0.32))
	_seal = GVFX.mark(islands, Vector3(0.0, 1.0, 11.4), Vector2(9.6, 0.46), false, GVFX.PULL_COLOR)
	_set_lock(false)


func _rect_floor(at: Vector3, span: Vector2, bridge: bool) -> void:
	var slab := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = span
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://levels/level_1/orbit_art/masonry.gdshader")
	mat.set_shader_parameter("span", span)
	mat.set_shader_parameter("bridge", bridge)
	mat.set_shader_parameter("ferry", false)
	plane.material = mat
	slab.mesh = plane
	slab.position = at
	islands.add_child(slab)
	ARCH.body(islands, at - Vector3.UP * 0.5, Vector3(span.x, 1.0, span.y))
	ARCH.box(islands, at - Vector3.UP * 0.65, Vector3(span.x, 1.3, span.y), Color("392c58"))


func _rail(a: Vector2, b: Vector2) -> void:
	var p := (a + b) * 0.5
	var size := (a - b).abs()
	ARCH.body(islands, Vector3(p.x, 5.0, p.y), Vector3(size.x + 0.24, 9.0, size.y + 0.24))


func _set_lock(enabled: bool) -> void:
	_lock.get_child(0).set_deferred("disabled", not enabled)
	_seal.visible = enabled


func _decorate() -> void:
	var arch := GVFX.relic(islands, GVFX.Relic.ARCH, Vector3(0.0, 1.0, 21.0), 4.2)
	arch.name = "ReturnArch"
	arch.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	for side in [-1, 1]:
		GVFX.relic(islands, GVFX.Relic.LAMP, Vector3(side * 4.2, 1.0, 19.6), 2.5, true)
		GVFX.relic(islands, GVFX.Relic.LAMP, Vector3(side * 4.2, 1.0, 12.2), 2.5, true)
		GVFX.relic(islands, GVFX.Relic.ORRERY, Vector3(side * 9.8, 1.0, -5.8), 3.8, true)
		GVFX.relic(islands, GVFX.Relic.LAMP, Vector3(side * 9.5, 1.0, 5.2), 2.6, true)
		GVFX.relic(islands, GVFX.Relic.FLOWERS, Vector3(side * 4.4, 1.0, 15.8), 2.2)


func _spawn_victory_exit() -> void:
	if is_instance_valid(_victory_door):
		return
	_victory_door = DOOR.instantiate()
	_victory_door.name = "VictoryExit"
	_victory_door.position = Vector3(0.0, 1.0, -9.8)
	_victory_door.id = "orbit_victory_exit"
	_victory_door.target_stage = "res://levels/level_1/garden.tscn"
	_victory_door.target_door = "garden_sealed"
	_victory_door.show_door_sprite = false
	_victory_door.destination_prompt = "F · Trở về Garden"
	add_child(_victory_door)
	GVFX.relic(islands, GVFX.Relic.ARCH, _victory_door.position, 4.4, true)


func _reward(key: String, at: Vector3) -> void:
	if GameManager.flags.has("chest_loot:" + key):
		return
	var chest := CHEST.instantiate()
	chest.chest_id = key
	chest.use_map_art = true
	chest.offscreen_indicator_enabled = false
	chest.name = key
	chest.position = at
	add_child(chest)


func _victory() -> void:
	_cleared = true
	BackgroundMusic.exit_battle()
	_set_lock(false)
	_set_singularity(0.0)
	GameManager.unlock_door(CLEAR)
	_reward(CLEAR, ARENA_CENTER)
	_spawn_victory_exit()
	hint.text = "Orbit đã bị đánh bại · Mở rương và về Garden phía bắc"
	# Finish the existing defeat pose before pausing the world for the last page.
	await boss.tree_exited
	if is_inside_tree() and not GameManager.is_changing():
		$ArcanaStory.queue_scene("orbit_ending")


func _physics_process(_delta: float) -> void:
	if player.health <= 0.0 or player.is_talking or GameManager.is_changing():
		return
	var p := player.global_position
	var entry := islands.get_node_or_null("ReturnArch") as Sprite3D
	if entry != null:
		entry.modulate.a = 0.25 if absf(p.x) < 2.2 and p.z > entry.position.z - 3.5 and p.z < entry.position.z else 1.0
	if is_instance_valid(_minimap):
		_minimap.queue_redraw()
	hint.position.y = 40
	if not _cleared and is_instance_valid(boss):
		if not boss.active and p.z < 8.4 and Vector2(p.x, p.z).length() < ARENA_RADIUS - 0.8 and player.is_on_floor():
			if not GameManager.flags.get("story_orbit_intro", false):
				$ArcanaStory.queue_scene("orbit_intro")
				return
			_set_lock(true)
			boss.begin(player)
			BackgroundMusic.enter_battle(false, BackgroundMusic.ORBIT_BOSS_MUSIC)
		if boss.active:
			hint.text = boss.hint if not boss.hint.is_empty() else "Orbit · Người Giữ Trọng Lực"
			return
	if p.z < 12.0:
		hint.text = "Tâm Điểm Quỹ Đạo đã yên · Cổng về Garden ở phía bắc" if _cleared else "▲  Tiến vào đấu trường Orbit"
	else:
		hint.text = "▲  Tâm Điểm Quỹ Đạo" if not _cleared else "Quay về Pháo Đài Quỹ Đạo hoặc vào cổng phía bắc"


func _draw_map() -> void:
	var map := _minimap
	var origin := Vector2(38.0, 22.0)
	map.draw_rect(Rect2(0, 0, 76, 71), Color("100827cd"))
	map.draw_rect(Rect2(0, 0, 76, 71), Color("cfaf76"), false, 0.8)
	map.draw_rect(Rect2(origin + Vector2(-5.0, 11.0) * 1.35, Vector2(10.0, 11.6) * 1.35), Color("563e7c"))
	map.draw_circle(origin, ARENA_RADIUS * 1.35, Color("48306d"))
	map.draw_arc(origin, ARENA_RADIUS * 1.35, 0.0, TAU, 28, Color("a97ef5"), 0.8, true)
	if not _cleared and is_instance_valid(boss):
		map.draw_circle(origin + Vector2(boss.position.x, boss.position.z) * 1.35, 2.6, Color("ff5c96"))
	var pos := player.global_position
	map.draw_circle(origin + Vector2(pos.x, pos.z) * 1.35, 2.2, Color.WHITE)
