extends Stage
## Multi-region Tower of Gravity exploration, 90-degree gravity-twist wings, Gravity Slide Puzzles,
## and Pull/Push/Meteor combat rooms mirroring Tower of Space's motif.

const ARCH := preload("res://levels/level_1/castle_b2/architecture.gd")
const GVFX := preload("res://levels/level_1/orbit_art/gravity_vfx.gd")
const GRAV_MOB := preload("res://levels/level_1/orbit_art/gravity_mob.tscn")
const PUZZLE := preload("res://levels/level_1/orbit_art/gravity_puzzle.gd")
const CHEST := preload("res://levels/objects/experience_point/floor_clear_chest.tscn")
const DOOR := preload("res://levels/objects/door/door.tscn")
const UI_FEEDBACK := preload("res://ui/ui_feedback.gd")

enum Foe { PULLER, PUSHER, METEOR }

# Room index -> combat waves. One 90-degree twisted wing per region hosts a Gravity Slide Puzzle instead.
const PATROLS := [
	{
		0: [[Foe.PULLER, Foe.PUSHER], [Foe.PULLER, Foe.PUSHER, Foe.METEOR]],
		2: [[Foe.PUSHER, Foe.METEOR], [Foe.PUSHER, Foe.PULLER, Foe.METEOR]],
	},
	{
		0: [[Foe.PULLER, Foe.PUSHER, Foe.METEOR], [Foe.PULLER, Foe.PUSHER, Foe.PULLER]],
		2: [[Foe.PUSHER, Foe.PUSHER, Foe.METEOR], [Foe.PUSHER, Foe.PULLER, Foe.METEOR]],
		3: [[Foe.PULLER, Foe.PUSHER, Foe.METEOR], [Foe.PULLER, Foe.PUSHER, Foe.METEOR, Foe.PUSHER]],
	},
	{
		0: [[Foe.PULLER, Foe.PUSHER, Foe.METEOR], [Foe.PULLER, Foe.PUSHER, Foe.METEOR, Foe.PULLER]],
		1: [[Foe.PUSHER, Foe.METEOR, Foe.PULLER], [Foe.PUSHER, Foe.PULLER, Foe.METEOR, Foe.PUSHER]],
		3: [[Foe.PUSHER, Foe.PULLER, Foe.METEOR], [Foe.PULLER, Foe.PUSHER, Foe.METEOR, Foe.METEOR]],
	},
]

# Room index -> GravityPuzzle index (0, 1, 2)
const PUZZLE_ROOMS := [
	{1: 0},
	{1: 1},
	{2: 2},
]

