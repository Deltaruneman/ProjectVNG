extends CanvasLayer
## One shared top-center boss frame, including the legacy Fairy Bar/Name contract.
const CATALOG := preload("res://scripts/boss_catalog.gd")
const ART := preload("res://ui/arcana_theme.gd")
var actor: EnemyCharacter
var panel: Panel
var bar: TextureProgressBar
var title: Label
var amount: Label
func _ready() -> void:
	actor = get_parent() as EnemyCharacter
	layer = 28
	panel = Panel.new()
	panel.name = "Frame"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", ART.skin("panel-body", 4))
	add_child(panel)
	move_child(panel,0)
	bar = get_node_or_null("Bar") as TextureProgressBar
	if bar == null:
		bar = TextureProgressBar.new()
		bar.name = "Bar"
		add_child(bar)
	bar.texture_under = preload("res://ui/healthbar_empty.tres")
	bar.texture_progress = preload("res://ui/healthbar_full.tres")
	bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bar.nine_patch_stretch = true
	bar.stretch_margin_left = 3
	bar.stretch_margin_right = 3
	bar.stretch_margin_top = 2
	bar.stretch_margin_bottom = 2
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.step = 0.01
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
		label.add_theme_font_size_override("font_size",8)
		label.add_theme_color_override("font_color",ART.GOLD)
		label.add_theme_color_override("font_shadow_color",Color.BLACK)
		label.add_theme_constant_override("shadow_offset_x",1)
		label.add_theme_constant_override("shadow_offset_y",1)
		label.clip_text = true
	get_viewport().size_changed.connect(_layout)
	_layout()
	refresh()
func _layout() -> void:
	var viewport := get_viewport().get_visible_rect().size
	var width := minf(270, viewport.x - 24)
	panel.position = Vector2((viewport.x-width)*0.5,44)
	panel.size = Vector2(width,44)
	for control in [bar,title,amount]: control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	title.position = panel.position + Vector2(8,4)
	title.size = Vector2(width-16,12)
	bar.position = panel.position + Vector2(8,19)
	bar.size = Vector2(width-16,9)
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
	for control in [panel,bar,title,amount]: control.visible = active
	bar.max_value = actor.max_health
	bar.value = actor.health
	var suffix := ""
	if "phase" in actor: suffix = " · GIAI ĐOẠN %d" % actor.get("phase")
	elif "enraged" in actor and actor.get("enraged"): suffix = " · CUỒNG NỘ"
	if "shield_hits" in actor and actor.get("shield_hits") > 0: suffix += " · KHIÊN"
	title.text = str(CATALOG.profile(actor)[0]) + suffix
	amount.text = "%s / %s" % [snappedf(actor.health,0.1),actor.max_health]
