extends Stage
## Rectangles share open seams at bridges. Rails run only along exposed edges.
@export var arena_only := false
const Art := preload("space_art.gd")
const ARCH := preload("../castle_b2/architecture.gd")
const CLEAR := "space_regent_defeated"
const CHEST := preload("res://levels/objects/experience_point/floor_clear_chest.tscn")
const THRONE_SEAL := "space_throne_seal"
const Puzzle := preload("star_puzzle.gd")
const Cinematic := preload("space_cinematic.gd")
var trial: Puzzle
const REGENT := preload("regent.gd")
const WEST := Vector3(-22, 1, 20)
const EAST := Vector3(26, 1, 15)
const LEFT := Vector3(-5, 1, 16)
const RIGHT := Vector3(5, 1, 16)
const PLATFORMS := [
	# Entry, west gallery, east landing, treasury, approach.
	Rect2(-9,26,18,12), Rect2(-29,18,14,17), Rect2(16,27,10,10),
	Rect2(18,13,13,8), Rect2(-8,14,16,7),
	# Three sky bridges and the neck of the arena.
	Rect2(-15,29,6,4), Rect2(9,31,7,4), Rect2(20,21,4,6), Rect2(-2.5,10.4,5,3.6)
]
@onready var islands: Node3D = $Islands
@onready var boss: REGENT = $"Astral Regent"
@onready var hint: Label = $Guide/Hint
var _sky := ShaderMaterial.new()
var _arena_floor: ShaderMaterial
var _lock: StaticBody3D
var _seal: MeshInstance3D
var _trap: MeshInstance3D
var _time := 0.0
var _cleared := false
var _warp_cooldown := 0.0
var _pocket := false
var _minimap: Control


func _ready() -> void:
	$Return/Spawn.position.z = 5.0
	GameManager.flags["space_visited"] = true
	_build_islands()
	_decorate()
	_cleared = GameManager.is_door_unlocked(CLEAR)
	if _cleared:
		boss.hide()
		boss.queue_free()
		_reward("space_regent", Vector3(0, 1, 0))
	else:
		boss.defeated.connect(_victory)
		boss.eclipse_changed.connect(_set_eclipse)
		boss.shift_requested.connect(_warp)
		if arena_only and not GameManager.is_door_unlocked(THRONE_SEAL):
			_set_lock(true)
			trial = Puzzle.new()
			islands.add_child(trial)
			trial.position = Vector3(0,1,13.95)
			trial.setup(Puzzle.THRONE, Vector3(2.6,0,1.9))
			trial.warp_requested.connect(_warp)
			trial.solved.connect(_open_throne)
	super._ready()
	if _cleared and GameManager.flags.get(Cinematic.PENDING, false):
		add_child(Cinematic.new(true))
	# The local chart already shows threats across the void. Standard
	# offscreen arrows would point through impassable gaps between islands.
	for layer in [get_node_or_null("Player/Hud/EnemyIndicatorLayer"),get_node_or_null("Hud/EnemyIndicatorLayer")]:
		if layer:
			layer.hide()
	$MentorGuide.set_process(false)
	$MentorGuide.hide()
	var canvas := ColorRect.new()
	_sky.shader = preload("cosmos.gdshader")
	canvas.material = _sky
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$GameplayBackdrop.add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_minimap = Control.new()
	_minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Guide.add_child(_minimap)
	_minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_minimap.offset_left = -86
	_minimap.offset_right = -10
	_minimap.offset_top = 8
	_minimap.offset_bottom = 79
	_minimap.draw.connect(_draw_map)


func _set_eclipse(intensity: float) -> void:
	_arena_floor.set_shader_parameter("eclipse", intensity)
	_sky.set_shader_parameter("eclipse", intensity)


func _floor(at: Vector3, span: Vector2, kind: int) -> void:
	var slab := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = span
	var mat := ShaderMaterial.new()
	mat.shader = preload("star_floor.gdshader")
	mat.set_shader_parameter("span", span)
	mat.set_shader_parameter("kind", kind)
	if kind == 2:
		_arena_floor = mat
	plane.material = mat
	slab.mesh = plane
	slab.position = at
	islands.add_child(slab)
	if kind < 2:
		ARCH.body(islands, at - Vector3.UP * 0.3, Vector3(span.x, 0.6, span.y))
		ARCH.box(islands, at - Vector3.UP * 0.43, Vector3(span.x, 0.8, span.y), Color("120e1d"))
		return
	var disc := StaticBody3D.new()
	var solid := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = span.x / 2.0
	cylinder.height = 0.6
	solid.shape = cylinder
	disc.add_child(solid)
	islands.add_child(disc)
	disc.position = at - Vector3.UP * 0.3
	var seal := Art.prop(islands, "seal", at + Vector3.UP * 0.017, 7.7 if kind == 2 else 5.4)
	seal.offset = Vector2.ZERO
	seal.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	seal.axis = Vector3.AXIS_Y
	seal.shaded = true
	seal.modulate = Color(0.64,0.60,0.78) if kind == 2 else Color(0.72,0.34,0.60)
	for i in 48:
		var a := (i + 0.5) * TAU / 48.0
		if kind == 2 and cos(a) > 0.968:
			continue
		var radius := cylinder.radius
		var edge := Vector3(sin(a), 0, cos(a)) * radius
		ARCH.body(islands, at + edge + Vector3.UP * 4, Vector3(radius * 0.14, 9, 0.32), 1, Basis(Vector3.UP, a))


