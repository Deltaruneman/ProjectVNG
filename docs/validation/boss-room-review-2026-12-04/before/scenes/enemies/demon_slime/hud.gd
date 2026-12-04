extends CanvasLayer
## Dark Fairy's native health textures, in a centered bar clear of the Player HUD.
var actor: Node
var bar: TextureProgressBar
var title: Label

func _ready() -> void:
	actor = get_parent()
	layer = 28
	bar = TextureProgressBar.new()
	bar.name = "Bar"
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
	add_child(bar)
	title = Label.new()
	title.name = "Name"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 9)
	title.add_theme_color_override("font_shadow_color", Color.BLACK)
	title.add_theme_constant_override("shadow_offset_x", 1)
	title.add_theme_constant_override("shadow_offset_y", 1)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_process(0)

func _layout() -> void:
	var viewport := get_viewport().get_visible_rect().size
	var width := minf(200, viewport.x * 0.46)
	bar.position = Vector2((viewport.x - width) * 0.5, 31)
	bar.size = Vector2(width, 9)
	title.position = Vector2(bar.position.x, 17)
	title.size = Vector2(width, 13)

func _process(_delta: float) -> void:
	var player = GameManager.current_stage.player if is_instance_valid(GameManager.current_stage) else null
	var room = actor._combat_room
	var active: bool = actor.health > 0 and actor.is_visible_in_tree() and is_instance_valid(room) and room._locked_in and actor.is_player_in_combat_room(player)
	bar.visible = active
	title.visible = active
	if active:
		bar.max_value = actor.max_health
		bar.value = actor.health
		title.text = "DEMON SLIME / PHASE %d" % actor.phase