const REGIONS := [
	{
		"title": "I · Vành Đai Đón Khách",
		"next": "orbit_observatory",
		"prev": "garden",
		"back": "garden_sealed",
		"entry": "orbit_entry",
		"exit": "orbit_exit_0",
		"next_entry": "orbit_observatory_entry",
		"rects": [
			Rect2(-8, 30, 16, 12), Rect2(-2, 24, 4, 6),
			Rect2(-10, 10, 20, 14),
			Rect2(-22, 14, 12, 4), Rect2(-38, 8, 16, 18),
			Rect2(10, 14, 12, 4), Rect2(22, 8, 16, 18),
			Rect2(-2, 0, 4, 10), Rect2(-8, -12, 16, 12),
		],
		"rooms": [
			Rect2(-10, 10, 20, 14),
			Rect2(-38, 8, 16, 18),
			Rect2(22, 8, 16, 18),
		],
		"labels": ["Thềm Quỹ Đạo", "Sân Đón Quỹ Đạo", "Vườn Đá Lơ Lửng · Giải Đố (+90°)", "Đài Cân Trọng Lực (-90°)", "Cổng đến Đài Thiên Cầu"],
		"twists": [
			{"room": 1, "zone": Rect2(-38, 8, 22, 18), "yaw": 90.0, "roll": 4.5, "start": Vector3(-11, 1, 16), "end": Vector3(-21, 1, 16), "tag": "⟳ Lối Xoay +90°"},
			{"room": 2, "zone": Rect2(16, 8, 22, 18), "yaw": -90.0, "roll": -4.5, "start": Vector3(11, 1, 16), "end": Vector3(21, 1, 16), "tag": "⟲ Lối Xoay -90°"},
		],
		"pulses": [
			{"pos": Vector3(16, 1, 16), "size": Vector2(4.0, 3.6), "push": Vector3.RIGHT},
		],
	},
	{
		"title": "II · Đài Thiên Cầu",
		"next": "orbit_foundry",
		"prev": "orbit",
		"back": "orbit_exit_0",
		"entry": "orbit_observatory_entry",
		"exit": "orbit_exit_1",
		"next_entry": "orbit_foundry_entry",
		"rects": [
			Rect2(-8, 30, 16, 12), Rect2(-2, 24, 4, 6),
			Rect2(-10, 10, 20, 14), Rect2(-2, 4, 4, 6),
			Rect2(-30, -10, 60, 14),
			Rect2(-30, 4, 4, 6), Rect2(26, 4, 4, 6),
			Rect2(-36, 10, 16, 16), Rect2(20, 10, 16, 16),
			Rect2(-2, -16, 4, 6), Rect2(-8, -28, 16, 12),
		],
		"rooms": [
			Rect2(-10, 10, 20, 14),
			Rect2(-36, 10, 16, 16),
			Rect2(20, 10, 16, 16),
			Rect2(-30, -10, 60, 14),
		],
		"labels": ["Tiền Sảnh", "Tiền Đài Thiên Cầu", "Cánh Tây · Giải Đố (-90°)", "Cánh Đông · Xung Đẩy (+90°)", "Đại Sảnh Thiên Cầu", "Cổng đến Pháo Đài Quỹ Đạo"],
		"twists": [
			{"room": 1, "zone": Rect2(-36, 7, 16, 19), "yaw": -90.0, "roll": -4.5, "start": Vector3(-28, 1, 4.5), "end": Vector3(-28, 1, 9.8), "tag": "⟲ Lối Xoay -90°"},
			{"room": 2, "zone": Rect2(20, 7, 16, 19), "yaw": 90.0, "roll": 4.5, "start": Vector3(28, 1, 4.5), "end": Vector3(28, 1, 9.8), "tag": "⟳ Lối Xoay +90°"},
		],
		"pulses": [
			{"pos": Vector3(28, 1, 7), "size": Vector2(3.6, 3.6), "push": Vector3.BACK},
		],
	},
	{
		"title": "III · Pháo Đài Quỹ Đạo",
		"next": "orbit_sanctum",
		"prev": "orbit_observatory",
		"back": "orbit_exit_1",
		"entry": "orbit_foundry_entry",
		"exit": "orbit_exit_2",
		"next_entry": "orbit_sanctum_entry",
		"rects": [
			Rect2(-8, 30, 16, 12), Rect2(-2, 24, 4, 6),
			Rect2(-12, 10, 24, 14), Rect2(-2, 4, 4, 6),
			Rect2(-12, -12, 24, 16),
			Rect2(-24, -6, 12, 4), Rect2(-40, -14, 16, 20),
			Rect2(12, -6, 12, 4), Rect2(24, -14, 16, 20),
			Rect2(-2, -18, 4, 6), Rect2(-8, -30, 16, 12),
		],
		"rooms": [
			Rect2(-12, 10, 24, 14),
			Rect2(-12, -12, 24, 16),
			Rect2(-40, -14, 16, 20),
			Rect2(24, -14, 16, 20),
		],
		"labels": ["Bệ Phóng Trọng Lực", "Trục Hấp Dẫn", "Vành Đai Xung Kích", "Phòng Thiên Thạch · Giải Đố (+90°)", "Kho Lõi Trọng Lực (-90°)", "Cổng đến Tâm Điểm Quỹ Đạo"],
		"twists": [
			{"room": 2, "zone": Rect2(-40, -14, 22, 20), "yaw": 90.0, "roll": 4.5, "start": Vector3(-13, 1, -4), "end": Vector3(-23, 1, -4), "tag": "⟳ Lối Xoay +90°"},
			{"room": 3, "zone": Rect2(18, -14, 22, 20), "yaw": -90.0, "roll": -4.5, "start": Vector3(13, 1, -4), "end": Vector3(23, 1, -4), "tag": "⟲ Lối Xoay -90°"},
		],
		"pulses": [
			{"pos": Vector3(18, 1, -4), "size": Vector2(4.0, 3.6), "push": Vector3.RIGHT},
		],
	},
]

