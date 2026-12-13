extends Stage

const ARCH := preload("res://levels/level_1/castle_b2/architecture.gd")
const CLOUD := preload("res://assets/vendor/Quaternius_Clouds_CC0/cloud-wide.glb")
const EFFECTS := preload("res://assets/bosses/chronos/chronos_effects.tres")
const CHRONOS := preload("res://scenes/enemies/chronos/chronos.gd")
const CLEAR_FLAG := "castle_summit_chronos_defeated"
const RADIUS := 10.4
const BRASS := Color("c4995d")
const STONE := Color("4d536b")
const DAY_STONE := Color("786354")
const NIGHT_STONE := Color("414569")

@onready var arena: Node3D = $Arena
@onready var boss: CHRONOS = $Arena/Chronos
@onready var gate: StaticBody3D = $Arena/EntryGate
@onready var message: Label = $EncounterHUD/Message

var marks: Array[Sprite3D] = []
var hour_hand: Node3D
var minute_hand: Node3D
var hand_target: HurtArea3D
var hand_shadow: Node3D
var _cleared := false
var _court_material: ShaderMaterial
var _court_tint := DAY_STONE
var _portal_material: ShaderMaterial
var _portal_phase := 0.0


func _ready() -> void:
	_build_courtyard()
	_build_sky_portal()
	var surface := $Arena/Platform/Surface as MeshInstance3D
	_court_material = surface.mesh.surface_get_material(0).duplicate() as ShaderMaterial
	surface.material_override = _court_material
	_court_material.set_shader_parameter("stone_tint", _court_tint)
	_court_material.set_shader_parameter("day_tint", DAY_STONE)
	_court_material.set_shader_parameter("night_tint", NIGHT_STONE)
	_cleared = GameManager.is_door_unlocked(CLEAR_FLAG)
	boss.defeated.connect(_on_chronos_defeated)
	if _cleared:
		boss.hide()
		boss.queue_free()
		$Victory.show()
	_update_gate(false)
	super._ready()
	$GameplayBackdrop.hide()
	$WorldEnvironment.environment.background_mode = Environment.BG_SKY
	player.set_collision_mask_value(9, true)
	message.hide()


func _physics_process(delta: float) -> void:
	_portal_phase += delta
	if is_instance_valid(_portal_material):
		_portal_material.set_shader_parameter("phase", _portal_phase)
	var fighting: bool = is_instance_valid(boss) and boss.active and not _cleared
	var framing := (arena.global_position - player.global_position).limit_length(3.0) if fighting else Vector3.ZERO
	framing.y = 1.3
	camera_rig.focus_offset = camera_rig.focus_offset.lerp(framing, minf(1.0, delta * 3.0))
	camera_rig.camera.fov = lerpf(camera_rig.camera.fov, 41.0 if fighting else 35.0, minf(1.0, delta * 3.0))
	if _cleared or not is_instance_valid(boss) or not is_instance_valid(player):
		return
	var offset := player.global_position - arena.global_position
	if not boss.active and offset.z > -7.1 and Vector2(offset.x, offset.z).length() < RADIUS - 0.5 \
			and absf(offset.y) < 1.0 and player.is_on_floor() and player.health > 0 \
			and not GameManager.is_changing() and not player.is_talking:
		if not GameManager.flags.get("story_chronos_arrival", false):
			$ArcanaStory.queue_scene("chronos_arrival")
			return
		_update_gate(true)
		boss.begin_encounter(player)
		$MentorGuide.set_process(false)
		$MentorGuide.hide()
	if not boss.active:
		return
	if boss.night and boss._transition_type == &"":
		$ArcanaStory.say("night", "Elemental — Khoan. Sao ông ấy henshin được?\nCuốn Sổ — Ông ấy có sách riêng.")
	_court_tint = _court_tint.lerp(NIGHT_STONE if boss.night else DAY_STONE, minf(1.0, delta * 3.0))
	_court_material.set_shader_parameter("stone_tint", _court_tint)
	var hour_angle := boss.hour_angle()
	_court_material.set_shader_parameter("chaos_amount", 1.0 if boss.phase == 3 else 0.0)
	_court_material.set_shader_parameter("clock_normal", Vector2(cos(hour_angle), sin(hour_angle)))
	hour_hand.rotation.y = PI / 2.0 - hour_angle
	hand_shadow.rotation.y = hour_hand.rotation.y
	hand_shadow.visible = boss.shadow_visible()
	minute_hand.visible = boss.phase >= 2 and boss._transition_type != &"install"
	minute_hand.rotation.y = PI / 2.0 - boss.minute_angle()
	# The hour hand remains breakable after the minute hand arrives.
	hand_target.collision_layer = 16 if boss.can_break_hand() else 0
	for i in marks.size():
		var state: StringName = boss.mark_state(i)
		marks[i].texture = EFFECTS.get_frame_texture(state, 0)
		marks[i].modulate = Color(1.0, 0.68, 0.68) if state == &"switch_broken" and sin(boss._encounter_elapsed * 15.0) < 0 else Color.WHITE
	message.text = boss.encounter_hint()
	message.show()


