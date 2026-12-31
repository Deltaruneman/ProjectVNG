class_name PlayerHUD
extends CanvasLayer

const ITEM_CATALOG := preload("res://scripts/item_catalog.gd")
const CHEST_TOAST_LIMIT := 3
const ITEM_RECEIPT_READ_SECONDS := 1.15
const COMBAT_STATS := preload("res://scripts/combat_stats.gd")

const STATUS_ICONS := preload("res://scripts/status_icons.gd")
const POISON_POTION := preload("res://scenes/objects/poison_potion.gd")
const HUD_GOLD := Color("ffcf78")
const MOBILE_ART := preload("res://ui/pixel_theme.gd")
const UI_FEEDBACK := preload("res://ui/ui_feedback.gd")
const BATTLE_FX := preload("res://scenes/player/battle_vfx.gd")
const HEALTH_ICON := preload("res://assets/ui/hud_symbols/health-heart-v1.png")
const GOLD_COIN_ICON_PATH := "res://assets/ui/arcana/icon-gold-coin.png"
const EMPTY_ACTIVE_ICON := preload("res://assets/ui/hud_symbols/empty-active-v1.png")
const EMPTY_ULTIMATE_ICON := preload("res://assets/ui/hud_symbols/empty-ultimate-v1.png")

const SKILL_ICON_ROOT := "res://assets/ui/skill_icons_v1/"
const BASIC_DAGGER_ICON := "res://assets/sprites/object/blade/blade_throw_1.png"
const SKILL_TREE_BOOK_ICON_SHEET := "res://assets/ui/craftpix-net-809047-free-animated-magic-book-pixel-art-asset-pack/PNG/Open_book.png"
const SKILL_TREE_BOOK_ICON_REGION := Rect2(829.0, 628.0, 246.0, 183.0)
const MENU_CANVAS_LAYER := 100
const REFERENCE_UI_SCALE := 0.6
const REFERENCE_EXP_BAR_WIDTH := 212.0
const REFERENCE_EXP_CENTER_RATIO := 0.473

# Kích thước skill bar (chỉnh ở đây)
const SLOT_INK := Color("321d28")
const SLOT_EDGE := Color("d49850")
const SLOT_PRESSED := Color("832526")
const SLOT_W := 36.0
const SLOT_H := 36.0
const SLOT_GAP := 2
const BAR_PAD := 2
const BAR_BOTTOM := 28.0
const DASH_SLOT := 3
const DEFEND_SLOT := 4
const PARRY_SLOT := DEFEND_SLOT
const ULTIMATE_SLOT := 2
const SKILL_TREE_SLOT := 5
const SLOT_COUNT := 6
const DEFENSE_SLOT_W := SLOT_W
const DEFENSE_GROUP_GAP := 6.0
const SKILL_SLOT_HIGHLIGHT_SECONDS := 0.45
const LOW_HEALTH_VIGNETTE_SHADER := """
shader_type canvas_item;
uniform vec4 vignette_tint : source_color = vec4(0.92, 0.08, 0.12, 1.0);
uniform float pulse_alpha = 0.0;
uniform float edge_width = 0.12;

void fragment() {
	float edge_distance = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float edge_mask = 1.0 - smoothstep(0.0, edge_width, edge_distance);
	COLOR = vec4(vignette_tint.rgb, vignette_tint.a * pulse_alpha * edge_mask);
}
"""

## Health bar ở góc trên-trái màn hình. Gắn script này vào một node CanvasLayer.
## - Nếu gán texture_progress (ảnh thanh máu đầy) trong Inspector -> dùng TextureProgressBar với ảnh của bạn.
## - Nếu chưa gán -> tự vẽ một thanh máu đơn giản bằng code (để vẫn có HUD khi chưa có asset).
## Tự tìm player qua group "player" và lắng nghe tín hiệu health_changed.

@export var margin: Vector2 = Vector2(20, 17)
@export var tween_time: float = 0.2

@export_group("Texture (pixel bar)")
## Ảnh nền/khung rỗng của thanh máu (có thể để trống)
@export var texture_under: Texture2D = preload("res://ui/healthbar_empty.tres")
## Ảnh phần máu đầy - BẮT BUỘC nếu muốn dùng ảnh
@export var texture_progress: Texture2D = preload("res://ui/healthbar_full.tres")
## Ảnh viền/khung phủ lên trên cùng (có thể để trống)
@export var texture_over: Texture2D
## Phóng to pixel art theo số nguyên (2, 3, 4...) để giữ nét
@export var pixel_scale: float = 3.0
## Offset của phần máu so với ảnh nền, dùng khi ảnh progress nhỏ hơn ảnh under
@export var progress_offset: Vector2 = Vector2.ZERO
## Hiện chữ "3 / 3" đè lên thanh máu
@export var show_label: bool = false

@export_group("Fallback (không dùng ảnh)")
@export var bar_size: Vector2 = Vector2(240, 28)

var _bar: Range
var _quick_icon: TextureRect
var _quick_count: Label
var _quick_key: Label
var _quick_panel: PanelContainer
var _potion_badges: Dictionary[String, PanelContainer] = {}
var _potion_seconds: Dictionary[String, Label] = {}
var _potion_shield_bar: ProgressBar
var _core_badge: Label
var _stamina_bar: ProgressBar
var _mana_meter: Control
var _mana_label: Label
var _mana_value_label: Label
var _mana_home_pos := Vector2.ZERO
var _label: Label
var _health_icon: TextureRect
const METER := preload("res://ui/arcana_meter.gd")
var _health_art: METER
var _mana_art: METER
var _rage_art: METER
var _tween: Tween
var _mana_tween: Tween
var _bar_shake_tween: Tween
var _mana_shake_tween: Tween
var _last_health := -1.0
var _last_max_health := -1.0
var _last_mana := -1.0
var _mana_regen_glow := 0.0
var _mana_exhausted_state := false
var _hit_flash_layer: CanvasLayer
var _hit_flash_material: ShaderMaterial
var _hit_flash_alpha := 0.0
var _slot_was_cooling: Array[bool] = []
var _slot_ready_flash: Array[float] = []
var _slot_reject_flash: Array[float] = []
var _last_reject_msec := 0
var _last_quick_count := -1
var _player: BaseCharacter
var _rage_bar: ProgressBar
var _rage_ready_label: Label
var _rage_label: Label
var _rage_value_label: Label
var _skill_points_label: Label
var _skill_controls_label: Label
var _ultimate_skill_label: Label
var _low_health_warning: Label
var _low_health_vignette_layer: CanvasLayer
var _skill_tree_layer: CanvasLayer
var _vignette_material: ShaderMaterial
var _status_strip: HFlowContainer
var _skill_slot_panels: Array[PanelContainer] = []
var _skill_slot_styles: Array[StyleBoxFlat] = []
var _skill_slot_highlight_slot := 0
var _skill_slot_highlight_remaining := 0.0
var _skill_slot_icons: Array[TextureRect] = []
var _skill_slot_placeholders: Array[Label] = []
var _skill_slot_cooldown_overlays: Array[ColorRect] = []
var _skill_slot_cooldown_labels: Array[Label] = []
var _status_chips: Array[PanelContainer] = []
var _status_chip_labels: Array[Label] = []
var _status_chip_icons: Array[TextureRect] = []
var _skill_icon_cache: Dictionary = {}
var _action_icon_cache: Dictionary = {}
var _critical_health_active := false
var _skill_tree_is_open := false
var _input_key_labels: Array[Label] = []
var _experience_bar: ProgressBar
var _experience_canvas: CanvasLayer
var _level_notice_canvas: CanvasLayer
var _experience_label: Label
var _level_label: Label
var _level_notice: Label
var _level_points_notice: Label
var _level_notice_banner: VBoxContainer
var _pending_level_notices: Array[Vector2i] = []
var _book_badge: Label
var _notice_tween: Tween
var _skill_bar_frame: Control
var _settings_gear: Button
var _mobile_map_bounds := Rect2()
var _chest_toasts: VBoxContainer
var _pending_chest_items: Array[Dictionary] = []
var _pending_item_rewards: Array[Dictionary] = []
var _reward_delay := 0.0
var _menu_shortcuts: Control
var _potion_hud: Control
var _gold_panel: PanelContainer
var _gold_label: Label
var _gold_tween: Tween
var _gold_displayed := 0
var _gold_target := 0
var _viewport_ui_scale := 1.0
var _using_mobile_hud := false
var _rage_ready_state := -1


func _hud_label() -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", MOBILE_ART.font())
	return label


func _ready() -> void:
	# Legacy Stage._ready also mounts a HUD at the level root. The Player scene
	# already owns one: keep a single HUD/input source instead of two overlapping
	# touch surfaces where the last receives input and the first is read by Player.
	var actor := get_parent() as BaseCharacter
	if get_parent() is Stage:
		actor = get_parent().get_node_or_null("Player") as BaseCharacter
	if actor == null:
		actor = get_tree().get_first_node_in_group("player") as BaseCharacter
	if actor != null and not actor.is_ancestor_of(self) and actor.has_node("Hud"):
		queue_free()
		return
	var controls := get_node_or_null("MobileLayer/MobileControls") as Control
	_using_mobile_hud = controls != null and controls.visible
	layer = 1 # HUD gameplay; menu dùng PlayerHUD.MENU_CANVAS_LAYER
	get_viewport().size_changed.connect(_apply_viewport_layout)
	_apply_viewport_layout()
	add_to_group("hud")
	if texture_progress != null:
		_build_texture_bar()
	else:
		_build_flat_bar()
	_build_label()
	_configure_mana_meter()
	if _low_health_warning != null and _low_health_vignette_layer != null:
		pass
	_build_hit_flash_vignette()
	_build_status_strip()
	_build_experience_bar()
	GameManager.level_rewarded.connect(_on_level_gained)
	_skill_tree_layer = get_node_or_null("SkillTreeLayer") as CanvasLayer

	_player = actor
	if _player == null:
		push_warning("PlayerHUD: không tìm thấy node nào thuộc group 'player'")
		return
	_player.health_changed.connect(_on_health_changed)
	GameManager.stage_changed.connect(_on_stage_changed)
	Dialogic.timeline_started.connect(_sync_meters)
	GameManager.skill_progress_changed.connect(_refresh_skill_points)
	_refresh_skill_points()
	if _player is Player:
		(_player as Player).stamina_changed.connect(_on_stamina_changed)
		_sync_mana_meter((_player as Player).stamina, (_player as Player).max_stamina, false)
		_build_skill_bar()
		_build_quick_item()
		_build_potion_hud()
		_build_gold_counter()
		_build_settings_gear()
		_build_chest_toasts()
		_apply_viewport_layout()
		GameManager.inventory_changed.connect(_refresh_quick_item)
		GameManager.inventory_changed.connect(_refresh_gold_counter)
		GameManager.gold_changed.connect(_on_gold_changed)
		GameSettings.changed.connect(_refresh_quick_item)
		(_player as Player).active_skill_slot_changed.connect(_on_active_skill_slot_changed)
		_refresh_skill_bar()
		GameManager.skill_progress_changed.connect(_refresh_skill_bar)
		_refresh_skill_points()
	_sync_meters()


func _on_stage_changed(stage: Stage) -> void:
	if stage.player == _player:
		_sync_meters()


func _sync_meters() -> void:
	if not is_instance_valid(_player):
		return
	_refresh(_player.health, _player.max_health, false)
	_refresh_gold_counter()
	if _player is Player:
		_sync_mana_meter((_player as Player).stamina, (_player as Player).max_stamina, false)
		_refresh_rage_label()


func _build_gold_counter() -> void:
	if _gold_panel != null:
		return
	_gold_panel = PanelContainer.new()
	_gold_panel.name = "GoldCounter"
	_gold_panel.hide()
	_gold_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.11, 0.16, 0.82)
	style.border_color = HUD_GOLD
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	style.set_content_margin_all(4)
	style.content_margin_left = 6
	style.content_margin_right = 8
	_gold_panel.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gold_panel.add_child(row)
	var icon := TextureRect.new()
	var coin_tex: Texture2D = null
	if ResourceLoader.exists(GOLD_COIN_ICON_PATH):
		coin_tex = ResourceLoader.load(GOLD_COIN_ICON_PATH) as Texture2D
	if coin_tex == null:
		var abs_coin := ProjectSettings.globalize_path(GOLD_COIN_ICON_PATH)
		if FileAccess.file_exists(abs_coin):
			var img := Image.load_from_file(abs_coin)
			if img != null and not img.is_empty():
				coin_tex = ImageTexture.create_from_image(img)
	icon.texture = coin_tex
	icon.custom_minimum_size = Vector2(16, 16)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	_gold_label = _hud_label()
	_gold_label.custom_minimum_size.x = 26
	_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gold_label.add_theme_font_size_override("font_size", 11)
	_gold_label.add_theme_color_override("font_color", Color("ffe799"))
	_gold_label.add_theme_color_override("font_outline_color", Color("191020"))
	_gold_label.add_theme_constant_override("outline_size", 2)
	_gold_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_gold_label)
	add_child(_gold_panel)
	_gold_panel.resized.connect(_layout_gold_counter)
	_refresh_gold_counter()


