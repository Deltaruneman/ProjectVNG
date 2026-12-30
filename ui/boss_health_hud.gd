extends CanvasLayer

const COMBAT_STATS := preload("res://scripts/combat_stats.gd")
const HEALTH_BAR_DRAIN := preload("res://ui/health_bar_drain.gd")
## Original Dark Fairy treatment: native HP texture and plain name, without a menu panel.
const CATALOG := preload("res://scripts/boss_catalog.gd")
var actor: EnemyCharacter
var panel: Panel
var bar: TextureProgressBar
var title: Label
var amount: Label
var _drain: HEALTH_BAR_DRAIN
func _ready() -> void:
	actor = get_parent() as EnemyCharacter
	layer = 28
	panel = Panel.new()
	panel.name = "Frame"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(panel)
	move_child(panel,0)
	bar = get_node_or_null("Bar") as TextureProgressBar
	if bar == null:
		bar = TextureProgressBar.new()
		bar.name = "Bar"
		add_child(bar)
	bar.texture_under = preload("res://ui/healthbar_empty.tres")
	bar.texture_progress = preload("res://ui/healthbar_full.tres")
	var fill := ShaderMaterial.new()
	fill.shader = preload("res://ui/boss_health_fill.gdshader")
	fill.set_shader_parameter("boss_tint",CATALOG.accent(actor))
	bar.material = fill
	bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bar.nine_patch_stretch = true
	bar.stretch_margin_left = 3
	bar.stretch_margin_right = 3
	bar.stretch_margin_top = 2
	bar.stretch_margin_bottom = 2
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.step = 0.01
	_drain = HEALTH_BAR_DRAIN.attach(bar)
	title = get_node_or_null("Name") as Label
	if title == null:
		title = Label.new()
		title.name = "Name"
		add_child(title)
	amount = Label.new()
	amount.name = "Health"
	add_child(amount)
	for label in [title,amount]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_override("font", preload("res://ui/pixel_theme.gd").font())
		label.add_theme_font_size_override("font_size",11)
		label.add_theme_color_override("font_color",Color("fff0c4"))
		label.add_theme_color_override("font_shadow_color",Color.BLACK)
		label.add_theme_constant_override("shadow_offset_x",1)
		label.add_theme_constant_override("shadow_offset_y",1)
		label.clip_text = true
	get_viewport().size_changed.connect(_layout.call_deferred)
	_layout()
	if is_instance_valid(actor):
		sync_health(actor.health, actor.max_health, false)
	refresh()
func sync_health(current: float, maximum: float, animate: bool = true) -> void:
	if bar == null:
		return
	if _drain == null:
		_drain = HEALTH_BAR_DRAIN.attach(bar)
	_drain.sync(current, maximum, animate)
func _layout() -> void:
	var viewport := get_viewport().get_visible_rect().size
	var width := minf(280, viewport.x * 0.62)
	var top := 44.0
	if preload("res://ui/mobile_controls.gd").is_mobile_device():
		width = minf(190.0, viewport.x * 0.32)
		var hud := get_tree().get_first_node_in_group("hud") as PlayerHUD
		if hud != null:
			var health := hud.health_frame_bounds()
			var clearance := viewport.x - 2.0 * (health.end.x + 10.0)
			if clearance >= 138.0:
				width = minf(width, clearance)
			else:
				top = health.end.y + health.size.y * 2.0 + 14.0
				width = minf(180.0, viewport.x * 0.52)
	panel.position = Vector2((viewport.x-width)*0.5,top)
	panel.size = Vector2(width,34)
	for control in [bar,title,amount]: control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	title.position = panel.position + Vector2(0,17)
	title.size = Vector2(width,16)
	bar.position = panel.position
	bar.size = Vector2(width,12)
	amount.position = panel.position + Vector2(8,29)
	amount.size = Vector2(width-16,12)
func _process(_delta: float) -> void: refresh()
func refresh() -> void:
	if not is_instance_valid(actor): return
	var player = GameManager.current_stage.player if is_instance_valid(GameManager.current_stage) else null
	var active: bool = actor.health > 0 and actor.is_visible_in_tree() and is_instance_valid(player) and not player.is_talking and not GameManager.is_changing()
	if is_instance_valid(actor._combat_room): active = active and actor._combat_room._locked_in and actor.is_player_in_combat_room(player)
	else: active = active and actor.global_position.distance_to(player.global_position) < 18 and absf(actor.global_position.y-player.global_position.y) < 2.5
	active = active and not actor.get_meta("boss_intro_pending",false)
	for control in [panel,bar,title]: control.visible = active
	amount.hide()
	sync_health(actor.health, actor.max_health, true)
	var suffix := ""
	if "phase" in actor: suffix = " / PHASE %d" % actor.get("phase")
	elif "enraged" in actor and actor.get("enraged"): suffix = " / ENRAGED"
	if "shield_hits" in actor and actor.get("shield_hits") > 0: suffix += " / SHIELD"
	title.text = str(CATALOG.profile(actor)[0]) + suffix
	amount.text = "%s / %s" % [COMBAT_STATS.text(actor.health),COMBAT_STATS.text(actor.max_health)]