func _update_gate(closed: bool) -> void:
	gate.visible = closed
	gate.get_node("Barrier").set_deferred("disabled", not closed)


func _build_sky_portal() -> void:
	var arch := Node3D.new()
	arch.name = "SkyPortalArch"
	gate.add_child(arch)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("737d99")
	stone.metallic = 0.18
	stone.roughness = 0.62
	var gold := StandardMaterial3D.new()
	gold.albedo_color = BRASS
	gold.metallic = 0.68
	gold.roughness = 0.3
	gold.emission_enabled = true
	gold.emission = Color("6d4822")
	for side in [-1.0, 1.0]:
		var column_mesh := CylinderMesh.new()
		column_mesh.top_radius = 0.34
		column_mesh.bottom_radius = 0.48
		column_mesh.height = 4.7
		var column := _portal_piece(arch, "PearlColumn", column_mesh, Vector3(side * 3.0, 2.35, 0.0), stone)
		column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var capital_mesh := BoxMesh.new()
		capital_mesh.size = Vector3(0.98, 0.32, 0.76)
		_portal_piece(arch, "GoldCapital", capital_mesh, Vector3(side * 3.0, 4.65, 0.0), gold)
	var crown_mesh := TorusMesh.new()
	crown_mesh.inner_radius = 2.88
	crown_mesh.outer_radius = 3.16
	crown_mesh.rings = 48
	crown_mesh.ring_segments = 10
	var crown := _portal_piece(arch, "GoldenCrown", crown_mesh, Vector3(0.0, 2.75, 0.0), gold)
	crown.rotation.x = PI / 2.0
	crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var veil := MeshInstance3D.new()
	veil.name = "MistVeil"
	var veil_mesh := PlaneMesh.new()
	veil_mesh.size = Vector2(5.72, 4.95)
	veil.mesh = veil_mesh
	veil.position = Vector3(0.0, 2.55, 0.04)
	veil.rotation.x = PI / 2.0
	_portal_material = ShaderMaterial.new()
	_portal_material.shader = load("res://levels/level_1/castle_b2/mist_veil.gdshader") as Shader
	_portal_material.set_shader_parameter("opacity", 0.78)
	veil.material_override = _portal_material
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arch.add_child(veil)