func _layout_gold_counter() -> void:
	if _gold_panel == null or _settings_gear == null:
		return
	var right := get_viewport().get_visible_rect().end.x / _viewport_ui_scale
	var bottom := _settings_gear.position.y
	if _using_mobile_hud:
		# The gap above Attack moves with the portrait utility dock.
		var controls := get_node("MobileLayer/MobileControls")
		var safe := preload("res://ui/mobile_controls.gd").safe_viewport_rect(get_viewport())
		right = safe.end.x / _viewport_ui_scale
		bottom = (controls._button_centers.attack.y - controls._button_sizes.attack * 0.5) / _viewport_ui_scale
	_gold_panel.position = Vector2(right - 12.0, bottom - 6.0) - _gold_panel.size


func _set_gold_display(value: float) -> void:
	_gold_displayed = roundi(value)
	_gold_label.text = str(_gold_displayed)


func _refresh_gold_counter() -> void:
	if _gold_label == null:
		return
	# Inventory notifications follow gold_changed, including during a pickup burst.
	if _gold_tween != null and _gold_tween.is_valid():
		if _gold_target == GameManager.gold:
			return
		_gold_tween.kill()
	_gold_panel.hide()
	_set_gold_display(GameManager.gold)


func _on_gold_changed(current: int, delta_amount: int) -> void:
	if delta_amount <= 0 or _skill_tree_is_open:
		_refresh_gold_counter()
		return
	if _gold_tween != null and _gold_tween.is_valid():
		_gold_tween.kill()
	else:
		_set_gold_display(current - delta_amount)
	_gold_target = current
	_gold_panel.modulate.a = 1.0
	_gold_panel.show()
	_gold_panel.reset_size()
	_layout_gold_counter()
	_gold_tween = _gold_panel.create_tween()
	_gold_tween.tween_method(_set_gold_display, float(_gold_displayed), float(current), 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_gold_tween.tween_interval(1.25)
	_gold_tween.tween_property(_gold_panel, "modulate:a", 0.0, 0.32)
	_gold_tween.tween_callback(_gold_panel.hide)


## Gọi từ skill tree menu: hud.set_skill_bar_visible(false) khi mở, true khi đóng
func set_skill_bar_visible(value: bool) -> void:
	var bar := get_node_or_null("SkillBar")
	if bar != null:
		bar.visible = value
	if _quick_panel != null:
		_quick_panel.visible = value


func set_skill_tree_open(open: bool) -> void:
	_skill_tree_is_open = open
	for child in get_children():
		if child == _gold_panel:
			if open:
				if _gold_tween != null:
					_gold_tween.kill()
				_refresh_gold_counter()
			continue
		if child == _skill_tree_layer:
			child.visible = open
			continue
		var show_child := not open
		if child == _low_health_warning or child == _low_health_vignette_layer:
			show_child = show_child and _critical_health_active
		elif child == _hit_flash_layer:
			show_child = show_child and _hit_flash_alpha > 0.005
		child.visible = show_child
	if not open and _player is Player:
		_sync_mana_meter((_player as Player).stamina, (_player as Player).max_stamina, false)

signal objective_anchor_changed

func health_frame_bounds() -> Rect2:
	return _bar.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, _bar.size)

func active_effects_bottom() -> float:
	if _using_mobile_hud or not is_instance_valid(_status_strip) or not _status_strip.visible:
		return 0.0
	return (_status_strip.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, _status_strip.size)).end.y


func _build_settings_gear() -> void:
	_settings_gear = Button.new()
	_settings_gear.name = "SettingsGear"
	_settings_gear.tooltip_text = "Tạm dừng"
	_settings_gear.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("832526") if state == "hover" else Color("321d28")
		style.border_color = HUD_GOLD
		style.set_border_width_all(1)
		style.set_corner_radius_all(0)
		_settings_gear.add_theme_stylebox_override(state, style)
	_settings_gear.pressed.connect(PauseMenu.open_gameplay_pause)
	_settings_gear.draw.connect(_draw_settings_gear)
	add_child(_settings_gear)


func set_mobile_map_layout(bounds: Rect2, expanded: bool) -> void:
	_mobile_map_bounds = bounds
	if _using_mobile_hud and is_instance_valid(_settings_gear):
		_settings_gear.visible = not expanded
		_layout_settings_gear()


func _layout_settings_gear() -> void:
	var viewport := get_viewport().get_visible_rect().size
	_settings_gear.size = Vector2.ONE * (25.0 if _using_mobile_hud and viewport.x > viewport.y else 30.0)
	var screen_size := _settings_gear.size * _viewport_ui_scale
	if _using_mobile_hud:
		var safe := preload("res://ui/mobile_controls.gd").safe_viewport_rect(get_viewport())
		var anchor := _mobile_map_bounds.position if _mobile_map_bounds.has_area() else Vector2(safe.end.x, safe.position.y + 6.0)
		_settings_gear.position = Vector2(
			maxf(safe.position.x + 6.0, anchor.x - screen_size.x - 6.0),
			maxf(safe.position.y + 6.0, anchor.y)) / _viewport_ui_scale
	else:
		_settings_gear.position = (viewport - Vector2.ONE * 3.0) / _viewport_ui_scale - _settings_gear.size


func _build_chest_toasts() -> void:
	_chest_toasts = VBoxContainer.new()
	_chest_toasts.name = "ChestReceipts"
	_chest_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chest_toasts.add_theme_constant_override("separation", 3)
	add_child(_chest_toasts)
	_chest_toasts.resized.connect(_layout_chest_toasts)
	GameManager.chest_item_received.connect(_on_chest_item_received)
	GameManager.item_reward_received.connect(_on_item_reward_received)


func _on_chest_item_received(_reward_key: String, item_id: String) -> void:
	var tier := GameManager.weapon_evolution_tier()
	var item := ITEM_CATALOG.item(item_id, tier)
	_pending_chest_items.append({"label": str(item.get("name", item_id)), "icon": ITEM_CATALOG.texture(item_id, false, tier)})
	_show_chest_receipts()


func _on_item_reward_received(display_name: String, icon: Texture2D, count: int, origin: Vector3) -> void:
	var label := display_name if count == 1 else "%s ×%d" % [display_name, count]
	_pending_item_rewards.append({"label": label, "icon": icon, "origin": origin})
	_reward_delay = 0.15


func _flush_item_rewards(delta: float) -> void:
	# Shop and dialogue cover the gameplay HUD. Play committed receipts on return.
	if _pending_item_rewards.is_empty() or not is_instance_valid(_player) or (_player as Player).is_talking:
		return
	_reward_delay -= delta
	if _reward_delay > 0.0:
		return
	for reward: Dictionary in _pending_item_rewards:
		if reward.icon != null:
			_play_item_flight(reward.icon, reward.origin)
		_pending_chest_items.append(reward)
	_pending_item_rewards.clear()
	_show_chest_receipts()


func _play_item_flight(texture: Texture2D, origin: Vector3) -> void:
	var sprite := Sprite3D.new()
	sprite.name = "RewardItemFlight"
	sprite.texture = texture
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.pixel_size = 0.022 if texture.get_width() <= 64 else 0.006
	_player.add_child(sprite)
	sprite.top_level = true
	var source := origin + Vector3.UP
	if not source.is_finite():
		source = _player.global_position + Vector3(1, 1, 0)
	sprite.global_position = source
	var flight := sprite.create_tween()
	flight.tween_method(func(progress: float) -> void:
		var goal := _player.global_position + Vector3.UP * 0.85
		sprite.global_position = source.lerp(goal, progress) + Vector3.UP * sin(progress * PI) * 0.75,
		0.0, 1.0, 0.58).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	flight.tween_callback(sprite.queue_free)


func _show_chest_receipts() -> void:
	while _chest_toasts.get_child_count() < CHEST_TOAST_LIMIT and not _pending_chest_items.is_empty():
		var receipt: Dictionary = _pending_chest_items.pop_front()
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color("321d28ee")
		skin.border_color = HUD_GOLD
		skin.set_border_width_all(1)
		skin.set_corner_radius_all(0)
		skin.content_margin_left = 6
		skin.content_margin_right = 6
		skin.content_margin_top = 3
		skin.content_margin_bottom = 3
		panel.add_theme_stylebox_override("panel", skin)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 5)
		panel.add_child(row)
		var icon := TextureRect.new()
		icon.texture = receipt.icon
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.custom_minimum_size = Vector2(15, 15)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var caption := _hud_label()
		caption.text = receipt.label
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.add_theme_font_size_override("font_size", 14)
		caption.add_theme_color_override("font_color", MOBILE_ART.GOLD)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(caption)
		_chest_toasts.add_child(panel)
		panel.pivot_offset = Vector2(80.0, 12.0)
		panel.modulate.a = 0.0
		panel.scale = Vector2(0.92, 0.92)
		UI_FEEDBACK.play(self, "pickup", 1.12, -8.5)
		var fade := panel.create_tween()
		fade.set_parallel(true)
		fade.tween_property(panel, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fade.tween_property(panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# Finish both entrance effects, then hold, fade out, and remove in order.
		fade.set_parallel(false)
		fade.tween_interval(ITEM_RECEIPT_READ_SECONDS)
		fade.tween_property(panel, "modulate:a", 0.0, 0.35)
		fade.tween_callback(_dismiss_chest_receipt.bind(panel))


func _dismiss_chest_receipt(panel: PanelContainer) -> void:
	_chest_toasts.remove_child(panel)
	panel.queue_free()
	_show_chest_receipts()


func item_receipts_screen_rect() -> Rect2:
	if not is_instance_valid(_chest_toasts) or not _chest_toasts.is_visible_in_tree() or _chest_toasts.get_child_count() == 0:
		return Rect2()
	return _chest_toasts.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, _chest_toasts.size)


func _layout_chest_toasts() -> void:
	if _chest_toasts == null:
		return
	var viewport := get_viewport().get_visible_rect().size / _viewport_ui_scale
	var width := minf(172.0, viewport.x * 0.29)
	_chest_toasts.custom_minimum_size.x = width
	_chest_toasts.size = Vector2(width, _chest_toasts.get_combined_minimum_size().y)
	var clearance := viewport.y * 0.35 if _using_mobile_hud else 36.0
	var bottom_gear_y := viewport.y - 3.0 / _viewport_ui_scale - _settings_gear.size.y
	_chest_toasts.position = Vector2(viewport.x - width - 12.0, bottom_gear_y - clearance - _chest_toasts.size.y)


func _draw_settings_gear() -> void:
	var center := _settings_gear.size * 0.5
	var outline := PackedVector2Array()
	for tooth in 8:
		for index in 4:
			var angle := (tooth + 0.25 * index) * TAU / 8.0
			var radius := 5.8 if index == 0 or index == 3 else 7.5
			outline.append(center + Vector2.from_angle(angle) * radius)
	outline.append(outline[0])
	_settings_gear.draw_polyline(outline, HUD_GOLD, 1.25, true)
	_settings_gear.draw_arc(center, 2.65, 0.0, TAU, 16, HUD_GOLD, 1.25, true)


func _process(delta: float) -> void:
	_advance_level_notices()
	_flush_item_rewards(delta)
	_apply_mobile_hud()
	_skill_slot_highlight_remaining = maxf(0.0, _skill_slot_highlight_remaining - delta)
	for i in _slot_ready_flash.size():
		if _slot_ready_flash[i] > 0.0:
			_slot_ready_flash[i] = maxf(0.0, _slot_ready_flash[i] - delta)
	for i in _slot_reject_flash.size():
		if _slot_reject_flash[i] > 0.0:
			_slot_reject_flash[i] = maxf(0.0, _slot_reject_flash[i] - delta)
	if _hit_flash_alpha > 0.0 and _hit_flash_material != null:
		_hit_flash_alpha = maxf(0.0, _hit_flash_alpha - delta * 2.8)
		_hit_flash_material.set_shader_parameter("pulse_alpha", _hit_flash_alpha)
		if _hit_flash_layer != null:
			_hit_flash_layer.visible = _hit_flash_alpha > 0.005 and not _skill_tree_is_open
	if _mana_regen_glow > 0.0:
		_mana_regen_glow = maxf(0.0, _mana_regen_glow - delta)
	if _mana_art != null and _player is Player:
		var exhausted := (_player as Player).stamina_exhausted
		_mana_art.exhausted = exhausted
		_mana_art.regenerating = _mana_regen_glow > 0.0 and not exhausted
		if exhausted and not _mana_exhausted_state and not _skill_tree_is_open:
			_play_mana_exhausted()
		_mana_exhausted_state = exhausted
	_refresh_skill_bar()
	_refresh_rage_label()
	_refresh_status_strip()
	_refresh_potion_buffs()
	if _rage_ready_label != null and _rage_ready_label.visible:
		_rage_ready_label.modulate.a = 0.78 + 0.22 * sin(float(Time.get_ticks_msec()) * 0.0065)
	if _critical_health_active:
		var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.007)
		if _low_health_warning != null:
			_low_health_warning.modulate.a = 0.65 + 0.35 * pulse
		if _vignette_material != null:
			_vignette_material.set_shader_parameter("pulse_alpha", 0.05 + 0.13 * pulse)


