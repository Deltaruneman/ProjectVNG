extends Label

func _init() -> void:
	add_theme_font_override("font", preload("res://ui/pixel_theme.gd").font())

## Scene-owned, bounded feedback survives the hit actor's death and pauses with gameplay.
const STATS := preload("res://scripts/combat_stats.gd")
const POOL := preload("res://scripts/scene_node_pool.gd")
const LIFETIME := 0.85
const MAX_NUMBERS := 64
const GROUP := &"combat_damage_numbers"
var anchor := Vector3.ZERO
var age := 0.0
var lane := 0.0
var drift_x := 0.0
var is_critical := false
var is_heal := false

static func _acquire(layer: CanvasLayer) -> Label:
	# Children are in spawn order. The spare bin is internal and never counted.
	var label: Label
	if layer.get_child_count() >= MAX_NUMBERS:
		label = layer.get_child(0) as Label
		label.remove_from_group(GROUP)
		layer.remove_child(label)
	else:
		label = POOL.take(layer, GROUP) as Label
	if label == null:
		return new()
	label.age = 0.0
	label.lane = 0.0
	label.drift_x = 0.0
	label.is_critical = false
	label.is_heal = false
	label.self_modulate = Color.WHITE
	label.modulate = Color.WHITE
	if label.has_meta("lost_health"):
		label.remove_meta("lost_health")
	return label


static func _present(layer: CanvasLayer, label: Label) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(label)
	label.reset_size()
	label.add_to_group(GROUP)
	label._process(0.0)

static func show_hit(actor: Node3D, lost_health: float, critical := false, element := "") -> void:
	if lost_health <= 0.0 or not actor.is_inside_tree() or not actor.is_visible_in_tree():
		return
	var scene := actor.get_tree().current_scene
	var camera := actor.get_viewport().get_camera_3d()
	if scene == null or camera == null:
		return
	var point := actor.global_position + Vector3.UP * 2.0
	var sprite := actor.get_node_or_null("Sprite3D") as Sprite3D
	if sprite != null:
		point = sprite.to_global(Vector3(0.0, sprite.get_aabb().end.y + 0.25, 0.0))
	if camera.is_position_behind(point) or not actor.get_viewport().get_visible_rect().has_point(camera.unproject_position(point)):
		return
	var layer := _ensure_layer(scene)
	var label = _acquire(layer)
	label.name = "DamageNumber"
	label.is_critical = critical
	label.text = str(maxi(1, STATS.whole(lost_health))) + ("!" if critical else "")
	label.anchor = point
	var seq := int(layer.get_meta("hit_sequence", 0))
	label.lane = float(seq % 3 - 1) * 12.0
	label.drift_x = float((seq % 5) - 2) * 8.0
	layer.set_meta("hit_sequence", seq + 1)
	label.add_theme_font_size_override("font_size", 17 if critical else 14)
	var color := Color("ff625a") if actor.is_in_group("player") else _element_color(element)
	label.add_theme_color_override("font_color", Color("ffad32") if critical else color)
	label.add_theme_color_override("font_outline_color", Color("561b16") if critical else Color("21121d"))
	label.add_theme_constant_override("outline_size", 3 if critical else 2)
	label.set_meta("lost_health", lost_health)
	_present(layer, label)


static func show_heal(actor: Node3D, healed_amount: float) -> void:
	if healed_amount <= 0.0 or not actor.is_inside_tree() or not actor.is_visible_in_tree():
		return
	var scene := actor.get_tree().current_scene
	var camera := actor.get_viewport().get_camera_3d()
	if scene == null or camera == null:
		return
	var point := actor.global_position + Vector3.UP * 2.1
	var sprite := actor.get_node_or_null("Sprite3D") as Sprite3D
	if sprite != null:
		point = sprite.to_global(Vector3(0.0, sprite.get_aabb().end.y + 0.3, 0.0))
	if camera.is_position_behind(point):
		return
	var layer := _ensure_layer(scene)
	var label = _acquire(layer)
	label.name = "HealNumber"
	label.is_heal = true
	label.text = "+" + str(maxi(1, STATS.whole(healed_amount)))
	label.anchor = point
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color("72ffa8"))
	label.add_theme_color_override("font_outline_color", Color("103121"))
	label.add_theme_constant_override("outline_size", 2)
	_present(layer, label)


static func show_callout(actor: Node3D, text_label: String, tint: Color, outline: Color = Color("161224"), emphasized := false) -> void:
	if text_label.is_empty() or not is_instance_valid(actor) or not actor.is_inside_tree() or not actor.is_visible_in_tree():
		return
	var scene := actor.get_tree().current_scene
	var camera := actor.get_viewport().get_camera_3d()
	if scene == null or camera == null:
		return
	var point := actor.global_position + Vector3.UP * 2.25
	var sprite := actor.get_node_or_null("Sprite3D") as Sprite3D
	if sprite != null:
		point = sprite.to_global(Vector3(0.0, sprite.get_aabb().end.y + 0.45, 0.0))
	if camera.is_position_behind(point):
		return
	var layer := _ensure_layer(scene)
	var label = _acquire(layer)
	label.name = "CombatCallout"
	label.is_critical = emphasized
	label.is_heal = not emphasized
	label.text = text_label
	label.anchor = point
	label.add_theme_font_size_override("font_size", 16 if emphasized else 13)
	label.add_theme_color_override("font_color", tint)
	label.add_theme_color_override("font_outline_color", outline)
	label.add_theme_constant_override("outline_size", 3 if emphasized else 2)
	_present(layer, label)


static func _ensure_layer(scene: Node) -> CanvasLayer:
	var layer := scene.get_node_or_null("CombatDamageNumbers") as CanvasLayer
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = "CombatDamageNumbers"
		layer.layer = 31
		scene.add_child(layer)
	return layer


static func _element_color(element: String) -> Color:
	match element:
		"fire": return Color("ff9352")
		"ice": return Color("86e0ff")
		"lightning": return Color("fff066")
		"wind": return Color("78ffd8")
	return Color("ffe08a")

func _process(delta: float) -> void:
	age += delta
	if age >= LIFETIME:
		remove_from_group(GROUP)
		POOL.recycle(self, GROUP, MAX_NUMBERS)
		return
	var camera := get_viewport().get_camera_3d()
	visible = camera != null and not camera.is_position_behind(anchor)
	if not visible:
		return
	var screen := camera.unproject_position(anchor)
	var t := clampf(age / LIFETIME, 0.0, 1.0)
	var ease_lift := 1.0 - pow(1.0 - t, 2.2)
	var lift := ease_lift * 42.0
	var x_arc := drift_x * ease_lift
	pivot_offset = size * 0.5
	if is_critical:
		var burst := 1.0 - clampf(age / 0.22, 0.0, 1.0)
		scale = Vector2.ONE * (1.06 + 0.52 * burst * burst)
		self_modulate = Color.WHITE.lerp(Color(1.0, 1.6, 3.5), burst)
		lift += 5.0 + 12.0 * (1.0 - burst * burst)
	else:
		var pop := 1.0 - clampf(age / 0.14, 0.0, 1.0)
		scale = Vector2.ONE * (1.0 + (0.28 if not is_heal else 0.22) * pop * pop)
	position = (screen + Vector2(lane + x_arc - size.x * 0.5, -size.y - lift)).round()
	modulate.a = clampf((LIFETIME - age) / 0.3, 0.0, 1.0)