@export_range(0, 2) var region := 0

var data: Dictionary
var cells := {}
var battles := {}
var puzzles := {}
var _chart: Control
var _hint: Label
var _shift_banner: Label
var _exit: Node3D
var _exit_seal: MeshInstance3D
var _pulses: Array[Dictionary] = []
var _pulse_clock := 0.0
var _active_yaw := 0.0
var _banner_time := 0.0


func _ready() -> void:
	data = REGIONS[region]
	GameManager.flags["orbit_visited"] = true
	_build()
	_doors()
	_build_rooms()
	super._ready()
	$MentorGuide.hide()
	$MentorGuide.set_process(false)
	for layer in [get_node_or_null("Hud/EnemyIndicatorLayer"), get_node_or_null("Player/Hud/EnemyIndicatorLayer")]:
		if layer:
			layer.hide()
	_build_sky()

	var guide := CanvasLayer.new()
	guide.layer = 24
	add_child(guide)
	_hint = Label.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hint.position.y = 8
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 10)
	_hint.add_theme_color_override("font_color", Color("e0f8ff"))
	_hint.add_theme_color_override("font_outline_color", Color("120726"))
	_hint.add_theme_constant_override("outline_size", 4)
	guide.add_child(_hint)

	_shift_banner = Label.new()
	_shift_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_shift_banner.position.y = 30
	_shift_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shift_banner.add_theme_font_size_override("font_size", 12)
	_shift_banner.add_theme_color_override("font_color", Color("ffd97d"))
	_shift_banner.add_theme_color_override("font_outline_color", Color("18082b"))
	_shift_banner.add_theme_constant_override("outline_size", 5)
	_shift_banner.hide()
	guide.add_child(_shift_banner)

	var map_layer := CanvasLayer.new()
	map_layer.name = "GravityMapHUD"
	map_layer.layer = 28
	add_child(map_layer)
	_chart = preload("res://ui/gravity_map.gd").new()
	_chart.stage = self
	map_layer.add_child(_chart)