func _portal_piece(parent: Node3D, label: String, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = mesh
	piece.position = at
	piece.material_override = material
	parent.add_child(piece)
	return piece


func _on_chronos_defeated() -> void:
	_cleared = true
	_update_gate(false)
	_court_material.set_shader_parameter("chaos_amount", 0.0)
	_court_material.set_shader_parameter("stone_tint", DAY_STONE)
	minute_hand.hide()
	hand_shadow.hide()
	GameManager.flags[CLEAR_FLAG] = true
	if not GameManager.reward_floor_clear("castle_summit"):
		GameManager.save_game()
	GameManager.save_nearest_checkpoint(self)
	message.text = "Thiên Đồng Đài đã trở lại đúng nhịp"
	message.show()
	$Victory.show()


func _build_courtyard() -> void:
	var terrace := $Terrace
	var floor_tiles := ARCH.floor_map(terrace, "LandingTiles", [Rect2(-4, -8, 8, 8)], 24)
	floor_tiles.collision_layer = 0
	for x in [-4.0, 4.0]:
		ARCH.body(terrace, Vector3(x, 3.0, -3.5), Vector3(0.35, 4, 8.5))
		ARCH.box(terrace, Vector3(x, 1.55, -3.5), Vector3(0.35, 1.1, 8.5), STONE)
		ARCH.box(terrace, Vector3(x, 2.14, -3.5), Vector3(0.47, 0.12, 8.5), BRASS)
	ARCH.body(terrace, Vector3(0, 3.0, -8.1), Vector3(8.4, 4, 0.35))
	ARCH.box(terrace, Vector3(0, 1.55, -8.1), Vector3(8.4, 1.1, 0.35), STONE)
	for i in 24:
		var angle := (float(i) + 0.5) * TAU / 24.0
		var outward := mark_axis(angle)
		var wall_rotation := Basis(Vector3.UP, -angle)
		var at := outward * RADIUS
		if not (outward.z < -0.9 and absf(at.x) < 3.1):
			ARCH.body(arena, at + Vector3.UP * 2.0, Vector3(2.85, 4.0, 0.38), 1, wall_rotation)
			ARCH.box(arena, at + Vector3.UP * 0.48, Vector3(2.85, 0.96, 0.38), STONE).basis = wall_rotation
			ARCH.box(arena, at + Vector3.UP * 1.0, Vector3(2.85, 0.12, 0.48), BRASS).basis = wall_rotation
		ARCH.box(arena, outward * 7.7 + Vector3.UP * 0.035, Vector3(2.04, 0.025, 0.075), BRASS).basis = Basis(Vector3.UP, PI / 2.0 - angle)
	for i in 12:
		var axis := mark_axis(float(i) * TAU / 12.0)
		var mark := _floor_art(&"switch_ready", arena, 0.019, Vector2.ZERO)
		mark.position = axis * 8.9 + Vector3.UP * 0.09
		marks.append(mark)
		var number := ARCH.sign(arena, axis * 9.85 + Vector3.UP * 0.11, str(12 if i == 0 else i), 84)
		number.pixel_size = 0.01
		number.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		number.rotation.x = -PI / 2.0
		number.modulate = Color("f7d89d")
		if i % 2 == 0 and i != 0:
			var column := axis * 10.45
			ARCH.box(arena, column + Vector3.UP * 1.32, Vector3(0.52, 2.64, 0.52), STONE)
			ARCH.box(arena, column + Vector3.UP * 2.7, Vector3(0.73, 0.18, 0.73), BRASS)
	for i in 8:
		var angle := float(i) * TAU / 8.0
		var cloud := CLOUD.instantiate() as Node3D
		arena.add_child(cloud)
		cloud.position = mark_axis(angle) * (16.5 + float(i % 3)) + Vector3.DOWN * (2.8 + float(i % 2))
		cloud.scale = Vector3(2.3, 1.1, 2.5)
		cloud.rotate_y(angle)
	hour_hand = _make_hand("HourHand", &"hour_hand", 0.12, Vector2(6, 3), 0.13)
	minute_hand = _make_hand("MinuteHand", &"minute_hand", 0.14, Vector2(11, 3), 0.19)
	minute_hand.hide()
	hand_shadow = _make_hand("HourShadow", &"hand_shadow", 0.048, Vector2(31, 3), 0.17)
	hand_shadow.hide()
	hand_target = HurtArea3D.new()
	hand_target.name = "BreakableHourGear"
	hand_target.position = Vector3(5.1, 0.5, 0)
	hand_target.collision_layer = 0
	hand_target.collision_mask = 0
	hand_target.monitoring = false
	var collider := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.65
	collider.shape = sphere
	hand_target.add_child(collider)
	hour_hand.add_child(hand_target)
	hand_target.hurt.connect(_on_hand_hit)
	_make_hand_tip(hour_hand)
	hour_hand.rotation.y = PI / 2.0
	hand_shadow.rotation.y = PI / 2.0


func _make_hand(label: String, texture: StringName, elevation: float, pivot: Vector2, pixel: float) -> Node3D:
	var mount := Node3D.new()
	mount.name = label
	arena.add_child(mount)
	mount.position.y = elevation
	var hand := _floor_art(texture, mount, pixel, pivot)
	if texture != &"hand_shadow":
		hand.scale.y = 0.65
	return mount


func _make_hand_tip(mount: Node3D) -> void:
	var tip := _floor_art(&"rolling_obstacle", mount, 0.017, Vector2.ZERO)
	tip.position = Vector3(5.1, 0.025, 0)


func _floor_art(animation: StringName, parent: Node3D, pixel: float, offset: Vector2) -> Sprite3D:
	var image := Sprite3D.new()
	image.texture = EFFECTS.get_frame_texture(animation, 0)
	image.rotation.x = -PI / 2.0
	image.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	image.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	image.pixel_size = pixel
	image.offset = offset
	parent.add_child(image)
	return image


func _on_hand_hit(_direction: Vector3, damage: float) -> void:
	if damage > 0.0 and is_instance_valid(boss):
		boss.break_hand()


static func mark_axis(angle: float) -> Vector3:
	return Vector3(sin(angle), 0.0, -cos(angle))
