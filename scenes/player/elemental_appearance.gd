extends Node
## Presentation derived from the existing elemental weapon progression; no saved state.
const SHEETS := {
	"fire": [preload("res://assets/characters/elemental/fire_tier2.png"), preload("res://assets/characters/elemental/fire_tier3.png")],
	"ice": [preload("res://assets/characters/elemental/ice_tier2.png"), preload("res://assets/characters/elemental/ice_tier3.png")],
	"lightning": [preload("res://assets/characters/elemental/lightning_tier2.png"), preload("res://assets/characters/elemental/lightning_tier3.png")],
	"wind": [preload("res://assets/characters/elemental/wind_tier2.png"), preload("res://assets/characters/elemental/wind_tier3.png")],
}
const COLUMNS := {"down": 0, "left": 1, "right": 1, "up": 2}
const COLORS := {"fire": Color("ff9253"), "ice": Color("92eaff"), "lightning": Color("fff084"), "wind": Color("9bffd4")}
const FX_ID := "arcane/mana-burst"
const FX_META_PATH := "res://assets/effects/pixelfx/arcane/mana-burst/mana-burst.json"
var _player: Player
var _base_texture: Texture2D
var _base_rows := 38
var _base_library: AnimationLibrary
var _elemental_library: AnimationLibrary
var _appearance_key := ""
var _initialized := false
var _transformation: AnimatedSprite3D

func _ready() -> void:
	_player = get_parent() as Player
	_player.ready.connect(_initialize, CONNECT_ONE_SHOT)

func _initialize() -> void:
	_base_texture = _player.sprite.texture
	_base_rows = _player.sprite.vframes
	# Never mutate the shared player_anims.tres or another Player's animation.
	_base_library = _player.anim_player.get_animation_library("")
	_elemental_library = _base_library.duplicate(true) as AnimationLibrary
	for facing: String in COLUMNS:
		var col: int = COLUMNS[facing]
		_set_rows("idle_" + facing, [4, 31, 32, 5, 33, 34], col, [0.0, 0.1, 0.2, 0.3, 0.4, 0.5], 0.6, true)
		_set_rows("fall_" + facing, [27, 28, 29, 30], col, [0.0, 0.15, 0.3, 0.45], 0.6, true)
		_set_rows("jump_" + facing, [9, 10, 27, 28, 29, 30], col, [0.0, 0.12, 0.25, 0.4, 0.55, 0.7], 0.85, false)
		_set_rows("dead_" + facing, [24, 25, 26, 35, 36, 37], col, [0.0, 0.12, 0.26, 0.46, 0.62, 0.76], 0.9, false)
		# Original parry frames mix columns; new sheets require one facing column.
		var parry := _elemental_library.get_animation("parry_" + facing)
		var track := parry.find_track(NodePath("Sprite3D:frame"), Animation.TYPE_VALUE)
		var count := parry.track_get_key_count(track)
		for index in count:
			var row := 11 + (roundi(index * 3.0 / float(count - 1)) if count > 1 else 0)
			parry.track_set_key_value(track, index, row * 4 + col)
	GameManager.skill_progress_changed.connect(_refresh)
	_player.health_changed.connect(_on_health_changed)
	_refresh()
	_initialized = true

func _set_rows(anim_name: String, rows: Array, col: int, times: Array, duration: float, looping: bool) -> void:
	var anim := _elemental_library.get_animation(anim_name)
	var track := anim.find_track(NodePath("Sprite3D:frame"), Animation.TYPE_VALUE)
	for index in range(anim.track_get_key_count(track) - 1, -1, -1):
		anim.track_remove_key(track, index)
	for index in rows.size():
		anim.track_insert_key(track, float(times[index]), int(rows[index]) * 4 + col)
	anim.length = duration
	anim.loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE

func _refresh() -> void:
	var element := GameManager.weapon_form
	var tier := clampi(GameManager.weapon_evolution_tier(), 0, 2)
	var key := "%s:%d" % [element, tier] if SHEETS.has(element) and tier > 0 else "base"
	if key == _appearance_key:
		return
	_clear_transformation()
	var animator := _player.anim_player
	var anim_name := animator.current_animation
	var position := animator.current_animation_position if animator.is_animation_active() else 0.0
	var playing := animator.is_playing()
	animator.stop()
	# Reset before swapping sheets so the current frame always starts in bounds.
	_player.sprite.frame = 0
	_player.sprite.texture = _base_texture if key == "base" else SHEETS[element][tier - 1]
	_player.sprite.vframes = _base_rows if key == "base" else 38
	animator.remove_animation_library("")
	animator.add_animation_library("", _elemental_library)
	if anim_name.is_empty():
		anim_name = "idle_" + _player.direction
	if animator.has_animation(anim_name):
		var anim := animator.get_animation(anim_name)
		animator.play(anim_name)
		animator.seek(fmod(position, anim.length) if anim.loop_mode != Animation.LOOP_NONE else minf(position, anim.length), true)
		if not playing:
			animator.pause()
	_appearance_key = key
	# Active ultimate overlays must sample the newly selected texture/row count.
	_player._update_ultimate_neon_frame_region()
	if _initialized and key != "base" and _player.health > 0:
		_play_transformation(element, tier)

func _play_transformation(element: String, tier: int) -> void:
	var frames := BattleVFX.prepare_frames("pixelfx", FX_ID)
	if frames == null:
		return
	var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FX_META_PATH))
	var metadata: Dictionary = document.meta.pixelfx
	var size: Array = metadata.frameSize
	var pivot: Array = metadata.pivot
	_transformation = AnimatedSprite3D.new()
	_transformation.name = "ElementalTransformation"
	_transformation.sprite_frames = frames
	_transformation.pixel_size = (5.4 if tier == 1 else 6.2) / float(size[0])
	_transformation.offset = Vector2(float(size[0]) * 0.5 - float(pivot[0]), float(pivot[1]) - float(size[1]) * 0.5)
	_transformation.modulate = COLORS[element]
	_transformation.speed_scale = 1.6
	_transformation.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_transformation.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_transformation.shaded = false
	_transformation.no_depth_test = true
	_transformation.render_priority = 122
	_player.add_child(_transformation)
	_transformation.animation_finished.connect(_transformation.queue_free, CONNECT_ONE_SHOT)
	_transformation.play("default")

func _on_health_changed(value: float, _maximum: float) -> void:
	if value <= 0.0:
		_clear_transformation()

func _clear_transformation() -> void:
	if is_instance_valid(_transformation):
		_transformation.queue_free()
	_transformation = null
