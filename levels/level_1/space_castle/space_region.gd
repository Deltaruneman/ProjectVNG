extends Stage
## Combat patrols and two portal rooms reuse existing room loot and checkpoint identities.
const Art := preload("space_art.gd")
const ARCH := preload("../castle_b2/architecture.gd")
const Puzzle := preload("star_puzzle.gd")
const Cinematic := preload("space_cinematic.gd")
const SECRET_CUE := preload("res://levels/objects/secret_room_cue.gd")
const MANTA := preload("manta.tscn")
const CREATURE := preload("space_creature.gd")
enum Foe { MANTA_RAY, WARDEN, EYE }
# Room index to waves. Multi-enemy patrols scale deeper through Tower of Space.
const PATROLS := [
	{0: [[Foe.MANTA_RAY, Foe.EYE], [Foe.MANTA_RAY, Foe.WARDEN]],
	 1: [[Foe.WARDEN, Foe.EYE], [Foe.MANTA_RAY, Foe.EYE, Foe.WARDEN]]},
	{0: [[Foe.WARDEN, Foe.EYE, Foe.MANTA_RAY], [Foe.WARDEN, Foe.EYE, Foe.WARDEN]],
	 1: [[Foe.EYE, Foe.MANTA_RAY], [Foe.WARDEN, Foe.MANTA_RAY, Foe.EYE]],
	 3: [[Foe.WARDEN, Foe.EYE], [Foe.EYE, Foe.WARDEN, Foe.MANTA_RAY]]},
	{0: [[Foe.EYE, Foe.MANTA_RAY, Foe.WARDEN], [Foe.MANTA_RAY, Foe.EYE, Foe.WARDEN]],
	 1: [[Foe.WARDEN, Foe.EYE, Foe.MANTA_RAY], [Foe.MANTA_RAY, Foe.WARDEN, Foe.EYE, Foe.WARDEN]],
	 2: [[Foe.WARDEN, Foe.MANTA_RAY, Foe.EYE], [Foe.WARDEN, Foe.MANTA_RAY, Foe.WARDEN]],
	 3: [[Foe.EYE, Foe.WARDEN], [Foe.EYE, Foe.WARDEN, Foe.MANTA_RAY, Foe.EYE]]}
]
const ECHOES := [preload("manta.png"), preload("nebula_eye.png"), preload("comet_warden.png")]
const SECRET_ROOM := Rect2(54,28,12,12)
const SECRET_ENTRY := Vector3(5.6,1,34)
const SECRET_EXIT := Vector3(60,1,37.5)
const CLUES := [
	"Gương phương vị phía đông\nTây Bắc dẫn tới Đông Nam.\nĐổi Đông thành Tây, giữ nguyên Nam.",
	"Đài thiên văn phía đông\nBắt đầu ở Tây Nam. Từ sao mới,\nxoay phải một góc vuông mỗi lần.",
	"Ấn Ngai sao\nTây Nam · Theo sao mới.\nXoay phải → đổi Đông Tây → xoay trái."
]
const CHEST := preload("res://levels/objects/experience_point/floor_clear_chest.tscn")
const DOOR := preload("res://levels/objects/door/door.tscn")
const REGIONS := [
	{"title":"I · Bến Tinh Vân", "next":"space_archive", "prev":"garden",
	"back":"space_return", "entry":"space_entry", "exit":"space_dock_exit",
	"rects":[Rect2(-8,30,16,12),Rect2(-2,24,4,6),Rect2(-10,10,20,14),Rect2(-22,14,12,4),Rect2(-34,8,12,18),Rect2(10,14,10,4),Rect2(20,8,14,16),Rect2(-2,0,4,10),Rect2(-8,-12,16,12)],
	"rooms":[Rect2(-10,10,20,14),Rect2(-34,8,12,18),Rect2(20,8,14,16)],
	"labels":["Bến cập sao","Bãi đáp","Vườn thiên thạch","Gương phương vị","Cổng đến Thư viện"]},
	{"title":"II · Thư viện Đứt Gãy", "next":"space_bastion", "prev":"space_castle",
	"back":"space_dock_exit", "entry":"space_archive_entry", "exit":"space_archive_exit",
	"rects":[Rect2(-8,30,16,12),Rect2(-2,24,4,6),Rect2(-8,10,16,14),Rect2(-2,4,4,6),Rect2(-30,-8,60,12),Rect2(-30,4,4,6),Rect2(26,4,4,6),Rect2(-34,10,16,14),Rect2(18,10,16,14),Rect2(-2,-14,4,6),Rect2(-8,-26,16,12)],
	"rooms":[Rect2(-8,10,16,14),Rect2(-34,10,16,14),Rect2(18,10,16,14),Rect2(-30,-8,60,12)],
	"labels":["Tiền sảnh","Kho ký ức","Kho lưu trữ phía tây","Đài thiên văn","Hành lang đứt gãy","Cổng đến Pháo đài"]},
	{"title":"III · Pháo đài Tinh Tú", "next":"space_throne", "prev":"space_archive",
	"back":"space_archive_exit", "entry":"space_bastion_entry", "exit":"space_bastion_exit",
	"rects":[Rect2(-8,30,16,12),Rect2(-2,24,4,6),Rect2(-12,10,24,14),Rect2(-2,4,4,6),Rect2(-12,-12,24,16),Rect2(-24,-6,12,4),Rect2(-36,-14,12,20),Rect2(12,-6,12,4),Rect2(24,-14,12,20),Rect2(-2,-18,4,6),Rect2(-8,-30,16,12)],
	"rooms":[Rect2(-12,10,24,14),Rect2(-12,-12,24,16),Rect2(-36,-14,12,20),Rect2(24,-14,12,20)],
	"labels":["Trạm tiếp tế","Trục thiên cầu","Đại sảnh Hư Không","Cánh tây","Kho vũ khí sao","Cổng đến Ngai sao"]}
]
@export_range(0,2) var region := 0
var data: Dictionary
var cells := {}
var puzzles := {}
var battles := {}
var _chart: Control
var _hint: Label
var _sky := ShaderMaterial.new()
var _exit: Node3D
var _secret_cue: Node3D
var _secret_open := false
var _exit_seal: MeshInstance3D