func _refresh_skill_points() -> void:
	if _skill_points_label != null:
		_skill_points_label.text = "✦ %d ĐIỂM" % GameManager.skill_points
	if _experience_bar != null:
		_experience_bar.max_value = GameManager.exp_to_next_level()
		_experience_bar.value = GameManager.experience
		_experience_label.text = "%d / %d KN" % [GameManager.experience, GameManager.exp_to_next_level()]
		_level_label.text = "CẤP %d" % GameManager.player_level
	if _book_badge != null:
		_book_badge.visible = GameManager.skill_points > 0
		_book_badge.text = str(GameManager.skill_points)


func _on_active_skill_slot_changed(slot: int, _skill_id: String) -> void:
	if slot >= 1 and slot <= 2:
		_skill_slot_highlight_slot = slot
		_skill_slot_highlight_remaining = SKILL_SLOT_HIGHLIGHT_SECONDS
	_refresh_skill_bar()


func _build_skill_bar() -> void:
	var main_slot_count := SLOT_COUNT - 3
	var main_group_width := main_slot_count * SLOT_W + (main_slot_count - 1) * SLOT_GAP + 2.0 * (BAR_PAD + 1.0)
	var defense_group_width := 2.0 * DEFENSE_SLOT_W + SLOT_GAP + 2.0 * (BAR_PAD + 1.0)
	var bar_w := main_group_width + defense_group_width + DEFENSE_GROUP_GAP
	var bar_h := SLOT_H + 2.0 * (BAR_PAD + 1.0)
	var frame := HBoxContainer.new()
	frame.name = "SkillBar"
	_skill_bar_frame = frame
	var viewport_width := get_viewport().get_visible_rect().size.x
	var viewport_center_x := viewport_width * 0.5
	var local_center_x := transform.affine_inverse() * Vector2(viewport_center_x + 65.0 * _viewport_ui_scale, 0.0)
	var center_anchor_x := local_center_x.x / viewport_width
	frame.alignment = BoxContainer.ALIGNMENT_CENTER
	frame.add_theme_constant_override("separation", int(DEFENSE_GROUP_GAP))
	frame.anchor_left = center_anchor_x
	frame.anchor_right = center_anchor_x
	frame.anchor_top = 1.0
	frame.anchor_bottom = 1.0
	frame.offset_left = -bar_w * 0.5
	frame.offset_right = bar_w * 0.5
	frame.offset_top = -(bar_h + BAR_BOTTOM)
	frame.offset_bottom = -BAR_BOTTOM
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)

	var main_row := _create_skill_group(frame, "PrimarySkills", Color("130c1f", 0.92), Color("785337"))
	var defense_row := _create_skill_group(frame, "DefenseSkills", Color("130c1f", 0.92), Color("785337"))
	var menu_row := HBoxContainer.new()
	menu_row.name = "MenuShortcuts"
	_menu_shortcuts = menu_row
	menu_row.anchor_left = center_anchor_x
	menu_row.anchor_right = center_anchor_x
	menu_row.anchor_top = 1.0
	menu_row.anchor_bottom = 1.0
	menu_row.offset_left = frame.offset_left - 130.0
	menu_row.offset_right = frame.offset_left - 50.0
	menu_row.offset_top = frame.offset_top
	menu_row.offset_bottom = frame.offset_bottom
	menu_row.add_theme_constant_override("separation", 4)
	add_child(menu_row)
	_build_inventory_shortcut(menu_row)
	for index in SLOT_COUNT:
		var row := menu_row if index == SKILL_TREE_SLOT else (defense_row if index == DASH_SLOT or index == PARRY_SLOT else main_row)
		_create_skill_slot(index, row)



func _build_quick_item() -> void:
	var bar := get_node("SkillBar") as Control
	_quick_panel = PanelContainer.new()
	_quick_panel.name = "QuickItemSlot"
	_quick_panel.anchor_left = bar.anchor_left
	_quick_panel.anchor_right = bar.anchor_right
	_quick_panel.anchor_top = 1.0
	_quick_panel.anchor_bottom = 1.0
	_quick_panel.offset_left = bar.offset_left - 46.0
	_quick_panel.offset_right = bar.offset_left - 8.0
	_quick_panel.offset_top = bar.offset_top
	_quick_panel.offset_bottom = bar.offset_bottom
	_quick_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = SLOT_INK
	style.border_color = SLOT_EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	_quick_panel.add_theme_stylebox_override("panel", style)
	add_child(_quick_panel)
	var content := Control.new()
	content.custom_minimum_size = Vector2(36, 36)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quick_panel.add_child(content)
	_quick_icon = TextureRect.new()
	_quick_icon.position = Vector2(7, 2)
	_quick_icon.size = Vector2(24, 25)
	_quick_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_quick_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_quick_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_quick_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_quick_icon)
	_quick_key = _hud_label()
	_quick_key.position = Vector2(3, 22)
	_quick_key.add_theme_font_size_override("font_size", 9)
	_quick_key.add_theme_color_override("font_color", Color("ffffff"))
	_quick_key.add_theme_color_override("font_outline_color", Color("10161b"))
	_quick_key.add_theme_constant_override("outline_size", 2)
	content.add_child(_quick_key)
	_quick_count = _hud_label()
	_quick_count.position = Vector2(18, 22)
	_quick_count.size = Vector2(16, 12)
	_quick_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_quick_count.add_theme_font_size_override("font_size", 9)
	_quick_count.add_theme_color_override("font_outline_color", Color("10161b"))
	_quick_count.add_theme_constant_override("outline_size", 2)
	content.add_child(_quick_count)
	_refresh_quick_item()


func _build_potion_hud() -> void:
	var stack := VBoxContainer.new()
	stack.name = "PotionHUD"
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stack)
	_potion_hud = stack
	stack.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	stack.offset_right = -margin.x
	stack.offset_left = -margin.x
	stack.offset_top = margin.y
	stack.offset_bottom = margin.y
	stack.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	stack.grow_vertical = Control.GROW_DIRECTION_END

	var row := _status_strip
	if _using_mobile_hud:
		row = HFlowContainer.new()
		row.name = "PotionBadges"
		row.alignment = FlowContainer.ALIGNMENT_END
		row.add_theme_constant_override("h_separation", 4)
		row.add_theme_constant_override("v_separation", 4)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(row)
	var shield := _add_potion_badge(row, "protection_potion")
	_add_potion_badge(row, "strength_potion")
	_add_potion_badge(row, "venom_potion")
	_build_healing_potion_feedback(row)

	if _using_mobile_hud:
		_status_strip.reparent(stack)
		_status_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	_potion_shield_bar = ProgressBar.new()
	_potion_shield_bar.name = "PotionShieldBar"
	_potion_shield_bar.custom_minimum_size = Vector2(58, 5)
	_potion_shield_bar.show_percentage = false
	_potion_shield_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("61d0e8")
	_potion_shield_bar.add_theme_stylebox_override("fill", fill)
	shield.add_child(_potion_shield_bar)

	var notice := _hud_label()
	notice.name = "PotionNotice"
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	notice.add_theme_font_size_override("font_size", 10)
	notice.add_theme_color_override("font_outline_color", Color("182030"))
	notice.add_theme_constant_override("outline_size", 3)
	notice.hide()
	stack.add_child(notice)
	var timer := Timer.new()
	timer.one_shot = true
	notice.add_child(timer)
	timer.timeout.connect(notice.hide)
	GameManager.potion_use_rejected.connect(_show_potion_rejection.bind(notice, timer))
	var player := _player as Player
	player.potion_effects_changed.connect(_refresh_potion_buffs)
	_refresh_potion_buffs()


func _show_potion_rejection(reason: String, notice: Label, timer: Timer) -> void:
	if not InventoryMenu.is_open:
		notice.text = reason
		notice.show()
		timer.start(1.5)


func _add_potion_badge(parent: Container, definition: String) -> VBoxContainer:
	var badge := PanelContainer.new()
	badge.name = definition
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.11, 0.16, 0.92)
	style.set_corner_radius_all(0)
	style.content_margin_left = 3
	style.content_margin_right = 3
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	badge.add_theme_stylebox_override("panel", style)
	parent.add_child(badge)
	_potion_badges[definition] = badge
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(box)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(line)
	var icon := TextureRect.new()
	icon.texture = STATUS_ICONS.potion(definition)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(24, 24)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(icon)
	var seconds := _hud_label()
	seconds.add_theme_font_size_override("font_size", 10)
	line.add_child(seconds)
	_potion_seconds[definition] = seconds
	return box


func _refresh_potion_buffs() -> void:
	if _potion_shield_bar == null or not is_instance_valid(_player):
		return
	var player := _player as Player
	var shield_active := player.potion_shield_health > 0
	_potion_badges["protection_potion"].visible = shield_active
	_potion_badges["strength_potion"].visible = player.potion_strength_remaining > 0.0
	if shield_active:
		_potion_seconds["protection_potion"].text = "%ds · %s/%s" % [
			ceili(player.potion_shield_remaining), COMBAT_STATS.text(player.potion_shield_health), COMBAT_STATS.text(player.potion_shield_capacity)]
		_potion_shield_bar.max_value = player.potion_shield_capacity
		_potion_shield_bar.value = player.potion_shield_health
	_potion_seconds["strength_potion"].text = "%ds" % ceili(player.potion_strength_remaining)
	var poison_time := POISON_POTION.infection_remaining(player)
	_potion_badges["venom_potion"].visible = poison_time > 0.0
	_potion_seconds["venom_potion"].text = "%ds" % ceili(poison_time)


func _build_healing_potion_feedback(parent: Container) -> void:
	var holder := Control.new()
	holder.name = "HealingPotionFeedback"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(32, 32)
	holder.hide()
	parent.add_child(holder)

	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = STATUS_ICONS.potion("healing_potion")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size = Vector2(32, 32)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.hide()
	holder.add_child(icon)

	var timer := Timer.new()
	timer.one_shot = true
	holder.add_child(timer)
	timer.timeout.connect(icon.hide)
	timer.timeout.connect(holder.hide)
	GameManager.healing_potion_used.connect(icon.show)
	GameManager.healing_potion_used.connect(holder.show)
	GameManager.healing_potion_used.connect(timer.start.bind(1.0))


func _refresh_quick_item() -> void:
	if _quick_panel == null:
		return
	var uid := str(GameManager.inventory.equipped.get("consumable", ""))
	var entry: Dictionary = GameManager.inventory.items.get(uid, {})
	var count := int(entry.get("count", 0))
	_quick_icon.texture = preload("res://scripts/item_catalog.gd").texture(str(entry.definition)) if count > 0 else null
	_quick_count.text = str(count)
	if _last_quick_count > count and count >= 0 and is_inside_tree():
		_pop_control(_quick_panel, 1.13)
	_last_quick_count = count
	_quick_key.text = _input_hint("quick_item", true)
	_quick_panel.modulate = Color.WHITE
	_quick_icon.modulate = Color.WHITE if count > 0 else Color("7a858b")
	_quick_panel.tooltip_text = "%s · Túi đồ → Tiêu hao → Gán vào ô %s" % [_input_hint("inventory"), _input_hint("quick_item")] if count == 0 else "%s · %s · ×%d" % [_input_hint("quick_item"), GameManager.inventory.definition_for_slot("consumable").get("name", ""), count]


func _create_skill_group(parent: HBoxContainer, group_name: String, background: Color, border: Color) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.name = group_name
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	style.set_content_margin_all(BAR_PAD)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", SLOT_GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	return row