func _build_sky() -> void:
	var sky := TextureRect.new()
	var gradient := Gradient.new()
	var palettes := [
		[Color("100822"), Color("301352"), Color("59268A")],
		[Color("0c061d"), Color("28104a"), Color("4f207d")],
		[Color("090418"), Color("230c42"), Color("631d7a")],
	]
	var pal: Array = palettes[region]
	gradient.colors = PackedColorArray([pal[0], pal[1], pal[2]])
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var tint := GradientTexture2D.new()
	tint.gradient = gradient
	tint.fill_to = Vector2.DOWN
	sky.texture = tint
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$GameplayBackdrop.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build() -> void:
	for rect: Rect2 in data.rects:
		for x in range(int(rect.position.x), int(rect.end.x), 2):
			for z in range(int(rect.position.y), int(rect.end.y), 2):
				cells[Vector2i(x, z)] = true
		var at := rect.get_center()
		var slab := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = rect.size
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://levels/level_1/orbit_art/masonry.gdshader")
		mat.set_shader_parameter("span", rect.size)
		mat.set_shader_parameter("bridge", minf(rect.size.x, rect.size.y) <= 5.0)
		mat.set_shader_parameter("ferry", false)
		plane.material = mat
		slab.mesh = plane
		slab.position = Vector3(at.x, 1.0, at.y)
		$Islands.add_child(slab)
		ARCH.body($Islands, Vector3(at.x, 0.5, at.y), Vector3(rect.size.x, 1.0, rect.size.y))
		ARCH.box($Islands, Vector3(at.x, 0.25, at.y), Vector3(rect.size.x, 1.4, rect.size.y), Color("392c58"))
		if minf(rect.size.x, rect.size.y) >= 12.0:
			_cliffs(Vector3(at.x, 1.0, at.y), rect.size)

	# Solid perimeter walls along chasm edges
	for cell: Vector2i in cells:
		for edge in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			if cells.has(cell + edge):
				continue
			var at := Vector3(cell.x + 1.0 + edge.x * 0.5, 5.0, cell.y + 1.0 + edge.y * 0.5)
			ARCH.body($Islands, at, Vector3(0.22 if edge.x else 2.0, 9.0, 0.22 if edge.y else 2.0))

	# Entry lamps & flowers
	for side: int in [-1, 1]:
		GVFX.relic($Islands, GVFX.Relic.LAMP, Vector3(side * 6.4, 1.0, 32.0), 2.5, true)
		GVFX.relic($Islands, GVFX.Relic.FLOWERS, Vector3(side * 6.8, 1.0, 39.2), 2.4)

	# Room landmarks & labels
	for i in data.rooms.size():
		var room: Rect2 = data.rooms[i]
		var center := room.get_center()
		_label(Vector3(center.x, 1.0, room.end.y - 1.0), str(data.labels[i + 1]))
		var is_puzzle := is_puzzle_room(i)
		for side: int in [-1, 1]:
			var lamp_at := Vector3(center.x + side * (room.size.x * 0.5 - 1.3), 1.0, room.position.y + 1.4)
			GVFX.relic($Islands, GVFX.Relic.LAMP, lamp_at, 2.4, true)
			if not is_puzzle:
				ARCH.body($Islands, lamp_at + Vector3.UP * 0.55, Vector3(0.9, 1.1, 0.7))
		if is_puzzle:
			# Floating rotated corner monoliths reinforcing the shifted-gravity feel
			for sx: int in [-1, 1]:
				for sz: int in [-1, 1]:
					var shard := ARCH.box($Islands, Vector3(center.x + sx * (room.size.x * 0.5 + 1.6), 2.6, center.y + sz * (room.size.y * 0.5 + 1.2)), Vector3(1.1, 2.8, 1.1), Color("4f3678"))
					shard.rotation_degrees = Vector3(18.0 * sx, 25.0, 35.0 * sz)
		elif i == 0 or (region == 1 and i == 3):
			GVFX.relic($Islands, GVFX.Relic.ORRERY, Vector3(center.x, 1.0, room.position.y + 2.2), 3.6, true)
		else:
			GVFX.relic($Islands, GVFX.Relic.FLOWERS, Vector3(room.position.x + 1.8, 1.0, room.end.y - 2.0), 2.4)

	# Twisted 90-degree Gravity Bridges (physically rotating arches & energy rails!)
	for twist_cfg: Dictionary in data.twists:
		_build_twisted_bridge(twist_cfg)

	# Bridge gravity pulse strips
	for pulse_cfg: Dictionary in data.pulses:
		var p_pos: Vector3 = pulse_cfg.pos
		var p_size: Vector2 = pulse_cfg.size
		var tile := GVFX.mark($Islands, p_pos, p_size, false, GVFX.PUSH_COLOR)
		_pulses.append({"pos": p_pos, "size": p_size, "push": pulse_cfg.push, "mark": tile})

	$WestCheckpoint.position = Vector3(-5.0, 1.0, 35.0)
	$WestCheckpoint.id = "orbit_crystal" if region == 0 else "orbit_region_%d_crystal" % region


func _build_twisted_bridge(cfg: Dictionary) -> void:
	var start: Vector3 = cfg.start
	var finish: Vector3 = cfg.end
	var target_yaw: float = float(cfg.yaw)
	var span := finish - start
	var forward := span.normalized()
	var along_x := absf(forward.x) > absf(forward.z)
	var ribs := 5
	for i in ribs:
		var frac := float(i) / float(ribs - 1)
		var pos := start.lerp(finish, frac)
		var twist_rad := deg_to_rad(target_yaw * frac)
		var frame := Node3D.new()
		frame.position = pos + Vector3.UP * 1.4
		# Rotate frame progressively around the bridge travel axis from 0° -> ±90°!
		if along_x:
			frame.rotation.x = twist_rad
		else:
			frame.rotation.z = -twist_rad
		$Islands.add_child(frame)
		var rail_color := GVFX.PUSH_COLOR if target_yaw > 0.0 else GVFX.PULL_COLOR
		var lateral := Vector3.BACK if along_x else Vector3.RIGHT
		# Twin glowing gravity pillars + overhead twisted beam
		for side: int in [-1, 1]:
			ARCH.box(frame, lateral * (side * 2.15), Vector3(0.28, 3.0, 0.28), Color("5b4384"))
			ARCH.box(frame, lateral * (side * 1.98), Vector3(0.10, 2.8, 0.10), rail_color)
		var beam_size := Vector3(0.24, 0.22, 4.4) if along_x else Vector3(4.4, 0.22, 0.24)
		ARCH.box(frame, Vector3.UP * 1.5, beam_size, Color("d9a34a"))
		var glow_size := Vector3(0.10, 0.10, 4.2) if along_x else Vector3(4.2, 0.10, 0.10)
		ARCH.box(frame, Vector3.UP * 1.35, glow_size, rail_color)
	_label(start + Vector3.UP * 2.7, str(cfg.tag))


