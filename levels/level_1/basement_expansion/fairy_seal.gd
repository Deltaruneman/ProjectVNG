extends RoomGate
## Independent story seal: combat room gates never own this barrier.
const LOCKED_MESSAGE := "Một sức mạnh kì lạ khiến bạn không thể bước qua"
const ROUTE := preload("void_route.gd")
var _unlocked := false
var _legacy_exit := false
var _seal_fx: Node3D


func _open_for_route() -> bool:
	return _legacy_exit or ROUTE.opened(1 if get_parent().name == &"B1" else 2)

func _ready() -> void:
	_legacy_exit = GameManager.pending_spawn in ["b1_annex_entry", "b2_annex_entry"]
	super._ready()
	$SealLabel.text = LOCKED_MESSAGE
	$SealLabel.font = preload("res://ui/pixel_theme.gd").font()
	$SealLabel.font_size = 28
	$SealLabel.width = 420.0
	# Both annex entrances face the public approach on the +X side.
	$SealLabel.position = to_local(global_position + Vector3(3.3, 4.6, 0))
	$SealLabel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	$SealLabel.no_depth_test = true
	$SealLabel.render_priority = 8
	$SealLabel.outline_render_priority = 7
	_build_seal_effect()
	_sync()

func _process(_delta: float) -> void:
	# Let a save made inside the former optional area walk back out.
	var stage := GameManager.current_stage
	if is_instance_valid(stage) and stage.is_ancestor_of(self) and not GameManager.is_changing():
		var p := stage.player.global_position
		if _legacy_exit and p.x > global_position.x + 2:
			_legacy_exit = false
	if _unlocked != _open_for_route():
		_sync()
	$SealLabel.visible = not _unlocked and is_instance_valid(stage) and stage.is_ancestor_of(self) and stage.player.global_position.distance_to(global_position) < 14.0
	# The annex lies west of the seal; keep the display on the public side only.
	_seal_fx.visible = not _unlocked and is_instance_valid(stage) and stage.is_ancestor_of(self) \
		and stage.player.global_position.x >= global_position.x - 0.15 \
		and stage.player.global_position.distance_to(global_position) < 18.0
	var camera := get_viewport().get_camera_3d()
	if _seal_fx.visible and camera != null:
		# Explicit camera-facing basis preserves the requested90-degree roll.
		var facing := camera.global_basis * Basis(Vector3.BACK, PI * 0.5)
		for sprite: AnimatedSprite3D in _seal_fx.get_children(): sprite.global_basis = facing

func _build_seal_effect() -> void:
	_seal_fx = Node3D.new()
	_seal_fx.name = "SealRunes"
	_seal_fx.position = Vector3(0, 0.12, -0.75)
	_seal_fx.visible = false
	add_child(_seal_fx)
	var frames := BattleVFX.prepare_frames("pixelfx", "environment/fairy-seal-runes")
	if frames == null: return
	var count := maxi(1, ceili(width / 4.0))
	for index in count:
		var sprite := AnimatedSprite3D.new()
		sprite.name = "RuneCircle" + str(index)
		sprite.set_meta("fairy_seal_effect", true)
		sprite.sprite_frames = frames
		sprite.position.x = (float(index) + 0.5) * width / count - width * 0.5
		sprite.position.y = 1.4
		sprite.pixel_size = 0.042
		# Export metadata:136x100, pivot(68,80),24fps, seamless4s loop.
		sprite.offset = Vector2(0, 30)
		sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.shaded = false
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.modulate = Color(0.82, 0.8, 1.0, 0.88)
		_seal_fx.add_child(sprite)
		sprite.play("default")
		sprite.frame = (index * 37) % frames.get_frame_count("default")

func _sync() -> void:
	_unlocked = _open_for_route()
	if _unlocked and is_instance_valid(_seal_fx): _seal_fx.hide()
	if _unlocked: open(false)
	else: close(false)
	$SealLabel.visible = not _unlocked
	var finder := get_parent().get_node_or_null("Pathfinder")
	if finder != null:
		finder._built = false
		finder._astar.clear()
		finder._ids.clear()