func _create_skill_slot(index: int, row: HBoxContainer) -> void:
	var slot_width := _skill_slot_width(index)
	var is_defense_slot := index == DASH_SLOT or index == PARRY_SLOT
	var slot := PanelContainer.new()
	slot.custom_minimum_size = Vector2(slot_width, SLOT_H)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slot_style := StyleBoxFlat.new()
	slot_style.bg_color = SLOT_INK
	slot_style.border_color = SLOT_EDGE
	slot_style.set_border_width_all(1)
	slot_style.set_corner_radius_all(0)
	slot.add_theme_stylebox_override("panel", slot_style)
	row.add_child(slot)
	_skill_slot_panels.append(slot)
	_skill_slot_styles.append(slot_style)
	_slot_was_cooling.append(false)
	_slot_ready_flash.append(0.0)
	_slot_reject_flash.append(0.0)

	var content := Control.new()
	content.custom_minimum_size = Vector2(slot_width - 4.0, SLOT_H - 4.0)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(content)
	var icon := TextureRect.new()
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 2.0
	icon.offset_top = 2.0
	icon.offset_right = -2.0
	icon.offset_bottom = -2.0
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(icon)
	_skill_slot_icons.append(icon)

	var placeholder := _hud_label()
	placeholder.set_anchors_preset(Control.PRESET_FULL_RECT)
	placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	placeholder.add_theme_font_size_override("font_size", 15)
	placeholder.add_theme_color_override("font_color", Color("73828a"))
	placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(placeholder)
	_skill_slot_placeholders.append(placeholder)

	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.01, 0.015, 0.02, 0.76)
	overlay.visible = false
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(overlay)
	_skill_slot_cooldown_overlays.append(overlay)

	var cooldown_label := _hud_label()
	cooldown_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	cooldown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cooldown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cooldown_label.add_theme_font_size_override("font_size", 9 if SLOT_W < 32.0 else 11)
	cooldown_label.add_theme_color_override("font_color", Color("ffffff"))
	cooldown_label.visible = false
	cooldown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_defense_slot:
		cooldown_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		cooldown_label.position = Vector2(-12.0, 0.0)
		cooldown_label.size = Vector2(12.0, 8.0)
		cooldown_label.add_theme_font_size_override("font_size", 6)
		cooldown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	content.add_child(cooldown_label)
	_skill_slot_cooldown_labels.append(cooldown_label)

	var key_label := _hud_label()
	if is_defense_slot:
		key_label.position = Vector2(0.0, SLOT_H - 15.0)
		key_label.size = Vector2(slot_width - 4, 13.0)
	else:
		key_label.position = Vector2(slot_width - 4.0 - 18.0, SLOT_H - 4.0 - 14.0)
		key_label.size = Vector2(18.0, 14.0)
	key_label.add_theme_font_size_override("font_size", 9)
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key_label.text = _input_hint(_slot_input_action(index), true)
	_input_key_labels.append(key_label)
	key_label.add_theme_color_override("font_color", Color("ffffff"))
	key_label.add_theme_color_override("font_outline_color", Color("10161b"))
	key_label.add_theme_constant_override("outline_size", 2)
	key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(key_label)
	if index == SKILL_TREE_SLOT:
		var custom_book := _custom_skill_icon("menu_book")
		if custom_book != null:
			icon.texture = custom_book
		else:
			var book_icon := AtlasTexture.new()
			book_icon.atlas = load(SKILL_TREE_BOOK_ICON_SHEET)
			book_icon.region = SKILL_TREE_BOOK_ICON_REGION
			icon.texture = book_icon
		placeholder.visible = false
		key_label.visible = true
		slot_style.bg_color = SLOT_INK
		slot_style.border_color = SLOT_EDGE
		key_label.add_theme_color_override("font_color", Color("ffe19a"))
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.tooltip_text = "T · Cây kỹ năng"
		slot.gui_input.connect(_on_skill_tree_slot_input)
		_book_badge = _hud_label()
		_book_badge.name = "ExpPointBadge"
		_book_badge.position = Vector2(slot_width - 15.0, -5.0)
		_book_badge.custom_minimum_size = Vector2(13, 11)
		_book_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_book_badge.add_theme_font_size_override("font_size", 7)
		_book_badge.add_theme_color_override("font_color", Color.WHITE)
		var badge_style := StyleBoxFlat.new()
		badge_style.bg_color = Color("d63c43")
		badge_style.set_corner_radius_all(5)
		badge_style.set_content_margin_all(1)
		_book_badge.add_theme_stylebox_override("normal", badge_style)
		_book_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(_book_badge)
	elif is_defense_slot:
		var action_id := "dash" if index == DASH_SLOT else "defend"
		icon.texture = _load_action_icon(action_id)
		icon.modulate = Color.WHITE
		placeholder.visible = icon.texture == null
		placeholder.text = "D" if index == DASH_SLOT else "G"


func _refresh_skill_bar() -> void:
	var player := _player as Player
	if player == null or _skill_slot_panels.size() != SLOT_COUNT:
		return
	var powers := preload("res://scripts/divine_powers.gd")
	var id := powers.equipped()
	var core = player.orbit_core if id == "orbit" else (player.astral_power if id == "astral" else player.time_core)
	var shared_cd := powers.cooldown(player)
	_core_badge.visible = not _using_mobile_hud and not id.is_empty() and core.unlocked() and not _skill_tree_is_open
	if _core_badge.visible:
		var badge_anchor := _mana_meter if _mana_meter != null else (_bar as Control)
		var badge_y := (badge_anchor.position.y + badge_anchor.size.y + (16.0 if _rage_ready_label != null and _rage_ready_label.visible else 4.0)) if not _using_mobile_hud else (badge_anchor.position.y + badge_anchor.size.y + 34.0)
		_core_badge.position = Vector2(badge_anchor.position.x + 2.0, badge_y)
		var ready: bool = core.COST <= 0.0 or player.stamina >= core.COST
		var status := "Sẵn sàng" if core.COST <= 0.0 else ("%d Mana" % int(core.COST) if ready else "Thiếu Mana")
		if core.active:
			status = "Đang chọn" if id=="astral" else "%.1f s" % core.remaining
		elif shared_cd > 0:
			status = "%d s" % ceili(shared_cd)
		_core_badge.text = "[%s] %s · %s" % [_input_hint("core_of_time", true), powers.DATA[id].name, status]
		_core_badge.modulate = Color("80f6ff") if core.active else (Color("ffdb84") if ready and shared_cd <= 0 else Color("bfc3d2"))
	for index in _input_key_labels.size():
		var slot_action := _slot_input_action(index)
		_input_key_labels[index].text = _input_hint(slot_action, true)
		if index == SKILL_TREE_SLOT:
			_skill_slot_placeholders[index].text = _input_hint("skill_tree", true)
	for index in 2:
		var slot_number := index + 1
		var press_action := _slot_input_action(index)
		var skill_id := player.get_active_skill_id_for_slot(slot_number)
		var icon_name := _skill_icon_name(skill_id)
		var icon_texture: Texture2D = _load_skill_icon(icon_name) if icon_name != "" else null
		if skill_id.begins_with("offhand_"):
			icon_texture = preload("res://scripts/item_catalog.gd").texture(GameManager.inventory.id_for_slot("offhand"))
		if skill_id == "":
			icon_texture = null
		_skill_slot_icons[index].texture = icon_texture if icon_texture != null else EMPTY_ACTIVE_ICON
		_skill_slot_icons[index].modulate = Color.WHITE if skill_id != "" else Color(0.65, 0.70, 0.75, 0.85)
		_skill_slot_placeholders[index].hide()
		var remaining := player.get_active_skill_cooldown_for_slot(slot_number)
		_track_slot_cooldown_feedback(index, remaining, not skill_id.is_empty(), press_action, player.stamina >= Player.STAMINA_SKILL_COST)
		_skill_slot_cooldown_overlays[index].visible = remaining > 0.0
		_skill_slot_cooldown_labels[index].visible = remaining > 0.0
		_skill_slot_cooldown_labels[index].text = str(ceili(remaining)) if remaining > 0.0 else ""
		_skill_slot_panels[index].modulate.a = 0.52 if skill_id.is_empty() or player.stamina < Player.STAMINA_SKILL_COST else 1.0
		var neutral_border := SLOT_EDGE
		var highlight_remaining := _skill_slot_highlight_remaining if _skill_slot_highlight_slot == slot_number else 0.0
		var fade_start := SKILL_SLOT_HIGHLIGHT_SECONDS * 0.55
		var fade_progress := clampf((fade_start - highlight_remaining) / maxf(SKILL_SLOT_HIGHLIGHT_SECONDS - fade_start, 0.001), 0.0, 1.0)
		var pressed := Input.is_action_pressed(press_action)
		var border_col := Color("f5f0d9") if pressed else (Color("52f19a").lerp(neutral_border, fade_progress) if highlight_remaining > 0.0 else neutral_border)
		if _slot_reject_flash[index] > 0.0:
			border_col = Color("ff5c5c")
		elif _slot_ready_flash[index] > 0.0:
			border_col = Color("fff0a6").lerp(neutral_border, 1.0 - clampf(_slot_ready_flash[index] / 0.38, 0.0, 1.0))
		_update_slot_style(index, SLOT_PRESSED if pressed else SLOT_INK,
			border_col,
			2 if pressed or highlight_remaining > fade_start or _slot_ready_flash[index] > 0.0 or _slot_reject_flash[index] > 0.0 else 1)
		var title := _skill_display_name(skill_id)
		if skill_id.begins_with("offhand_"):
			title = str(GameManager.inventory.definition_for_slot("offhand").get("name", "Vũ khí phụ")) + (" · " + GameManager.weapon_form if GameManager.weapon_form != "" else "")
		if skill_id == "": title = "Chưa trang bị kỹ năng · mở sách để học"
		var key_hint := _input_hint(_slot_input_action(index))
		_skill_slot_panels[index].tooltip_text = "%s · %s" % [key_hint, title]
		if skill_id != "":
			_skill_slot_panels[index].tooltip_text += " · %d Mana · Giữ để ngắm, thả để thi triển" % int(Player.STAMINA_SKILL_COST)
	_refresh_action_slot(DASH_SLOT, "dash", _input_hint("dash") + " · Lướt", maxf(0.0, player.dash_cooldown_timer))
	_refresh_action_slot(DEFEND_SLOT, "defend", _input_hint("defend") + " · Phòng thủ (Giữ: -75% ST, tốn Mana · Đúng lúc: Hất địch, 0 Mana)", maxf(0.0, player.parry_cooldown_timer))

	var ultimate_id := GameManager.selected_ultimate_skill
	var ultimate_icon := _skill_icon_name(ultimate_id)
	var ultimate_texture: Texture2D = _load_skill_icon(ultimate_icon)
	var ultimate_slot := ULTIMATE_SLOT
	_skill_slot_icons[ultimate_slot].texture = ultimate_texture if ultimate_texture != null else EMPTY_ULTIMATE_ICON
	_skill_slot_icons[ultimate_slot].modulate = Color.WHITE if ultimate_id != "" else Color(0.65, 0.70, 0.75, 0.85)
	_skill_slot_placeholders[ultimate_slot].hide()
	var ultimate_remaining := player.get_ultimate_cooldown_remaining()
	var ultimate_ready := player._is_ultimate_ready(ultimate_id)
	_track_slot_cooldown_feedback(ultimate_slot, ultimate_remaining, not ultimate_id.is_empty(), "ultimate", ultimate_ready)
	_skill_slot_cooldown_overlays[ultimate_slot].visible = ultimate_remaining > 0.0
	_skill_slot_cooldown_labels[ultimate_slot].visible = ultimate_remaining > 0.0
	_skill_slot_cooldown_labels[ultimate_slot].text = str(ceili(ultimate_remaining)) if ultimate_remaining > 0.0 else ""
	_skill_slot_panels[ultimate_slot].modulate.a = 0.52 if ultimate_id.is_empty() or player.stamina < Player.STAMINA_ULTIMATE_COST else 1.0
	var ultimate_pressed := Input.is_action_pressed("ultimate")
	var ult_pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.007)
	var ult_border := Color("f5f0d9") if ultimate_pressed else (Color("f3d36a").lerp(Color("fff8cc"), ult_pulse * 0.65) if ultimate_ready else SLOT_EDGE)
	if _slot_reject_flash[ultimate_slot] > 0.0:
		ult_border = Color("ff5c5c")
	_update_slot_style(ultimate_slot, SLOT_PRESSED if ultimate_pressed else SLOT_INK,
		ult_border,
		2 if ultimate_ready or ultimate_pressed or _slot_reject_flash[ultimate_slot] > 0.0 else 1)
	var ultimate_status := "Chưa chọn tuyệt kỹ"
	if ultimate_id != "":
		if ultimate_ready:
			ultimate_status = "Sẵn sàng"
		elif player.stamina < Player.STAMINA_ULTIMATE_COST:
			ultimate_status = "Thiếu Mana"
		elif ultimate_remaining > 0.0:
			ultimate_status = "Đang hồi chiêu"
		elif ultimate_id == "ultimate_fire_2" and player.health <= player.max_health * 0.1:
			ultimate_status = "Cần trên 10% HP"
		else:
			ultimate_status = "Chưa sẵn sàng"
	_skill_slot_panels[ultimate_slot].tooltip_text = "%s · %s · %d Mana · %s" % [_input_hint("ultimate"), _skill_display_name(ultimate_id), int(Player.STAMINA_ULTIMATE_COST), ultimate_status]
	_skill_slot_panels[SKILL_TREE_SLOT].tooltip_text = _input_hint("skill_tree") + " · Cây kỹ năng · %d điểm chưa dùng" % GameManager.skill_points