func _rail(a: Vector2, b: Vector2) -> void:
	var p := (a + b) * 0.5
	var size := (a - b).abs()
	ARCH.body(islands, Vector3(p.x, 5, p.y), Vector3(size.x+0.22,9,size.y+0.22))


func _build_islands() -> void:
	if arena_only:
		_floor(Vector3(0,1,16), Vector2(10,12), 0)
		_floor(REGENT.CENTER, Vector2.ONE*21.6, 2)
		_floor(REGENT.VOID, Vector2.ONE*16, 3)
		for side in [-1,1]:
			_rail(Vector2(side*5,10),Vector2(side*5,22))
		_rail(Vector2(-5,22),Vector2(5,22))
		_lock = ARCH.body(islands, Vector3(0,5,10.62), Vector3(10,9,0.3))
		_seal = Art.mark(islands, Vector3(0,1,10.62), Vector2(10,0.46),false)
		_set_lock(false)
		_trap = Art.mark(islands,Vector3(22,1,24),Vector2(4,2.0),false)
		return
	for i in PLATFORMS.size():
		var rect: Rect2 = PLATFORMS[i]
		var p := rect.get_center()
		_floor(Vector3(p.x,1,p.y), rect.size, 0 if i<5 else 1)
	_floor(REGENT.CENTER, Vector2.ONE*21.6, 2)
	_floor(REGENT.VOID, Vector2.ONE*16, 3)
	# One perimeter around the connected entry and its two wings.
	var perimeter := PackedVector2Array([
		Vector2(-9,26),Vector2(9,26),Vector2(9,31),Vector2(16,31),Vector2(16,27),
		Vector2(20,27),Vector2(20,21),Vector2(18,21),Vector2(18,13),Vector2(31,13),
		Vector2(31,21),Vector2(24,21),Vector2(24,27),Vector2(26,27),Vector2(26,37),
		Vector2(16,37),Vector2(16,35),Vector2(9,35),Vector2(9,38),Vector2(-9,38),
		Vector2(-9,33),Vector2(-15,33),Vector2(-15,35),Vector2(-29,35),Vector2(-29,18),
		Vector2(-15,18),Vector2(-15,29),Vector2(-9,29),Vector2(-9,26)
	])
	for i in perimeter.size()-1:
		_rail(perimeter[i], perimeter[i+1])
	for side in [-1,1]:
		_rail(Vector2(side*2.5,10.35),Vector2(side*2.5,14))
		_rail(Vector2(side*2.5,14),Vector2(side*8,14))
		_rail(Vector2(side*8,14),Vector2(side*8,21))
	_rail(Vector2(-8,21),Vector2(8,21))
	_lock = ARCH.body(islands, Vector3(0,5,10.62), Vector3(5.3,9,0.3))
	_seal = Art.mark(islands, Vector3(0,1,10.62), Vector2(5.2,0.46),false)
	_set_lock(false)
	_trap = Art.mark(islands,Vector3(22,1,24),Vector2(4,2.0),false)


func _open_throne() -> void:
	GameManager.unlock_door(THRONE_SEAL)
	trial = null
	_set_lock(false)


func _set_lock(enabled: bool) -> void:
	_lock.get_child(0).set_deferred("disabled", not enabled)
	_seal.visible = enabled


func _label(at: Vector3, title: String, color: Color) -> void:
	var text := Label3D.new()
	text.text = title
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.font_size = 32
	text.pixel_size = 0.011
	text.outline_size = 10
	text.modulate = color
	text.position = at
	islands.add_child(text)


func _decorative_base(key: String, x: float, z: float, width: float) -> void:
	Art.prop(islands,key,Vector3(x,1,z),width)
	ARCH.body(islands,Vector3(x,2,z),Vector3(width*0.79,2,0.86))