func _ready() -> void:
	data = REGIONS[region]
	GameManager.flags["space_visited"] = true
	_build()
	_doors()
	_build_rooms()
	super._ready()
	$MentorGuide.hide()
	$MentorGuide.set_process(false)
	for layer in [get_node_or_null("Hud/EnemyIndicatorLayer"),get_node_or_null("Player/Hud/EnemyIndicatorLayer")]:
		if layer: layer.hide()
	_sky.shader = preload("cosmos.gdshader")
	var sky := ColorRect.new()
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.material = _sky
	$GameplayBackdrop.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var guide := CanvasLayer.new()
	guide.layer = 24
	add_child(guide)
	_hint = Label.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hint.position.y = 8
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_override("font", preload("res://ui/pixel_theme.gd").font())
	_hint.add_theme_font_size_override("font_size",10)
	_hint.add_theme_constant_override("outline_size",4)
	guide.add_child(_hint)
	var map_layer := CanvasLayer.new()
	map_layer.name = "SpaceMapHUD"
	map_layer.layer = 28
	add_child(map_layer)
	_chart = preload("res://ui/space_map.gd").new()
	_chart.stage = self
	map_layer.add_child(_chart)
	add_child(preload("space_memory.gd").new(region, _chart))
	if region == 0 and not GameManager.flags.get(Cinematic.ARRIVAL, false) and not GameManager.is_door_unlocked("space_regent_defeated"):
		add_child(Cinematic.new(false))