func _slot_input_action(index: int) -> String:
	return ["active_skill_1", "active_skill_2", "ultimate", "dash", "defend", "skill_tree"][index]


## Share the PC HUD's resolved art and cooldowns; mobile never duplicates skill rules.
func get_mobile_action_presentation(action: String) -> Dictionary:
	if action == "core_of_time" and _player is Player:
		var powers := preload("res://scripts/divine_powers.gd")
		var id := powers.equipped()
		if id.is_empty():
			return {}
		var cooldown := powers.cooldown(_player)
		return {"icon": powers.DATA[id].icon, "cooldown": str(ceili(cooldown)) if cooldown > 0.0 else "",
			"dim": powers.busy(_player) or _player.stamina < powers.DATA[id].cost}
	var lookup := "defend" if action == "parry" else action
	var index := ["active_skill_1", "active_skill_2", "ultimate", "dash", "defend"].find(lookup)
	if index >= 0 and _skill_slot_icons.size() > index:
		# Touch availability uses null for empty slots; desktop artwork is decorative.
		var presentation_icon := _skill_slot_icons[index].texture
		if presentation_icon == EMPTY_ACTIVE_ICON or presentation_icon == EMPTY_ULTIMATE_ICON:
			presentation_icon = null
		var cost := Player.STAMINA_ULTIMATE_COST if index == 2 else Player.STAMINA_SKILL_COST
		return {"icon": presentation_icon,
			"low_mana": index < 3 and _player is Player and (_player.stamina_exhausted or _player.stamina < cost),
			"cooldown": _skill_slot_cooldown_labels[index].text,
			"dim": _skill_slot_cooldown_overlays[index].visible,
			"badge": str(index + 1) if index < 2 else ""}
	match action:
		"inventory": return {"icon": MOBILE_ART.icon("inventory")}
		"skill_tree": return {"icon": MOBILE_ART.icon("book"), "badge": str(GameManager.skill_points) if GameManager.skill_points > 0 else ""}
		"quick_item": return {"icon": _quick_icon.texture if _quick_icon != null and _quick_icon.texture != null else MOBILE_ART.icon("potion"), "badge": _quick_count.text if _quick_count != null else "0"}
		"attack":
			var charge := 0.0
			var element: String = GameManager.weapon_form
			if _player is Player and _player.fsm != null and _player.fsm.current_state == _player.fsm.states.attack:
				charge = _player.fsm.states.attack.charge_progress()
				element = _player.fsm.states.attack._element
			return {"icon": GameManager.inventory.texture_for_slot("main") if not GameManager.inventory.id_for_slot("main").is_empty() else MOBILE_ART.icon("combat"),
				"charge": charge, "element": element,
				"low_mana": _player is Player and (_player.stamina_exhausted or _player.stamina <= 0.0)}
		"skill": return {"icon": _load_basic_projectile_icon(""), "cooldown": str(ceili((_player as Player).get_active_skill_cooldown_for_id(""))) if _player is Player and (_player as Player).get_active_skill_cooldown_for_id("") > 0.0 else ""}
	return {}


func _apply_mobile_hud() -> void:
	var controls := get_node_or_null("MobileLayer/MobileControls") as Control
	var mobile := controls != null and controls.visible
	if mobile != _using_mobile_hud:
		_using_mobile_hud = mobile
		_apply_viewport_layout()
		if not mobile:
			for item: Control in [_skill_bar_frame, _menu_shortcuts, _quick_panel]:
				if item != null:
					item.visible = not _skill_tree_is_open
	if not mobile:
		return
	for item: Control in [_skill_bar_frame, _menu_shortcuts, _quick_panel]:
		if item != null:
			item.hide()


func _input_hint(action: String, compact: bool = false) -> String:
	var hints: Array[String] = []
	for event in InputMap.action_get_events(action):
		var text := ""
		if event is InputEventKey:
			text = OS.get_keycode_string(event.physical_keycode if event.physical_keycode else event.keycode)
		elif event is InputEventMouseButton:
			text = {1: "LMB", 2: "RMB", 3: "MMB"}.get(event.button_index, "M%d" % event.button_index)
		if not text.is_empty():
			if compact:
				return str({"Backspace": "Bksp", "Control": "Ctrl"}.get(text, text)).left(5)
			hints.append(text)
	return " / ".join(hints) if not hints.is_empty() else "—"


func _skill_slot_width(index: int) -> float:
	return DEFENSE_SLOT_W if index == DASH_SLOT or index == PARRY_SLOT else SLOT_W


func _refresh_action_slot(slot_index: int, action_id: String, action_name: String, remaining: float) -> void:
	var player := _player as Player
	var stamina_cost := Player.STAMINA_DASH_COST if slot_index == DASH_SLOT else Player.DEFEND_MIN_MANA
	_track_slot_cooldown_feedback(slot_index, remaining, true, action_id, player != null and player.stamina >= stamina_cost)
	var icon_texture := _load_action_icon(action_id)
	_skill_slot_icons[slot_index].texture = icon_texture
	var is_defending := slot_index == DEFEND_SLOT and player != null and player.defending
	_skill_slot_icons[slot_index].modulate = Color("fff2a6") if (is_defending and player.parrying) else (Color("8ef4ff") if is_defending else (Color.WHITE if remaining <= 0.0 else Color("8daeb1")))
	_skill_slot_placeholders[slot_index].visible = icon_texture == null
	_skill_slot_placeholders[slot_index].text = "D" if slot_index == DASH_SLOT else "G"
	_skill_slot_cooldown_overlays[slot_index].visible = remaining > 0.0
	_skill_slot_cooldown_labels[slot_index].visible = remaining > 0.0
	_skill_slot_cooldown_labels[slot_index].text = "%.1f" % remaining if remaining > 0.0 else ""
	var pressed := Input.is_action_pressed(action_id) or is_defending
	var border_col := Color("ffe388") if (is_defending and player.parrying) else (Color("67e8ff") if is_defending else (Color("f5f0d9") if pressed else SLOT_EDGE))
	if _slot_reject_flash[slot_index] > 0.0:
		border_col = Color("ff5c5c")
	elif _slot_ready_flash[slot_index] > 0.0:
		border_col = Color("a6fff0").lerp(SLOT_EDGE, 1.0 - clampf(_slot_ready_flash[slot_index] / 0.38, 0.0, 1.0))
	_update_slot_style(slot_index, SLOT_PRESSED if pressed else SLOT_INK,
		border_col, 2 if pressed or _slot_ready_flash[slot_index] > 0.0 or _slot_reject_flash[slot_index] > 0.0 else 1)
	_skill_slot_panels[slot_index].tooltip_text = "%s · %s" % [action_name, "Đang kích hoạt" if is_defending else ("Sẵn sàng" if remaining <= 0.0 else "%.1fs" % remaining)]


func _update_slot_style(index: int, background: Color, border: Color, width: int) -> void:
	# StyleBox setters emit changed even for equal values, invalidating UI each frame.
	var style := _skill_slot_styles[index]
	if style.bg_color != background:
		style.bg_color = background
	if style.border_color != border:
		style.border_color = border
	if style.border_width_left != width:
		style.set_border_width_all(width)


func _load_action_icon(action_id: String) -> Texture2D:
	if not _action_icon_cache.has(action_id):
		var custom_icon := _custom_skill_icon("action_" + action_id)
		if custom_icon != null:
			_action_icon_cache[action_id] = custom_icon
			return custom_icon
		var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		image.fill(Color(0.0, 0.0, 0.0, 0.0))
		if action_id == "dash":
			var trail := Color("56aeb7")
			var accent := Color("a6fff0")
			_fill_icon_rect(image, 1, 5, 6, 1, trail)
			_fill_icon_rect(image, 0, 7, 8, 1, trail)
			_fill_icon_rect(image, 1, 9, 6, 1, trail)
			_fill_icon_rect(image, 7, 4, 2, 1, accent)
			_fill_icon_rect(image, 8, 5, 2, 1, accent)
			_fill_icon_rect(image, 9, 6, 2, 1, accent)
			_fill_icon_rect(image, 10, 7, 5, 2, accent)
			_fill_icon_rect(image, 9, 9, 2, 1, accent)
			_fill_icon_rect(image, 8, 10, 2, 1, accent)
			_fill_icon_rect(image, 7, 11, 2, 1, accent)
		else:
			var outline := Color("a6fff0")
			var fill := Color("34717a")
			_fill_icon_rect(image, 6, 1, 4, 1, outline)
			_fill_icon_rect(image, 4, 2, 8, 1, outline)
			_fill_icon_rect(image, 3, 3, 10, 1, outline)
			_fill_icon_rect(image, 3, 4, 10, 1, outline)
			_fill_icon_rect(image, 4, 5, 8, 1, outline)
			_fill_icon_rect(image, 5, 6, 6, 1, outline)
			_fill_icon_rect(image, 6, 7, 4, 1, outline)
			_fill_icon_rect(image, 7, 8, 2, 1, outline)
			_fill_icon_rect(image, 5, 3, 6, 1, fill)
			_fill_icon_rect(image, 4, 4, 8, 1, fill)
			_fill_icon_rect(image, 5, 5, 6, 1, fill)
			_fill_icon_rect(image, 6, 6, 4, 1, fill)
			_fill_icon_rect(image, 7, 7, 2, 1, fill)
			for step in 6:
				_fill_icon_rect(image, 5 + step, 8 - step, 2, 1, Color("fff2cf"))
		_action_icon_cache[action_id] = ImageTexture.create_from_image(image)
	return _action_icon_cache[action_id] as Texture2D


func _fill_icon_rect(image: Image, x: int, y: int, width: int, height: int, color: Color) -> void:
	for py in range(y, y + height):
		for px in range(x, x + width):
			image.set_pixel(px, py, color)


func _build_low_health_warning() -> void:
	_low_health_vignette_layer = CanvasLayer.new()
	_low_health_vignette_layer.name = "LowHealthVignetteLayer"
	_low_health_vignette_layer.layer = layer + 1
	_low_health_vignette_layer.transform = Transform2D.IDENTITY
	_low_health_vignette_layer.visible = false
	add_child(_low_health_vignette_layer)
	var vignette := ColorRect.new()
	vignette.name = "LowHealthVignette"
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vignette_shader := Shader.new()
	vignette_shader.code = LOW_HEALTH_VIGNETTE_SHADER
	_vignette_material = ShaderMaterial.new()
	_vignette_material.shader = vignette_shader
	_vignette_material.set_shader_parameter("pulse_alpha", 0.0)
	vignette.material = _vignette_material
	_low_health_vignette_layer.add_child(vignette)

	_low_health_warning = _hud_label()
	_low_health_warning.name = "LowHealthWarning"
	_low_health_warning.text = "MÁU THẤP"
	_low_health_warning.position = Vector2(margin.x, margin.y + 52.0)
	_low_health_warning.size = Vector2(100.0, 15.0)
	_low_health_warning.visible = false
	_low_health_warning.add_theme_font_size_override("font_size", 9)
	_low_health_warning.add_theme_color_override("font_color", Color("ff625a"))
	_low_health_warning.add_theme_color_override("font_outline_color", Color("180d12"))
	_low_health_warning.add_theme_constant_override("outline_size", 2)
	_low_health_warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_low_health_warning)