func _decorate() -> void:
	var arch := Art.prop(islands,"arch",Vector3(0,1,21 if arena_only else 37),3.35)
	arch.name = "ReturnArch"
	arch.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	if arena_only:
		for side in [-1,1]:
			Art.prop(islands,"spire",Vector3(side*8,1,-7),3.5)
			Art.prop(islands,"planet",Vector3(side*16,-2,-12),8)
			Art.prop(islands,"crystal",Vector3(64+side*6.8,1,-5.1),2.4)
			Art.fixture(islands, "void_obelisk_lamp", Vector3(side * 4.2, 1.0, 19.6))
			Art.fixture(islands, "star_candelabra", Vector3(side * 4.2, 1.0, 11.4))
			Art.fixture(islands, "astral_brazier", Vector3(side * 9.2, 1.0, -4.5))
			Art.fixture(islands, "eclipse_brazier", Vector3(side * 8.4, 1.0, 5.2))
			Art.fixture(islands, "eclipse_brazier", Vector3(64.0 + side * 6.2, 1.0, 4.6))
			Art.ruin_rim(islands, Vector3(side * 4.4, 1.0, 15.2), 0.88, side + 2)
		return
	Art.prop(islands,"planet",Vector3(-15,-2,9),7.5)
	Art.prop(islands,"isle",Vector3(0,1,-12),8.0)
	Art.prop(islands,"planet",Vector3(70,-1,-8),8.5)
	for side in [-1,1]:
		_decorative_base("spire", side*7.15,27.35,2.75)
		Art.prop(islands,"spire",Vector3(side*7,1,-9),3.3)
		Art.prop(islands,"banner",Vector3(side*3.2,1,12),1.85).flip_h = side > 0
		Art.prop(islands,"crystal",Vector3(64+side*6.8,1,-5.1),2.1)
		Art.fixture(islands, "star_candelabra", Vector3(side * 4.8, 1.0, 35.6))
		Art.fixture(islands, "astral_brazier", Vector3(side * 9.0, 1.0, -4.5))
		Art.fixture(islands, "eclipse_brazier", Vector3(side * 8.2, 1.0, 5.2))
		Art.fixture(islands, "eclipse_brazier", Vector3(64.0 + side * 6.2, 1.0, 4.6))
		Art.ruin_rim(islands, Vector3(side * 8.2, 1.0, 36.8), 0.92, side + 4)
	for place in [Vector2(-27,20),Vector2(-17,32)]:
		_decorative_base("crystal",place.x,place.y,1.65)
	for place in [Vector2(18,28.5),Vector2(29.4,14.4)]:
		_decorative_base("banner",place.x,place.y,1.55)
	for p in [WEST,LEFT,EAST,RIGHT]:
		Art.portal(islands,p,p.x>0,2.15,true)
		_label(p+Vector3.UP*3.9, "Tinh điện" if absf(p.x)>10 else ("Điểm lưu" if p.x<0 else "Kho báu"), Color("d6bc8a"))
	_label(Vector3(-7,2.4,30.2),"◀  Điểm lưu",Color("9cc8d4"))
	_label(Vector3(7,2.4,32.2),"Kho báu  ▶",Color("cf96b4"))
	if GameManager.is_door_unlocked("space_manta_defeated") or GameManager.flags.has("chest_loot:space_treasury"):
		_reward("space_treasury", Vector3(21,1,16.5))
	else:
		var guard := preload("manta.tscn").instantiate()
		guard.position = Vector3(28,1,18)
		guard.defeated.connect(_unlock_treasury)
		add_child(guard)


func _unlock_treasury() -> void:
	GameManager.unlock_door("space_manta_defeated")
	_reward("space_treasury", Vector3(21,1,16.5))


func _reward(key: String, at: Vector3) -> void:
	if key == "space_regent":
		add_child(preload("space_memory.gd").new(3))
	if GameManager.flags.has("chest_loot:" + key):
		return
	var chest := CHEST.instantiate()
	chest.chest_id = key
	chest.use_map_art = true
	chest.offscreen_indicator_enabled = false
	chest.name = key
	chest.position = at
	add_child(chest)


func _warp(at: Vector3) -> void:
	player.velocity = Vector3.ZERO
	player.global_position = at + Vector3.UP * 0.08
	camera_rig.snap_to_target()
	_warp_cooldown = 0.7
	_pocket = at.x > 50
	_sky.set_shader_parameter("pocket", _pocket)


