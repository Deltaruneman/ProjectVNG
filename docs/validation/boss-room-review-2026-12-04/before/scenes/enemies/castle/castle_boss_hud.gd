extends CanvasLayer
var actor: EnemyCharacter
var panel: PanelContainer
var title: Label
var bar: ProgressBar

func _ready() -> void:
	actor = get_parent() as EnemyCharacter
	layer = 28
	panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055,0.035,0.09,0.95)
	style.border_color = Color(0.64,0.38,0.87)
	style.set_border_width_all(1)
	style.set_content_margin_all(3)
	panel.add_theme_stylebox_override("panel",style)
	var column := VBoxContainer.new()
	panel.add_child(column)
	title = Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",8)
	title.clip_text = true
	column.add_theme_constant_override("separation",2)
	column.add_child(title)
	bar = ProgressBar.new()
	bar.custom_minimum_size.y = 5
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.65,0.16,0.42)
	bar.add_theme_stylebox_override("fill",fill)
	column.add_child(bar)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	var viewport := get_viewport().get_visible_rect().size
	panel.size = Vector2(minf(180,viewport.x*0.38),26)
	panel.position = Vector2(viewport.x-panel.size.x-8,8)

func _process(_delta: float) -> void:
	var player := GameManager.current_stage.player if is_instance_valid(GameManager.current_stage) else null
	panel.visible = actor.health > 0 and is_instance_valid(player) and actor.is_visible_in_tree() and actor.is_player_in_combat_room(player) and actor._combat_room._locked_in
	if not panel.visible: return
	title.text = actor.boss_title + (" · CUỒNG NỘ" if actor.enraged else "")
	bar.max_value = actor.max_health
	bar.value = actor.health