func _cliffs(center: Vector3, span: Vector2) -> void:
	for side: int in [-1, 1]:
		for axis: int in [0, 1]:
			var count := int(span[axis] / 4.0)
			for i in count:
				var depth := 2.6 + absf(sin(i * 6.5 + center.x)) * 4.2
				var shift: float = 4.0 * i + 2.0 - span[axis] * 0.5
				var rim: float = side * (span[1 - axis] * 0.5 - 0.8)
				var at := center + Vector3(shift if axis == 0 else rim, -depth * 0.5 - 0.6, rim if axis == 0 else shift)
				ARCH.box($Islands, at, Vector3(2.2, depth, 2.2), Color("453360"))


func _label(at: Vector3, title: String) -> void:
	var label := Label3D.new()
	label.text = title
	label.position = at + Vector3.UP * 0.08
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 28
	label.pixel_size = 0.012
	label.outline_size = 10
	label.modulate = Color("d8c8ff")
	$Islands.add_child(label)


func _doors() -> void:
	var back := $Return
	back.position = Vector3(0.0, 1.0, 40.0)
	back.rotation = Vector3(0.0, PI, 0.0)
	back.id = data.entry
	back.target_stage = "res://levels/level_1/%s.tscn" % data.prev
	back.target_door = data.back
	back.destination_prompt = "F · " + ("Garden" if region == 0 else str(REGIONS[region - 1].title))
	back.get_node("Spawn").position = Vector3(0.0, 0.0, 4.0)
	back.get_node("InteractiveArea3D/Prompt").text = back.destination_prompt
	GVFX.relic($Islands, GVFX.Relic.ARCH, back.position, 4.2)

	_exit = DOOR.instantiate()
	_exit.name = "Forward"
	_exit.position = Vector3(0.0, 1.0, -9.0 if region == 0 else (-25.0 if region == 1 else -27.0))
	_exit.id = data.exit
	_exit.locked = true
	_exit.unlock_flag = "orbit_gate_%d" % region
	_exit.target_stage = "res://levels/level_1/%s.tscn" % data.next
	_exit.target_door = data.next_entry
	_exit.show_door_sprite = false
	_exit.destination_prompt = "F · " + str(data.labels[-1])
	add_child(_exit)
	_exit.get_node("Spawn").position = Vector3(0.0, 0.0, 4.0)
	GVFX.relic($Islands, GVFX.Relic.ARCH, _exit.position, 4.2)
	for side: int in [-1, 1]:
		GVFX.relic($Islands, GVFX.Relic.LAMP, _exit.position + Vector3(side * 3.4, 0.0, 1.5), 2.6, true)
	_label(_exit.position + Vector3(0.0, 4.0, 0.0), str(data.labels[-1]))


func _room_twist_yaw(room_index: int) -> float:
	for cfg: Dictionary in data.twists:
		if int(cfg.room) == room_index:
			return float(cfg.yaw)
	return 0.0


func _build_rooms() -> void:
	for i in data.rooms.size():
		var room: Rect2 = data.rooms[i]
		var center := room.get_center()
		var at := Vector3(center.x, 1.0, center.y)
		var key := "orbit_zone_%d_%d" % [region, i]
		if GameManager.is_door_unlocked(key):
			_reward(key, at)
			continue
		if is_puzzle_room(i):
			var pz := PUZZLE.new()
			pz.position = at
			$Islands.add_child(pz)
			pz.setup(int(PUZZLE_ROOMS[region][i]), _room_twist_yaw(i))
			pz.solved.connect(_solve_room.bind(i, key, at))
			puzzles[i] = pz
		else:
			battles[i] = {"wave": 0, "alive": 0, "wait": 0.45}
	_exit_seal = GVFX.mark($Islands, _exit.position + Vector3.BACK * 1.6, Vector2(5.4, 0.44), false, GVFX.PULL_COLOR)
	_refresh_exit()