func _build_status_strip() -> void:
	_status_strip = HFlowContainer.new()
	_status_strip.name = "ActiveStatusStrip"
	_status_strip.alignment = FlowContainer.ALIGNMENT_END if _using_mobile_hud else FlowContainer.ALIGNMENT_BEGIN
	_status_strip.add_theme_constant_override("h_separation", 4)
	_status_strip.add_theme_constant_override("v_separation", 4)
	_status_strip.visible = false
	_status_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_status_strip)
	if not _using_mobile_hud:
		_status_strip.minimum_size_changed.connect(_fit_desktop_effects.call_deferred)
		_status_strip.resized.connect(objective_anchor_changed.emit)
		_status_strip.visibility_changed.connect(objective_anchor_changed.emit)
	var border_colors := [Color("ffad66"), Color("8de7c1"), Color("89d9ff"), Color("ff9059")]
	for index in border_colors.size():
		var chip := PanelContainer.new()
		chip.visible = false
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.025, 0.035, 0.05, 0.86)
		style.border_color = border_colors[index]
		style.set_border_width_all(1)
		style.set_corner_radius_all(0)
		style.set_content_margin_all(3.0)
		chip.add_theme_stylebox_override("panel", style)
		_status_strip.add_child(chip)
		_status_chips.append(chip)
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(line)
		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.custom_minimum_size = Vector2(24, 24)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(icon)
		_status_chip_icons.append(icon)
		var label := _hud_label()
		label.add_theme_font_size_override("font_size", 10)
		label.add_theme_color_override("font_color", border_colors[index])
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(label)
		_status_chip_labels.append(label)


func _refresh_status_strip() -> void:
	var player := _player as Player
	if player == null or _status_strip == null:
		return
	var statuses := player.get_hud_statuses()
	var visible_count := mini(statuses.size(), _status_chips.size())
	for index in _status_chips.size():
		var has_status := index < visible_count
		_status_chips[index].visible = has_status
		if not has_status:
			continue
		var status: Dictionary = statuses[index]
		_status_chip_icons[index].texture = STATUS_ICONS.skill(str(status.get("kind", "")))
		var raw_remaining := float(status.get("remaining", 0.0))
		if raw_remaining < 0.0:
			_status_chip_labels[index].text = str(status.get("label", ""))
		else:
			var remaining := maxi(1, ceili(raw_remaining))
			_status_chip_labels[index].text = "%s · %ds" % [str(status.get("label", "")), remaining]
	if _using_mobile_hud:
		_status_strip.visible = visible_count > 0
	else:
		# Include potions and the brief healing feedback in the same wrapping row.
		_status_strip.visible = _status_strip.get_children().any(func(chip: Control) -> bool: return chip.visible)


func _fit_desktop_effects() -> void:
	var meter := _mana_meter if _mana_meter != null else (get_node_or_null("ManaMeter") as Control)
	if meter == null or not is_instance_valid(_status_strip):
		return
	var extra_gap := 0.0
	if _rage_ready_label != null and _rage_ready_label.visible:
		extra_gap += _rage_ready_label.get_combined_minimum_size().y + 3.0
	if _core_badge != null and _core_badge.visible:
		extra_gap += _core_badge.get_combined_minimum_size().y + 3.0
	_status_strip.position = Vector2(meter.position.x, meter.position.y + meter.size.y + extra_gap + 6.0)
	var view_width := get_viewport().get_visible_rect().size.x / _viewport_ui_scale
	var width := minf(meter.size.x, view_width - meter.position.x - margin.x)
	_status_strip.size = Vector2(width, 0.0)
	objective_anchor_changed.emit()


func _on_skill_tree_slot_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var skill_tree := get_node_or_null("SkillTreeLayer/SkillTree")
		if skill_tree != null and skill_tree.has_method("set_open"):
			skill_tree.call("set_open", true)
			get_viewport().set_input_as_handled()


func _skill_display_name(skill_id: String) -> String:
	var names: Dictionary = {
		"": "Quả cầu trắng",
		"active_wind_1": "Phong Xoáy Tụ Điểm", "active_wind_2": "Phong Bộc", "active_wind_3": "Quét Kiếm Phi Gió",
		"active_fire_1": "Ấn Hỏa Ngục", "active_fire_2": "Ma Hỏa", "active_fire_3": "Hỏa Nộ",
		"active_ice_1": "Trụ Tinh Thể Băng", "active_ice_2": "Hầm Mộ Băng Giá", "active_ice_3": "Khiên Băng",
		"active_wind_4": "Lốc Xoáy", "active_fire_4": "Mưa Thiên Thạch", "active_ice_4": "Bão Băng",
		"active_lightning_1": "Cột Thu Lôi", "active_lightning_2": "Xích Lôi", "active_lightning_3": "Sét Đánh", "active_lightning_4": "Lôi Bạo",
		"ultimate_wind_1": "Cái Chết Tựa Cơn Gió", "ultimate_wind_2": "Trăng Tối",
		"ultimate_fire_1": "Hỏa Kiếm", "ultimate_fire_2": "Hỏa Thần Giáng Lâm",
		"ultimate_ice_1": "Chân Băng", "ultimate_ice_2": "Kỷ Băng Hà",
		"ultimate_lightning_1": "Tâm Bão", "ultimate_lightning_2": "Thiên Lôi",
	}
	return str(names.get(skill_id, skill_id.replace("_", " ")))


func _skill_icon_name(skill_id: String) -> String:
	if skill_id == "":
		return ""
	var parts := skill_id.split("_")
	if parts.size() < 3:
		return ""
	if parts[0] != "active" and parts[0] != "ultimate":
		return ""
	return "%s_%s_%d" % [parts[0], parts[1], int(parts[2])]


func _load_skill_icon(icon_name: String) -> Texture2D:
	if icon_name == "":
		return null
	if not _skill_icon_cache.has(icon_name):
		_skill_icon_cache[icon_name] = load(SKILL_ICON_ROOT + icon_name + ".png") as Texture2D
	return _skill_icon_cache[icon_name] as Texture2D


func _custom_skill_icon(icon_name: String) -> Texture2D:
	var res_path := SKILL_ICON_ROOT + icon_name + ".png"
	if ResourceLoader.exists(res_path):
		return _load_skill_icon(icon_name)
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		if not _skill_icon_cache.has(icon_name):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				_skill_icon_cache[icon_name] = ImageTexture.create_from_image(img)
		return _skill_icon_cache.get(icon_name, null) as Texture2D
	return null


func _load_basic_projectile_icon(form: String) -> Texture2D:
	var basic_form := form if form in ["fire", "ice", "lightning", "wind"] else "neutral"
	var custom_basic := _custom_skill_icon("basic_" + basic_form)
	if custom_basic != null:
		return custom_basic
	if form == "wind":
		if not _skill_icon_cache.has("basic_dagger"):
			_skill_icon_cache["basic_dagger"] = load(BASIC_DAGGER_ICON) as Texture2D
		return _skill_icon_cache["basic_dagger"] as Texture2D
	var palette := form if form in ["fire", "ice", "lightning"] else "white"
	var key := "orb_" + palette
	if not _skill_icon_cache.has(key):
		var icon := AtlasTexture.new()
		icon.atlas = load("res://assets/effects/pixelfx/projectiles/orb-%s/orb-%s.png" % [palette, palette]) as Texture2D
		icon.region = Rect2(92, 14, 32, 32)
		_skill_icon_cache[key] = icon
	return _skill_icon_cache[key] as Texture2D


func _on_rage_changed(_current: float, _maximum: float) -> void:
	_refresh_rage_label()


func _configure_mana_meter() -> void:
	var meter := get_node_or_null("ManaMeter") as Control
	var bar := get_node_or_null("ManaMeter/ManaBar") as ProgressBar
	var label := get_node_or_null("ManaMeter/ManaLabel") as Label
	if meter == null or bar == null or label == null:
		return
	_mana_meter = meter
	_stamina_bar = bar
	_mana_label = label
	_mana_label.text = "MANA"
	_mana_home_pos = margin + Vector2(0, _bar.size.y * _bar.scale.y + 3)
	meter.position = _mana_home_pos
	meter.size = _bar.size * _bar.scale
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.min_value = 0.0
	bar.max_value = Player.MAX_STAMINA
	bar.step = 0.01
	bar.value = Player.MAX_STAMINA
	_mana_art = _meter_art(bar, false, true)
	label.reparent(bar)
	_meter_text(label, false)
	_mana_value_label = _hud_label()
	_mana_value_label.name = "ManaValue"
	bar.add_child(_mana_value_label)
	_meter_text(_mana_value_label, true)
	_bind_meter_hover(bar, label, _mana_value_label)
	_rage_ready_label = _hud_label()
	_rage_ready_label.text = "✦ Tuyệt kỹ sẵn sàng"
	_rage_ready_label.position = Vector2(3, meter.size.y + 3)
	_rage_ready_label.add_theme_font_size_override("font_size", 9)
	_rage_ready_label.add_theme_color_override("font_color", Color("ffe2a0"))
	_rage_ready_label.add_theme_color_override("font_outline_color", Color("171019"))
	_rage_ready_label.add_theme_constant_override("outline_size", 2)
	_rage_ready_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rage_ready_label.hide()
	meter.add_child(_rage_ready_label)
	_core_badge = _hud_label()
	_core_badge.name = "CoreOfTime"
	_core_badge.add_theme_font_size_override("font_size", 10)
	_core_badge.add_theme_color_override("font_outline_color", Color("100d22"))
	_core_badge.add_theme_constant_override("outline_size", 3)
	_core_badge.hide()
	add_child(_core_badge)


func _refresh_rage_label() -> void:
	var player := _player as Player
	if _rage_ready_label == null or player == null:
		return
	var ready := player._is_ultimate_ready(GameManager.selected_ultimate_skill)
	if _rage_ready_state == int(ready):
		return
	var became_ready := _rage_ready_state == 0 and ready
	_rage_ready_state = int(ready)
	_rage_ready_label.visible = ready
	if _rage_art != null:
		_rage_art.charged = ready
	if became_ready and not _skill_tree_is_open and not get_tree().paused:
		if _skill_slot_panels.size() > ULTIMATE_SLOT:
			_pop_control(_skill_slot_panels[ULTIMATE_SLOT], 1.18)
		UI_FEEDBACK.play(self, "upgrade", 1.12, -7.5)
	if not _using_mobile_hud:
		_fit_desktop_effects()


func _apply_viewport_layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var main_group_width := (SLOT_COUNT - 3) * SLOT_W + (SLOT_COUNT - 4) * SLOT_GAP + 2.0 * (BAR_PAD + 1.0)
	var defense_group_width := 2.0 * DEFENSE_SLOT_W + SLOT_GAP + 2.0 * (BAR_PAD + 1.0)
	var hud_width := main_group_width + defense_group_width + DEFENSE_GROUP_GAP + 130.0
	var reference_scale := (0.85 if _using_mobile_hud else REFERENCE_UI_SCALE) * minf(viewport_size.x / 480.0, viewport_size.y / 270.0)
	var available_scale := (viewport_size.x - 24.0) / maxf(hud_width, 1.0)
	_viewport_ui_scale = maxf(0.1, minf(reference_scale, available_scale))
	transform = Transform2D(Vector2(_viewport_ui_scale, 0.0), Vector2(0.0, _viewport_ui_scale), Vector2.ZERO)
	if _settings_gear != null:
		_layout_settings_gear()
	_layout_gold_counter()
	_layout_chest_toasts()
	if _level_notice_banner != null:
		_layout_level_notice(viewport_size)
	if _experience_canvas != null:
		_layout_experience_bar(viewport_size)
	if _potion_hud != null:
		var right_anchor := 1.0 / _viewport_ui_scale
		_potion_hud.anchor_left = right_anchor
		_potion_hud.anchor_right = right_anchor
		var buff_width := minf(360.0, viewport_size.x / _viewport_ui_scale * 0.46 - margin.x)
		_potion_hud.custom_minimum_size.x = buff_width
		_potion_hud.size.x = buff_width
		_potion_hud.offset_left = -margin.x - buff_width
		_potion_hud.offset_right = -margin.x
	if not _using_mobile_hud:
		_fit_desktop_effects()
	if _skill_bar_frame != null:
		var local_center_x := transform.affine_inverse() * Vector2(viewport_size.x * 0.5 + 65.0 * _viewport_ui_scale, 0.0)
		var center_anchor_x := local_center_x.x / maxf(viewport_size.x, 1.0)
		var bottom_anchor := 1.0 / _viewport_ui_scale
		_skill_bar_frame.anchor_left = center_anchor_x
		_skill_bar_frame.anchor_right = center_anchor_x
		_skill_bar_frame.anchor_top = bottom_anchor
		_skill_bar_frame.anchor_bottom = bottom_anchor
		var bar_h := SLOT_H + 2.0 * (BAR_PAD + 1.0)
		_skill_bar_frame.offset_top = -(bar_h + BAR_BOTTOM)
		_skill_bar_frame.offset_bottom = -BAR_BOTTOM
		if _menu_shortcuts != null:
			_menu_shortcuts.anchor_left = center_anchor_x
			_menu_shortcuts.anchor_right = center_anchor_x
			_menu_shortcuts.anchor_top = bottom_anchor
			_menu_shortcuts.anchor_bottom = bottom_anchor
			_menu_shortcuts.offset_top = _skill_bar_frame.offset_top
			_menu_shortcuts.offset_bottom = _skill_bar_frame.offset_bottom
		if _quick_panel != null:
			_quick_panel.anchor_left = center_anchor_x
			_quick_panel.anchor_right = center_anchor_x
			_quick_panel.anchor_top = bottom_anchor
			_quick_panel.anchor_bottom = bottom_anchor
			_quick_panel.offset_top = _skill_bar_frame.offset_top
			_quick_panel.offset_bottom = _skill_bar_frame.offset_bottom
	if _using_mobile_hud:
		# Stack level labels, XP and effects cleanly below the two full-height meters (HP + Mana).
		if _rage_ready_label != null:
			_rage_ready_label.position = Vector2(68, 1)
		if _low_health_warning != null:
			_low_health_warning.position = margin + Vector2(38, 4)
		if _potion_hud != null:
			_potion_hud.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
			_potion_hud.position = Vector2(margin.x, margin.y + 70.0)
			_potion_hud.custom_minimum_size.x = bar_size.x
			_potion_hud.size.x = bar_size.x