func _build() -> void:
	for rect: Rect2 in data.rects + [SECRET_ROOM]:
		for x in range(int(rect.position.x), int(rect.end.x),2):
			for z in range(int(rect.position.y),int(rect.end.y),2):
				cells[Vector2i(x,z)] = true
		var at := rect.get_center()
		var slab := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = rect.size
		var mat := ShaderMaterial.new()
		mat.shader = preload("star_floor.gdshader")
		mat.set_shader_parameter("span",rect.size)
		mat.set_shader_parameter("kind",region % 2)
		plane.material = mat
		slab.mesh = plane
		slab.position = Vector3(at.x,1,at.y)
		$Islands.add_child(slab)
		ARCH.body($Islands,Vector3(at.x,0.7,at.y),Vector3(rect.size.x,0.6,rect.size.y))
		ARCH.box($Islands,Vector3(at.x,0.35,at.y),Vector3(rect.size.x,0.7,rect.size.y),Color("120e1d"))
	for cell: Vector2i in cells:
		for edge in [Vector2i(2,0),Vector2i(-2,0),Vector2i(0,2),Vector2i(0,-2)]:
			if cells.has(cell+edge): continue
			var at := Vector3(cell.x+1+edge.x*0.5,5,cell.y+1+edge.y*0.5)
			ARCH.body($Islands,at,Vector3(0.18 if edge.x else 2.0,9,0.18 if edge.y else 2.0))
	for side in [-1, 1]:
		Art.fixture($Islands, "star_candelabra", Vector3(side * 6.4, 1.0, 31.4))
		Art.fixture($Islands, "void_obelisk_lamp", Vector3(side * 3.4, 1.0, 39.2))
		Art.ruin_rim($Islands, Vector3(side * 7.1, 1.0, 40.4), 0.90, region * 7 + side + 2)
	var room_lamps := ["astral_brazier", "star_candelabra", "void_obelisk_lamp", "eclipse_brazier"]
	for i in data.rooms.size():
		var room: Rect2 = data.rooms[i]
		var center := room.get_center()
		_label(Vector3(center.x,1,room.end.y-1),data.labels[i+1])
		var lamp_key: String = "eclipse_brazier" if region == 2 and i % 2 == 1 else room_lamps[(region + i) % room_lamps.size()]
		for side in [-1,1]:
			var at := Vector3(center.x+side*(room.size.x/2-1.4),1,room.position.y+1.3)
			Art.prop($Islands,"spire" if region==2 else "crystal",at,2.3)
			ARCH.body($Islands,at+Vector3.UP*0.55,Vector3(1.1,1.1,0.7))
			var lamp_at := Vector3(center.x + side * (room.size.x * 0.5 - 1.3), 1.0, room.end.y - 1.5)
			Art.fixture($Islands, lamp_key, lamp_at)
		Art.ruin_rim($Islands, Vector3(room.position.x + 1.2, 1.0, room.position.y + room.size.y * 0.5), 0.88, region * 11 + i)
	Art.prop($Islands,"planet",Vector3(-43,-3,10),11)
	Art.prop($Islands,"isle",Vector3(42,-2,-16),10)
	$WestCheckpoint.position = Vector3(-5,1,35)
	$WestCheckpoint.id = "space_crystal" if region==0 else "space_region_%d_crystal" % region


func _label(at: Vector3, title: String) -> void:
	var label := Label3D.new()
	label.text = title
	label.position = at + Vector3.UP*0.05
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 28
	label.pixel_size = 0.012
	label.outline_size = 10
	label.modulate = Color("b5c4d6")
	$Islands.add_child(label)


func _doors() -> void:
	var back := $Return
	back.position = Vector3(0,1,40)
	back.rotation = Vector3(0,PI,0)
	back.id = data.entry
	back.target_stage = "res://levels/level_1/%s.tscn" % data.prev
	back.target_door = data.back
	back.destination_prompt = "F · " + ("Garden" if region==0 else REGIONS[region-1].title)
	back.get_node("Spawn").position = Vector3(0,0,4)
	# Configuration happens after this scene child readied. Update its existing prompt too.
	back.get_node("InteractiveArea3D/Prompt").text = back.destination_prompt
	Art.prop($Islands,"arch",back.position,3.4)
	_exit = DOOR.instantiate()
	_exit.name = "Forward"
	_exit.position = Vector3(0,1,-9 if region==0 else (-23 if region==1 else -27))
	_exit.id = data.exit
	_exit.locked = true
	_exit.unlock_flag = "space_constellation_%d" % region
	_exit.target_stage = "res://levels/level_1/%s.tscn" % data.next
	_exit.target_door = ["space_archive_entry","space_bastion_entry","space_throne_entry"][region]
	_exit.show_door_sprite = false
	_exit.destination_prompt = "F · " + data.labels[-1]
	add_child(_exit)
	_exit.get_node("Spawn").position = Vector3(0,0,4)
	Art.prop($Islands,"arch",_exit.position,3.4)
	for side in [-1, 1]:
		Art.fixture($Islands, "eclipse_brazier" if region == 2 else "void_obelisk_lamp", _exit.position + Vector3(side * 3.1, 0.0, 1.4))
	_label(_exit.position+Vector3(0,3.8,0),data.labels[-1])