func is_combat_room(i: int) -> bool:
	return PATROLS[region].has(i)


func is_puzzle_room(i: int) -> bool:
	return PUZZLE_ROOMS[region].has(i)


func _arena(i: int) -> Rect2:
	var room: Rect2 = data.rooms[i]
	if room.size.x > 26.0:
		return Rect2(room.get_center().x - 10.0, room.position.y, 20.0, room.size.y)
	return room


func _fight(i: int, delta: float) -> String:
	if not _arena(i).has_point(Vector2(player.position.x, player.position.z)):
		return "Đội canh trọng lực ở giữa đại sảnh"
	var state: Dictionary = battles[i]
	var waves: Array = PATROLS[region][i]
	if state.alive == 0:
		state.wait -= delta
		if state.wait <= 0.0:
			_spawn_wave(i, waves[state.wave])
	var status: String = ("Còn %d quái" % int(state.alive)) if int(state.alive) > 0 else "Đợt tiếp theo..."
	return "%s · Đợt %d/%d · %s" % [str(data.labels[i + 1]), int(state.wave) + 1, waves.size(), status]


func _spawn_wave(i: int, foes: Array) -> void:
	var room := _arena(i)
	var center := room.get_center()
	var dx := clampf(room.size.x * 0.34, 3.6, 7.8)
	var dz := clampf(room.size.y * 0.34, 3.2, 6.5)
	var candidates: Array[Vector3] = [
		Vector3(center.x - dx, 1.0, center.y - dz),
		Vector3(center.x + dx, 1.0, center.y + dz),
		Vector3(center.x + dx, 1.0, center.y - dz),
		Vector3(center.x - dx, 1.0, center.y + dz),
		Vector3(center.x - dx, 1.0, center.y),
		Vector3(center.x + dx, 1.0, center.y),
		Vector3(center.x, 1.0, center.y - dz),
		Vector3(center.x, 1.0, center.y + dz),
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
		var mob := GRAV_MOB.instantiate()
		mob.kind = kind
		mob.name = ["VortexCore", "RepulsorGolem", "MeteorAcolyte"][kind] + "_%d_%d_%d" % [i, state.wave, j]
		mob.territory = room
		mob.deck_y = 1.0
		mob.blink_a = pads[j % pads.size()]
		mob.blink_b = pads[(j + maxi(1, pads.size() / 2)) % pads.size()]
		mob.position = mob.blink_a
		mob.max_health = [95.0, 108.0, 122.0][region]
		mob.attack_damage = 3.5 + region * 0.45
		mob.cast_seconds = 1.15 - region * 0.08
		mob.exp_point_drop = 0
		mob.cast_offset = 0.45 * j
		mob._rest = 0.75 + mob.cast_offset
		mob.defeated.connect(_defeated.bind(i), CONNECT_ONE_SHOT)
		add_child(mob)
		GVFX.spawn_flash($Islands, mob.position, GVFX.PUSH_COLOR if kind == Foe.PUSHER else GVFX.PULL_COLOR)


func _defeated(i: int) -> void:
	if not battles.has(i):
		return
	var state: Dictionary = battles[i]
	state.alive -= 1
	if state.alive > 0:
		return
	state.wave += 1
	if state.wave < PATROLS[region][i].size():
		state.wait = 1.2
		return
	var center: Vector2 = data.rooms[i].get_center()
	battles.erase(i)
	_solve_room(i, "orbit_zone_%d_%d" % [region, i], Vector3(center.x, 1.0, center.y))


func _solve_room(i: int, key: String, at: Vector3) -> void:
	puzzles.erase(i)
	GameManager.unlock_door(key)
	_reward(key, at)
	_refresh_exit()


func _refresh_exit() -> void:
	if battles.is_empty() and puzzles.is_empty() and _exit.is_locked():
		GameManager.unlock_door(_exit.unlock_flag)
	if is_instance_valid(_exit_seal):
		_exit_seal.visible = _exit.is_locked()


func _reward(key: String, at: Vector3) -> void:
	if GameManager.flags.has("chest_loot:" + key):
		return
	var chest := CHEST.instantiate()
	chest.chest_id = key
	chest.use_map_art = true
	chest.offscreen_indicator_enabled = false
	chest.name = "Chest_" + key
	chest.position = at
	add_child(chest)


func _update_gravity_camera(p: Vector3, delta: float) -> void:
	var target_yaw := 0.0
	var target_roll := 0.0
	for cfg: Dictionary in data.twists:
		var z_rect: Rect2 = cfg.zone
		if z_rect.has_point(Vector2(p.x, p.z)):
			target_yaw = float(cfg.yaw)
			target_roll = float(cfg.roll)
			break
	if not is_equal_approx(target_yaw, _active_yaw):
		_active_yaw = target_yaw
		camera_rig.stage_yaw_degrees = target_yaw
		camera_rig.stage_roll_degrees = target_roll
		UI_FEEDBACK.play(self, "page_open", 0.92 if target_yaw != 0.0 else 1.12, -5.0)
		GVFX.vortex($Islands, Vector3(p.x, 1.0, p.z), 4.2, GVFX.PUSH_COLOR if target_yaw > 0.0 else GVFX.PULL_COLOR, 0.75, true)
		_banner_time = 2.0
		if is_instance_valid(_shift_banner):
			if target_yaw > 0.0:
				_shift_banner.text = "⟳ TRỌNG LỰC XOAY +90°"
			elif target_yaw < 0.0:
				_shift_banner.text = "⟲ TRỌNG LỰC XOAY -90°"
			else:
				_shift_banner.text = "✦ TRỌNG LỰC TRỞ VỀ 0°"
			_shift_banner.show()
	if _banner_time > 0.0:
		_banner_time = maxf(0.0, _banner_time - delta)
		if is_instance_valid(_shift_banner):
			_shift_banner.modulate.a = clampf(_banner_time / 0.6, 0.0, 1.0)
			if _banner_time <= 0.0:
				_shift_banner.hide()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_chart) or GameManager.is_changing():
		return
	var p := player.global_position
	_update_gravity_camera(p, delta)
	if player.time_core.active or player.is_talking or player.health <= 0.0:
		return

	# Periodic gravity pulse strips on side bridges
	var prev_cycle := fmod(_pulse_clock, 3.6)
	_pulse_clock += delta
	var cycle := fmod(_pulse_clock, 3.6)
	for entry in _pulses:
		var m: MeshInstance3D = entry.mark
		var p_pos: Vector3 = entry.pos
		var p_size: Vector2 = entry.size
		if is_instance_valid(m):
			m.visible = cycle < 2.0
			m.mesh.material.set_shader_parameter("progress", minf(cycle / 1.7, 1.0))
		if cycle >= 1.7 and prev_cycle < 1.7:
			GVFX.burst($Islands, p_pos, 3.4, GVFX.PUSH_COLOR)
			if absf(p.x - p_pos.x) <= p_size.x * 0.5 and absf(p.z - p_pos.z) <= p_size.y * 0.5 and p.y < 2.5:
				var push_dir: Vector3 = entry.push
				var hurt := player.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
				if hurt != null:
					hurt.take_damage(push_dir, 0.85, self)

	var cleared_count: int = data.rooms.size() - battles.size() - puzzles.size()
	var progress := "%d/%d" % [cleared_count, data.rooms.size()]
	_hint.text = "Dọn khu trọng lực · " + progress if _exit.is_locked() else "Cổng phía bắc đã mở · Tiến sang khu tiếp theo"
	for i in data.rooms.size():
		if data.rooms[i].has_point(Vector2(p.x, p.z)):
			if battles.has(i):
				_hint.text = _fight(i, delta)
			elif puzzles.has(i):
				_hint.text = puzzles[i].update_player(p, delta)
			else:
				_hint.text = str(data.labels[i + 1]) + " · Hoàn thành · " + progress
			return