func _physics_process(delta: float) -> void:
	if player.health <= 0 or player.is_talking or GameManager.is_changing():
		return
	if arena_only and is_instance_valid(boss) and player.time_core.active:
		boss.cancel_portal_combo()
	var p := player.global_position
	var entry := $Islands/ReturnArch as Sprite3D
	entry.modulate.a = 0.22 if absf(p.x) < 2 and p.z > entry.position.z-3.5 and p.z < entry.position.z else 1.0
	_sky.set_shader_parameter("drift", Vector2(p.x,p.z)*4)
	_minimap.queue_redraw()
	if not player.time_core.active:
		_time += delta
	_warp_cooldown -= delta
	var cycle := fmod(_time, 3.4)
	_trap.visible = cycle < 1.9
	_trap.mesh.material.set_shader_parameter("progress", minf(cycle/1.65,1.0))
	if not player.time_core.active and cycle >= 1.65 and cycle-delta < 1.65 and absf(p.x-22)<2 and absf(p.z-24)<1 and p.y<2.5:
		player.get_node("Direction/HurtArea3D").take_damage(Vector3.BACK, 0.8, self)
	hint.position.y = 184 if _pocket else 40
	if trial != null:
		if p.z < 10.5:
			_warp(Vector3(0,1,17))
		elif not player.time_core.active:
			hint.text = "Ấn sao · " + trial.update_player(p, delta)
		return
	if not _cleared and boss.active:
		hint.text = boss.hint
		return
	if _warp_cooldown <= 0.0:
		for pair in ([] if arena_only else [[WEST,LEFT],[LEFT,WEST],[EAST,RIGHT],[RIGHT,EAST]]):
			if p.distance_to(pair[0]) < 1.38:
				_warp(pair[1]+Vector3.BACK*2.6)
				return
	if p.z < 7.6 and absf(p.x)<11 and not _cleared and player.is_on_floor():
		_set_lock(true)
		boss.begin(player)
		BackgroundMusic.enter_battle(false, BackgroundMusic.REGENT_MUSIC)
	if p.z < 13:
		hint.text = "Tinh điện đã yên · Quay về phía nam" if _cleared else "Astral Regent"
	elif absf(p.x) < 9 and p.z < 22:
		hint.text = "▲  Tinh điện" if not _cleared else "Quay về Pháo đài Tinh Tú"
	elif p.x > 15:
		hint.text = "Qua cầu khi vệt đỏ tắt" if p.z > 21 else ("Hạ Manta để lấy rương" if has_node("Void Manta") else "Cổng hồng dẫn đến Tinh điện")
	elif p.x < -14:
		hint.text = "" if p.distance_to($WestCheckpoint.position) < 3 else "Bia hồi sinh ở phía tây · Qua cổng xanh"
	else:
		hint.text = "Chọn lối đi đến Tinh điện"


func _victory() -> void:
	_cleared = true
	BackgroundMusic.exit_battle()
	_set_lock(false)
	GameManager.flags[Cinematic.PENDING] = true
	GameManager.unlock_door(CLEAR)
	_reward("space_regent", REGENT.CENTER)
	# Let the defeat animation play before Dialogic freezes the stage.
	await boss.tree_exited
	if is_inside_tree() and not GameManager.is_changing():
		add_child.call_deferred(Cinematic.new(true))


func _draw_map() -> void:
	var map := _minimap
	var origin := Vector2(37,16)
	map.draw_rect(Rect2(0,0,76,71), Color("100e27cd"))
	map.draw_rect(Rect2(0,0,76,71), Color("cfaf76"), false, 0.8)
	var pos := player.global_position
	if _pocket:
		origin = Vector2(38,35)
		map.draw_circle(origin,22,Color("652757"))
		map.draw_circle(origin+Vector2(boss._to.x-64,boss._to.z)*2.75,3,Color.CYAN)
		map.draw_circle(origin+Vector2(pos.x-64,pos.z)*2.75,1.8,Color.WHITE)
		return
	if arena_only:
		map.draw_rect(Rect2(origin+Vector2(-5,10)*1.23,Vector2(10,12)*1.23),Color("666590"))
	for rect in ([] if arena_only else PLATFORMS):
		map.draw_rect(Rect2(origin+rect.position*1.23,rect.size*1.23),Color("666590"))
	map.draw_circle(origin,13.2,Color("54467b"))
	for at in ([] if arena_only else [WEST,LEFT,EAST,RIGHT]):
		map.draw_circle(origin+Vector2(at.x,at.z)*1.23,2,Color.CYAN if at.x<0 else Color.HOT_PINK)
	if has_node("Void Manta") and not _pocket:
		var m := get_node("Void Manta") as Node3D
		map.draw_circle(origin+Vector2(m.position.x,m.position.z)*1.23,1.8,Color("ff9359"))
	if not _cleared:
		map.draw_circle(origin+Vector2(boss.position.x,boss.position.z)*1.23,2.3,Color("ff694f"))
	map.draw_circle(origin+Vector2(pos.x,pos.z)*1.23,2.2,Color.WHITE)