func _build_rooms() -> void:
	for i in data.rooms.size():
		var room: Rect2 = data.rooms[i]
		var center := room.get_center()
		var at := Vector3(center.x,1,center.y)
		var key := "space_zone_%d_%d" % [region,i]
		if GameManager.is_door_unlocked(key):
			_reward(key, at, not is_combat_room(i))
			continue
		if is_combat_room(i):
			battles[i] = {"wave": 0, "alive": 0, "wait": 0.45}
			continue
		var puzzle := Puzzle.new()
		puzzle.position = at
		$Islands.add_child(puzzle)
		puzzle.setup(Puzzle.ROUTES[region])
		puzzle.warp_requested.connect(_warp)
		puzzle.solved.connect(_solve.bind(i,key,at))
		puzzles[i] = puzzle
	_exit_seal = Art.mark($Islands, _exit.position + Vector3.BACK * 1.5, Vector2(5.0,0.4), false)
	_refresh_exit()
	# Keep the island off the chart. The same shimmer used by Basement marks the seam.
	_secret_cue = SECRET_CUE.attach($Islands, SECRET_ENTRY, 2.4, 2.2)
	Art.portal($Islands, SECRET_EXIT, false, 2.0, true)
	_label(SECRET_EXIT + Vector3.UP * 2.9, "Trở về")
	var seal := Art.prop($Islands, "seal", Vector3(60,1.04,31), 3.5)
	seal.offset = Vector2.ZERO
	seal.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	seal.axis = Vector3.AXIS_Y
	var echo := AnimatedSprite3D.new()
	echo.name = "StarEcho"
	echo.position = Vector3(60,2.2,31)
	echo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	echo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	echo.sprite_frames = SpriteFrames.new()
	var frames := Art.animation_frames(ECHOES[region], 3)
	echo.pixel_size = 2.65 / frames[0].get_width()
	for i in [0,1,2,3,2,1]:
		echo.sprite_frames.add_frame("default", frames[i])
	$Islands.add_child(echo)
	echo.play("default")
	for side in [-1,1]:
		Art.fixture($Islands, "star_candelabra", Vector3(60 + side * 4,1,31))
		Art.prop($Islands, "banner", Vector3(60 + side * 4,1,36), 1.9)
	if GameManager.is_door_unlocked("space_secret_%d" % region):
		_reveal(false)


func is_combat_room(i: int) -> bool:
	return PATROLS[region].has(i)


func _arena(i: int) -> Rect2:
	var room: Rect2 = data.rooms[i]
	# The library corridor stretches across the level. Keep its sentries and
	# their casts near the north gate, clear of the paths to the side rooms.
	if room.size.x > 24.0:
		return Rect2(room.get_center().x - 9.0, room.position.y, 18.0, room.size.y)
	return room


func _fight(i: int, delta: float) -> String:
	if not _arena(i).has_point(Vector2(player.position.x, player.position.z)):
		return "Đội canh gác ở giữa hành lang"
	var state: Dictionary = battles[i]
	var waves: Array = PATROLS[region][i]
	if state.alive == 0:
		state.wait -= delta
		if state.wait <= 0:
			_spawn_wave(i, waves[state.wave])
	var status := "Còn %d quái" % state.alive if state.alive else "Cổng đang mở"
	return "%s · Đợt %d/%d · %s" % [data.labels[i + 1], state.wave + 1, waves.size(), status]