func _layout_experience_bar(viewport_size: Vector2) -> void:
	if _experience_bar == null:
		return
	if _using_mobile_hud:
		var left := margin.x * _viewport_ui_scale
		var top := (margin.y + 62.0) * _viewport_ui_scale
		var width := bar_size.x * _viewport_ui_scale
		_experience_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		_experience_bar.position = Vector2(left, top)
		_experience_bar.size = Vector2(width, 4.0)
		for item: Label in [_level_label, _experience_label]:
			item.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
			item.position = Vector2(left, top - 13.0 * _viewport_ui_scale)
			item.size = Vector2(width, 10.0)
			item.add_theme_font_size_override("font_size", maxi(7, roundi(9 * _viewport_ui_scale)))
		_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_experience_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		return
	var experience_scale := _viewport_ui_scale / REFERENCE_UI_SCALE
	var half_width := REFERENCE_EXP_BAR_WIDTH * 0.5 * experience_scale
	var label_scale := experience_scale
	var center_anchor_x := REFERENCE_EXP_CENTER_RATIO
	_experience_bar.anchor_left = center_anchor_x
	_experience_bar.anchor_right = center_anchor_x
	_experience_bar.offset_left = -half_width
	_experience_bar.offset_right = half_width
	_experience_bar.offset_top = -13.0 * experience_scale
	_experience_bar.offset_bottom = -9.0 * experience_scale
	_level_label.anchor_left = center_anchor_x
	_level_label.anchor_right = center_anchor_x
	_level_label.offset_left = -half_width - 22.0 * label_scale
	_level_label.offset_right = -half_width - 4.0 * label_scale
	_level_label.offset_top = -20.0 * label_scale
	_level_label.offset_bottom = -14.0 * label_scale
	_level_label.add_theme_font_size_override("font_size", maxi(5, roundi(7.0 * label_scale)))
	_experience_label.anchor_left = center_anchor_x
	_experience_label.anchor_right = center_anchor_x
	_experience_label.offset_left = half_width + 4.0 * label_scale
	_experience_label.offset_right = half_width + 40.0 * label_scale
	_experience_label.offset_top = -20.0 * label_scale
	_experience_label.offset_bottom = -14.0 * label_scale
	_experience_label.add_theme_font_size_override("font_size", maxi(5, roundi(7.0 * label_scale)))


func _build_texture_bar() -> void:
	var bar := TextureProgressBar.new()
	bar.texture_under = texture_under
	bar.texture_progress = texture_progress
	bar.texture_over = texture_over
	bar.texture_progress_offset = progress_offset
	bar.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT
	bar.nine_patch_stretch = true
	bar.stretch_margin_left = 3
	bar.stretch_margin_right = 3
	bar.stretch_margin_top = 2
	bar.stretch_margin_bottom = 2
	bar.size = bar_size
	bar.step = 0.01 # để tween mượt, mặc định step = 1 sẽ giật
	bar.position = margin
	bar.scale = Vector2(pixel_scale, pixel_scale)
	bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # giữ pixel art sắc nét
	add_child(bar)
	_bar = bar


func _build_flat_bar() -> void:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.position = margin
	bar.size = bar_size
	bar.custom_minimum_size = bar_size

	bar.step = 0.01
	bar.scale = Vector2.ONE * pixel_scale
	add_child(bar)
	_bar = bar
	_health_art = _meter_art(bar, false)


func _meter_art(bar: ProgressBar, rage: bool, mana: bool = false) -> METER:
	bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	bar.add_theme_stylebox_override("fill", StyleBoxEmpty.new())
	var art := METER.new()
	art.name = "MeterArt"
	art.rage = rage
	art.mana = mana
	bar.add_child(art)
	return art


func _meter_text(label: Label, value: bool) -> void:
	label.add_theme_font_override("font", MOBILE_ART.font())
	label.add_theme_font_size_override("font_size", 11 if value else 10)
	label.add_theme_color_override("font_color", Color("fff4df"))
	label.add_theme_color_override("font_outline_color", Color("191020"))
	label.add_theme_constant_override("outline_size", 2)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_left = bar_size.x - 66 if value else 34
	label.offset_right = -14 if value else -70
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if value else HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _bind_meter_hover(bar: Control, title: Label, value: Label) -> void:
	title.hide()
	value.hide()
	bar.mouse_filter = Control.MOUSE_FILTER_PASS
	var dialogue_hover := DialogueMeterHover.new()
	dialogue_hover.title = title
	dialogue_hover.value = value
	bar.add_child(dialogue_hover)
	bar.mouse_entered.connect(func() -> void:
		if not dialogue_hover.is_processing_input():
			title.show()
			value.show()
	)
	bar.mouse_exited.connect(func() -> void:
		if not dialogue_hover.is_processing_input():
			title.hide()
			value.hide()
	)