func _spawn_wave(i: int, foes: Array) -> void:
	var room := _arena(i)
	var center := room.get_center()
	var dx := clampf(room.size.x * 0.34, 3.6, 7.5)
	var dz := clampf(room.size.y * 0.34, 3.0, 6.5)
	var candidates: Array[Vector3] = [
		Vector3(center.x - dx, 1, center.y - dz),
		Vector3(center.x + dx, 1, center.y + dz),
		Vector3(center.x + dx, 1, center.y - dz),
		Vector3(center.x - dx, 1, center.y + dz),
		Vector3(center.x - dx, 1, center.y),
		Vector3(center.x + dx, 1, center.y),
		Vector3(center.x, 1, center.y - dz),
		Vector3(center.x, 1, center.y + dz),
	]
	var pads: Array[Vector3] = []
	for pad in candidates:
		if pad.distance_to(player.position) >= 3.5:
			pads.append(pad)
	if pads.is_empty():
		pads.append(candidates[0])
		pads.append(candidates[1])
	var state: Dictionary = battles[i]
	state.alive = foes.size()
	for j in foes.size():
		var kind: int = foes[j]
		var mob = MANTA.instantiate()
		if kind != Foe.MANTA_RAY:
			mob.set_script(CREATURE)
			mob.creature = kind - 1
		mob.name = ["VoidManta", "CometWarden", "NebulaEye"][kind] + "_%d_%d_%d" % [i, state.wave, j]
		mob.territory = room
		mob.blink_a = pads[j % pads.size()]
		mob.blink_b = pads[(j + maxi(1, pads.size() / 2)) % pads.size()]
		mob.position = mob.blink_a
		mob.max_health = [60.0, 72.0, 90.0][region]
		mob.attack_damage = 3.0 + region * 0.5
		mob.cast_seconds = 1.0 - region * 0.1
		mob.exp_point_drop = 0
		mob.cast_offset = 0.45 * j
		mob._rest = 0.75 + mob.cast_offset
		mob.defeated.connect(_defeated.bind(i), CONNECT_ONE_SHOT)
		add_child(mob)
		var portal := Art.portal($Islands, mob.position, j % 2 == 1, 2.6)
		var fade := portal.create_tween()
		fade.tween_property(portal, "scale", Vector3.ZERO, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fade.tween_callback(portal.queue_free)


func _defeated(i: int) -> void:
	var state: Dictionary = battles[i]
	state.alive -= 1
	if state.alive > 0:
		return
	state.wave += 1
	if state.wave < PATROLS[region][i].size():
		state.wait = 1.25
		return
	var center: Vector2 = data.rooms[i].get_center()
	battles.erase(i)
	_solve(i, "space_zone_%d_%d" % [region, i], Vector3(center.x, 1, center.y))


func _refresh_exit() -> void:
	if puzzles.is_empty() and battles.is_empty() and _exit.is_locked():
		GameManager.unlock_door(_exit.unlock_flag)
	_exit_seal.visible = _exit.is_locked()


func _solve(i: int, key: String, at: Vector3) -> void:
	puzzles.erase(i)
	GameManager.unlock_door(key)
	_reward(key, at, not is_combat_room(i))
	_refresh_exit()


func _reveal(animated: bool) -> void:
	_secret_open = true
	_secret_cue.play_discovered_and_hide(animated)
	Art.portal($Islands, SECRET_ENTRY, true, 1.9, true)
	if animated:
		GameManager.unlock_door("space_secret_%d" % region)


func _warp(at: Vector3) -> void:
	player.velocity = Vector3.ZERO
	player.global_position = at + Vector3.UP * 0.06
	camera_rig.snap_to_target()


func _reward(key: String, at: Vector3, puzzle: bool) -> void:
	if GameManager.flags.has("chest_loot:"+key): return
	var chest := CHEST.instantiate()
	chest.chest_id = key
	chest.loot_profile = "late_puzzle" if puzzle else "wave"
	chest.use_map_art = true
	chest.offscreen_indicator_enabled = false
	chest.position = at
	add_child(chest)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_chart) or GameManager.is_changing(): return
	var p := player.global_position
	_sky.set_shader_parameter("drift",Vector2(p.x,p.z)*4)
	if player.time_core.active or player.is_talking or player.health <= 0:
		return
	if SECRET_ROOM.has_point(Vector2(p.x,p.z)):
		_hint.text = "Phòng ẩn · " + CLUES[region]
		if p.distance_to(SECRET_EXIT) < 1.1:
			_warp(SECRET_ENTRY + Vector3.LEFT * 2.5)
		return
	if p.distance_to(SECRET_ENTRY) < 1.1:
		if not _secret_open:
			_reveal(true)
		_warp(Vector3(60,1,34.5))
		return
	if p.distance_to(SECRET_ENTRY) < 3.0:
		_hint.text = "Bước vào khe sáng" if not _secret_open else "Lối vào phòng ẩn"
		return
	var progress := "%d/%d" % [data.rooms.size() - puzzles.size() - battles.size(),data.rooms.size()]
	_hint.text = "Dọn phòng · " + progress if _exit.is_locked() else "Cổng phía bắc đã mở"
	for i in data.rooms.size():
		if data.rooms[i].has_point(Vector2(p.x,p.z)):
			if battles.has(i):
				_hint.text = _fight(i, delta)
			elif puzzles.has(i):
				_hint.text = puzzles[i].update_player(p, delta)
			else:
				_hint.text = data.labels[i+1] + " · Hoàn thành · " + progress
			return