class DialogueMeterHover extends Node:
	var title: Label
	var value: Label
	@onready var bar := get_parent() as Control

	func _ready() -> void:
		# Dialogic's full-screen layer owns GUI hover during the timeline.
		# Observe pointer movement without taking input away from the dialogue.
		process_mode = Node.PROCESS_MODE_ALWAYS
		set_process_input(false)
		Dialogic.timeline_started.connect(_start)
		Dialogic.timeline_ended.connect(_stop)
		get_window().mouse_exited.connect(_show.bind(false))

	func _start() -> void:
		set_process_input(true)
		_update(bar.get_local_mouse_position())

	func _stop() -> void:
		set_process_input(false)
		_show(false)

	func _input(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if motion != null:
			var local := bar.get_global_transform_with_canvas().affine_inverse() * motion.position
			_update(local)

	func _update(local: Vector2) -> void:
		_show(bar.is_visible_in_tree() and Rect2(Vector2.ZERO, bar.size).has_point(local))

	func _show(visible: bool) -> void:
		title.visible = visible
		value.visible = visible


func _build_label() -> void:
	if not show_label:
		return
	var title := _hud_label()
	title.text = "MÁU"
	_bar.add_child(title)
	_meter_text(title, false)
	_label = _hud_label()
	_bar.add_child(_label)
	_meter_text(_label, true)
	_bind_meter_hover(_bar, title, _label)
	_health_icon = TextureRect.new()
	_health_icon.name = "HealthIcon"
	_health_icon.texture = HEALTH_ICON
	_health_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_health_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_health_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_health_icon.anchor_top = 0.0
	_health_icon.anchor_bottom = 1.0
	_health_icon.offset_left = 10.0
	_health_icon.offset_right = 27.0
	_health_icon.offset_top = 0.0
	_health_icon.offset_bottom = 0.0
	_health_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(_health_icon)


func _on_health_changed(current: float, maximum: float) -> void:
	var animate := _player.is_node_ready() and can_process() and not GameManager.is_changing()
	_refresh(current, maximum, animate)
	if current <= 0 and _potion_badges.has("venom_potion"):
		_potion_badges["venom_potion"].hide()


func _on_stamina_changed(current: float, maximum: float) -> void:
	var animate := _player != null and _player.is_node_ready() and can_process() and not GameManager.is_changing()
	_sync_mana_meter(current, maximum, animate)


func _sync_mana_meter(current: float, maximum: float, animate: bool) -> void:
	if _stamina_bar == null:
		return
	_stamina_bar.max_value = maximum
	if _mana_value_label != null:
		_mana_value_label.text = "%d / %d" % [roundi(current), roundi(maximum)]
	if _mana_meter != null:
		_mana_meter.visible = not _skill_tree_is_open
	var previous := _last_mana
	_last_mana = current
	if not animate or previous < 0.0:
		if is_instance_valid(_mana_tween):
			_mana_tween.kill()
		_stamina_bar.value = current
		return
	var delta_val := current - previous
	if absf(delta_val) < 1.2:
		if is_instance_valid(_mana_tween):
			_mana_tween.kill()
		_stamina_bar.value = current
		if delta_val > 0.01:
			_mana_regen_glow = 0.28
		return
	if is_instance_valid(_mana_tween):
		_mana_tween.kill()
	_mana_tween = create_tween()
	var dur := 0.13 if delta_val < 0.0 else 0.16
	_mana_tween.tween_property(_stamina_bar, "value", current, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if delta_val <= -5.0 and _mana_art != null:
		_mana_art.flash(Color("dff8ff"), 0.36)
	elif delta_val >= 1.8:
		_mana_regen_glow = 0.45
		if _mana_art != null:
			_mana_art.flash(Color("9ff4ff"), 0.72)
		if _mana_meter != null:
			_pop_control(_mana_meter, 1.035)
	if current <= 0.001 and previous > 0.001:
		_play_mana_exhausted()


func _play_mana_exhausted() -> void:
	if _mana_art != null:
		_mana_art.flash(Color("ff6870"), 0.9)
	if _mana_meter == null or not _mana_meter.is_inside_tree():
		return
	if is_instance_valid(_mana_shake_tween):
		_mana_shake_tween.kill()
	var amp := 3.6
	_mana_shake_tween = create_tween()
	_mana_shake_tween.tween_property(_mana_meter, "position", _mana_home_pos + Vector2(amp, -1.0), 0.03)
	_mana_shake_tween.tween_property(_mana_meter, "position", _mana_home_pos + Vector2(-amp * 0.8, 1.0), 0.035)
	_mana_shake_tween.tween_property(_mana_meter, "position", _mana_home_pos + Vector2(amp * 0.4, 0.0), 0.035)
	_mana_shake_tween.tween_property(_mana_meter, "position", _mana_home_pos, 0.04)


func _play_mana_insufficient() -> void:
	if _mana_art != null:
		_mana_art.flash(Color("ff7474"), 0.72)
	if _mana_meter == null or not _mana_meter.is_inside_tree():
		return
	if is_instance_valid(_mana_shake_tween):
		_mana_shake_tween.kill()
	_mana_shake_tween = create_tween()
	_mana_shake_tween.tween_property(_mana_meter, "position", _mana_home_pos + Vector2(2.4, 0.0), 0.025)
	_mana_shake_tween.tween_property(_mana_meter, "position", _mana_home_pos + Vector2(-2.0, 0.0), 0.03)
	_mana_shake_tween.tween_property(_mana_meter, "position", _mana_home_pos, 0.035)


func _refresh(current: float, maximum: float, animate: bool) -> void:
	_bar.max_value = maximum
	if _label != null:
		_label.text = "%s / %s" % [COMBAT_STATS.text(current), COMBAT_STATS.text(maximum)]
	_critical_health_active = maximum > 0 and current > 0 and current * 3 <= maximum
	if _low_health_warning != null:
		_low_health_warning.visible = _critical_health_active and not _skill_tree_is_open
	if _low_health_vignette_layer != null:
		_low_health_vignette_layer.visible = _critical_health_active and not _skill_tree_is_open
	var previous := _last_health
	var previous_max := _last_max_health
	_last_health = current
	_last_max_health = maximum
	if _tween != null:
		_tween.kill()
	if animate:
		_tween = create_tween()
		_tween.tween_property(_bar, "value", current, tween_time)
		if previous >= 0.0 and current < previous - 0.001:
			_play_health_bar_hit(clampf((previous - current) / maxf(maximum, 1.0), 0.12, 1.0))
		elif previous > 0.0 and is_equal_approx(previous_max, maximum) and current > previous + 0.001:
			_play_health_bar_heal()
	else:
		_bar.value = current


func play_damage_flash(intensity := 0.45) -> void:
	if _hit_flash_material == null or _skill_tree_is_open:
		return
	_hit_flash_alpha = maxf(_hit_flash_alpha, clampf(intensity, 0.15, 0.72))
	_hit_flash_material.set_shader_parameter("pulse_alpha", _hit_flash_alpha)
	if _hit_flash_layer != null:
		_hit_flash_layer.visible = true


func _build_hit_flash_vignette() -> void:
	_build_low_health_warning()
	_hit_flash_layer = CanvasLayer.new()
	_hit_flash_layer.name = "DamageFlashVignetteLayer"
	_hit_flash_layer.layer = layer + 1
	_hit_flash_layer.transform = Transform2D.IDENTITY
	_hit_flash_layer.visible = false
	add_child(_hit_flash_layer)
	var flash := ColorRect.new()
	flash.name = "DamageFlashVignette"
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = LOW_HEALTH_VIGNETTE_SHADER
	_hit_flash_material = ShaderMaterial.new()
	_hit_flash_material.shader = shader
	_hit_flash_material.set_shader_parameter("vignette_tint", Color(0.95, 0.12, 0.16, 1.0))
	_hit_flash_material.set_shader_parameter("edge_width", 0.16)
	_hit_flash_material.set_shader_parameter("pulse_alpha", 0.0)
	flash.material = _hit_flash_material
	_hit_flash_layer.add_child(flash)


func _play_health_bar_hit(ratio_lost: float) -> void:
	if _health_art != null:
		_health_art.flash(Color("fff2db"), 0.85)
	if is_instance_valid(_bar_shake_tween):
		_bar_shake_tween.kill()
	var bar_ctrl := _bar as Control
	if bar_ctrl != null:
		var amp := lerpf(2.2, 5.2, ratio_lost)
		_bar_shake_tween = create_tween()
		_bar_shake_tween.tween_property(bar_ctrl, "position", margin + Vector2(amp, -amp * 0.4), 0.03)
		_bar_shake_tween.tween_property(bar_ctrl, "position", margin + Vector2(-amp * 0.75, amp * 0.35), 0.04)
		_bar_shake_tween.tween_property(bar_ctrl, "position", margin + Vector2(amp * 0.35, 0.0), 0.04)
		_bar_shake_tween.tween_property(bar_ctrl, "position", margin, 0.045)
	play_damage_flash(lerpf(0.28, 0.62, ratio_lost))


func _play_health_bar_heal() -> void:
	if _health_art != null:
		_health_art.flash(Color("7cffb8"), 0.8)
	_pop_control(_bar as Control, 1.03)
	if not get_tree().paused and not GameManager.is_changing():
		UI_FEEDBACK.play(self, "heal", 1.0, -7.5)


func _pop_control(control: Control, peak := 1.14) -> void:
	if not is_instance_valid(control) or not control.is_inside_tree():
		return
	var base_scale: Vector2 = control.get_meta(&"hud_base_scale", control.scale)
	control.set_meta(&"hud_base_scale", base_scale)
	control.pivot_offset = control.size * 0.5
	if control.has_meta(&"hud_pop_tween"):
		var old_tween: Variant = control.get_meta(&"hud_pop_tween")
		if old_tween is Tween and is_instance_valid(old_tween):
			old_tween.kill()
	var tween := control.create_tween()
	tween.tween_property(control, "scale", base_scale * peak, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "scale", base_scale, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	control.set_meta(&"hud_pop_tween", tween)


func _track_slot_cooldown_feedback(index: int, remaining: float, equipped: bool, action: String, resource_ready: bool) -> void:
	if index < 0 or index >= _slot_was_cooling.size():
		return
	var cooling := remaining > 0.0
	if _slot_was_cooling[index] and not cooling and equipped and not _skill_tree_is_open and not get_tree().paused:
		_slot_ready_flash[index] = 0.38
		_pop_control(_skill_slot_panels[index], 1.16)
		UI_FEEDBACK.play(self, "cooldown_ready", 1.0 + float(index) * 0.04, -9.5)
	_slot_was_cooling[index] = cooling
	if not _skill_tree_is_open and not get_tree().paused and not _using_mobile_hud \
			and not action.is_empty() and InputMap.has_action(action) and Input.is_action_just_pressed(action):
		if equipped and (cooling or not resource_ready):
			_slot_reject_flash[index] = 0.24
			_pop_control(_skill_slot_panels[index], 0.92)
			if not resource_ready and not cooling:
				_play_mana_insufficient()
			var now := Time.get_ticks_msec()
			if now - _last_reject_msec > 180:
				_last_reject_msec = now
				UI_FEEDBACK.play(self, "error", 1.15, -10.5)


func _build_experience_bar() -> void:
	# Independent canvas avoids the legacy HUD horizontal scale (1.5x).
	var canvas := CanvasLayer.new()
	canvas.name = "ExperienceHUD"
	canvas.layer = layer
	add_child(canvas)
	_experience_canvas = canvas
	var frame := Control.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(frame)
	_experience_bar = ProgressBar.new()
	_experience_bar.name = "ExperienceBar"
	var viewport_size := get_viewport().get_visible_rect().size
	var half_width := REFERENCE_EXP_BAR_WIDTH * 0.5 * (_viewport_ui_scale / REFERENCE_UI_SCALE)
	_experience_bar.anchor_left = REFERENCE_EXP_CENTER_RATIO
	_experience_bar.anchor_right = REFERENCE_EXP_CENTER_RATIO
	_experience_bar.anchor_top = 1.0
	_experience_bar.anchor_bottom = 1.0
	_experience_bar.offset_left = -half_width
	_experience_bar.offset_right = half_width
	_experience_bar.offset_top = -13.0
	_experience_bar.offset_bottom = -9.0
	_experience_bar.show_percentage = false
	_experience_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := StyleBoxFlat.new()
	background.bg_color = Color("321d28")
	background.border_color = Color("bf874f")
	background.set_border_width_all(1)
	background.set_corner_radius_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("32b8e5")
	fill.set_corner_radius_all(2)
	_experience_bar.add_theme_stylebox_override("background", background)
	_experience_bar.add_theme_stylebox_override("fill", fill)
	frame.add_child(_experience_bar)
	_level_label = _hud_label()
	_level_label.name = "LevelLabel"
	_level_label.anchor_left = REFERENCE_EXP_CENTER_RATIO
	_level_label.anchor_right = REFERENCE_EXP_CENTER_RATIO
	_level_label.anchor_top = 1.0
	_level_label.anchor_bottom = 1.0
	_level_label.offset_left = -half_width - 22.0
	_level_label.offset_top = -20.0
	_level_label.offset_right = -half_width - 4.0
	_level_label.offset_bottom = -14.0
	_level_label.add_theme_font_size_override("font_size", 7)
	_level_label.add_theme_color_override("font_color", Color("ffffff"))
	_level_label.add_theme_color_override("font_outline_color", Color("321d28"))
	_level_label.add_theme_constant_override("outline_size", 1)
	_level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_level_label)
	_experience_label = _hud_label()
	_experience_label.name = "ExperienceLabel"
	_experience_label.anchor_left = REFERENCE_EXP_CENTER_RATIO
	_experience_label.anchor_right = REFERENCE_EXP_CENTER_RATIO
	_experience_label.anchor_top = 1.0
	_experience_label.anchor_bottom = 1.0
	_experience_label.offset_left = half_width + 4.0
	_experience_label.offset_right = half_width + 40.0
	_experience_label.offset_top = -20.0
	_experience_label.offset_bottom = -14.0
	_experience_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_experience_label.add_theme_font_size_override("font_size", 7)
	_experience_label.add_theme_color_override("font_color", Color.WHITE)
	_experience_label.add_theme_color_override("font_outline_color", Color("321d28"))
	_experience_label.add_theme_constant_override("outline_size", 1)
	_experience_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_experience_label)
	_level_notice_canvas = CanvasLayer.new()
	_level_notice_canvas.name = "LevelNoticeLayer"
	_level_notice_canvas.layer = layer + 3
	add_child(_level_notice_canvas)
	_level_notice_banner = VBoxContainer.new()
	_level_notice_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level_notice_banner.add_theme_constant_override("separation", 0)
	_level_notice_canvas.add_child(_level_notice_banner)
	_level_notice = _make_level_notice_label("LevelUpNotice", Color("79ffd4"), 8)
	_level_points_notice = _make_level_notice_label("SkillPointsNotice", Color("e3fff5"), 5)
	_level_notice_banner.resized.connect(_center_level_notice_pivot)
	_level_notice_banner.hide()
	_layout_level_notice(viewport_size)
	_layout_experience_bar(viewport_size)
	_refresh_skill_points()


func _make_level_notice_label(label_name: String, text_color: Color, outline: int) -> Label:
	var notice := _hud_label()
	notice.name = label_name
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_color_override("font_color", text_color)
	notice.add_theme_color_override("font_outline_color", Color("0c242b"))
	notice.add_theme_constant_override("outline_size", outline)
	_level_notice_banner.add_child(notice)
	return notice


func _layout_level_notice(viewport_size: Vector2) -> void:
	var width := minf(480.0, viewport_size.x * 0.92)
	var font_size := clampi(roundi(minf(viewport_size.x / 12.0, viewport_size.y / 6.5)), 18, 42)
	_level_notice.add_theme_font_size_override("font_size", font_size)
	_level_points_notice.add_theme_font_size_override("font_size", roundi(font_size * 0.48))
	_level_notice_banner.size.x = width
	_level_notice_banner.position = Vector2((viewport_size.x - width) / 2.0, viewport_size.y * 0.39)
	_center_level_notice_pivot()


func _center_level_notice_pivot() -> void:
	_level_notice_banner.pivot_offset = Vector2(_level_notice_banner.size.x / 2.0, 0.0)


func _on_level_gained(level: int, points: int) -> void:
	_pending_level_notices.append(Vector2i(level, points))


func _advance_level_notices() -> void:
	if _pending_level_notices.is_empty():
		return
	for banner in get_tree().get_nodes_in_group(&"wave_announcements"):
		if banner.is_visible_in_tree():
			if _notice_tween != null:
				_notice_tween.kill()
				_notice_tween = null
				_level_notice_banner.hide()
			return
	if _notice_tween != null:
		return
	var reward: Vector2i = _pending_level_notices.front()
	_level_notice.text = "LÊN CẤP %d" % reward.x
	var hp := GameManager.PROGRESSION.health_growth(reward.x) - GameManager.PROGRESSION.health_growth(reward.x - 1)
	var attack := GameManager.PROGRESSION.attack_growth(reward.x) - GameManager.PROGRESSION.attack_growth(reward.x - 1)
	var points := "+%d SP   ·   " % reward.y if reward.y > 0 else ""
	_level_points_notice.text = points + "+%s HP tối đa   ·   +%s công" % [COMBAT_STATS.text(hp), COMBAT_STATS.text(attack)]
	_level_points_notice.show()
	_level_notice_banner.modulate.a = 1.0
	_level_notice_banner.scale = Vector2.ONE * 0.82
	_level_notice_banner.show()
	UI_FEEDBACK.play(self, "level_up", 1.0, -4.5)
	if is_instance_valid(_player):
		BATTLE_FX.level_up(_player)
	_notice_tween = create_tween()
	_notice_tween.tween_property(_level_notice_banner, "scale", Vector2.ONE * 1.04, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_notice_tween.tween_property(_level_notice_banner, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_notice_tween.tween_interval(0.56)
	_notice_tween.tween_property(_level_notice_banner, "modulate:a", 0.0, 0.35)
	_notice_tween.finished.connect(_finish_level_notice)


func _finish_level_notice() -> void:
	_level_notice_banner.hide()
	_pending_level_notices.pop_front()
	_notice_tween = null


func _build_inventory_shortcut(row: HBoxContainer) -> void:
	var button := Button.new()
	button.name = "BackpackShortcut"
	button.custom_minimum_size = Vector2(SLOT_W, SLOT_H)
	button.tooltip_text = _input_hint("inventory") + " · Ba lô"
	button.focus_mode = Control.FOCUS_NONE
	var style := StyleBoxFlat.new()
	style.bg_color = SLOT_INK
	style.border_color = SLOT_EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	button.add_theme_stylebox_override("normal", style)
	button.pressed.connect(func() -> void: InventoryMenu.open_menu())
	row.add_child(button)
	var icon := TextureRect.new()
	icon.texture = MOBILE_ART.icon("inventory")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2(4, 4)
	icon.size = Vector2(SLOT_W - 8, SLOT_H - 8)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon)
	var key := _hud_label()
	key.text = _input_hint("inventory", true)
	key.position = Vector2(3, SLOT_H - 14.0)
	key.size = Vector2(18, 13)
	key.add_theme_font_size_override("font_size", 9)
	key.add_theme_color_override("font_color", Color.WHITE)
	key.add_theme_color_override("font_outline_color", Color("10161b"))
	key.add_theme_constant_override("outline_size", 2)
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(key)
