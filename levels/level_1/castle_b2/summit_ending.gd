extends Node
## The summit retains its real death and reward effects. The loop belongs to the film.
const Film := preload("res://dialog/chapter_film.gd")
const CHRONOS := preload("res://scenes/enemies/chronos/chronos.gd")
const DEATH_PAN_SECONDS := 0.6
const RAY_COUNT := 14
const BURST_SECONDS := 1.5
const FANFARE_PATHS := [
	"res://assets/music/victory_fanfare_short.ogg",
	"res://assets/music/victory_fanfare_short.mp3",
	"res://assets/music/victory_fanfare_short.wav",
]

var _camera: Camera3D
var _fx_root: Control
var _sequence_started := false
@onready var _stage := get_parent() as Stage
@onready var _player := _stage.get_node("Player") as Player
@onready var _camera_rig := _stage.get_node("CameraRig") as CameraRig


func _ready() -> void:
	var boss := _stage.get_node_or_null("Arena/Chronos") as CHRONOS
	if boss != null:
		boss.defeated.connect(_begin_ending, Object.CONNECT_DEFERRED)
	_build_overlay()


func _begin_ending() -> void:
	if _sequence_started or not is_instance_valid(_player):
		return
	_sequence_started = true
	# CameraRig sits after this node in the scene, so its camera only exists once the fight is over.
	_camera = _camera_rig.camera
	_stage.get_node("Victory").visible = false
	_stage.get_node("EncounterHUD").visible = false
	_player.velocity = Vector3.ZERO
	# Lock controls but keep the player processing, so the idle animation keeps playing.
	if _player.has_method("start_talk"):
		_player.call("start_talk")
	if _player.has_method("suppress_blade"):
		_player.call("suppress_blade", true)
	_camera_rig.process_mode = Node.PROCESS_MODE_DISABLED
	# Let Chronos' death play out before any victory effect starts.
	await _watch_boss_death()
	if not is_inside_tree():
		return
	_play_victory_burst()
	await get_tree().create_timer(BURST_SECONDS).timeout
	if not is_inside_tree():
		return
	await Film.new().play(_stage, "chronos_ending")
	if not is_inside_tree() or GameManager.is_changing():
		return
	GameManager.flags["story_chronos_ending"] = true
	GameManager.save_game()
	GameManager.change_stage("res://levels/level_1/garden.tscn", "garden_start")


## Slides the gameplay shot onto Chronos (it may be off-centre) and waits for the death effect.
func _watch_boss_death() -> void:
	var boss := _stage.get_node_or_null("Arena/Chronos") as CHRONOS
	if boss == null:
		return
	var offset := boss.global_position - _player.global_position
	offset.y = 0.0
	# The rig already leans up to 3 m towards the arena centre during the fight.
	var pan := offset - offset.limit_length(3.0)
	create_tween().tween_property(_camera, "global_position", _camera.global_position + pan, DEATH_PAN_SECONDS) \
		.set_trans(Tween.TRANS_SINE)
	await boss.death_finished


## Chronos' clock breaks: white flash, rotating light rays and (if present) a fanfare.
func _play_victory_burst() -> void:
	_play_fanfare()
	var size := _fx_root.get_viewport_rect().size
	var rays := Node2D.new()
	rays.position = size * 0.5
	rays.modulate.a = 0.0
	_fx_root.add_child(rays)
	var length := size.length()
	var half_width := PI / float(RAY_COUNT) * 0.35
	for i in RAY_COUNT:
		var angle := TAU * float(i) / float(RAY_COUNT)
		var wedge := Polygon2D.new()
		wedge.polygon = PackedVector2Array([
			Vector2.ZERO,
			Vector2.from_angle(angle - half_width) * length,
			Vector2.from_angle(angle + half_width) * length,
		])
		wedge.color = Color("ffe9b0") if i % 2 == 0 else Color("fff6dc")
		rays.add_child(wedge)
	var flash := ColorRect.new()
	flash.color = Color(1.0, 0.97, 0.86, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_root.add_child(flash)
	var flash_tween := create_tween()
	flash_tween.tween_property(flash, "color:a", 0.9, 0.12)
	flash_tween.tween_property(flash, "color:a", 0.0, 0.7)
	flash_tween.tween_callback(flash.queue_free)
	var ray_tween := create_tween()
	ray_tween.tween_property(rays, "modulate:a", 0.5, 0.35).set_delay(0.1)
	ray_tween.tween_interval(BURST_SECONDS - 1.2)
	ray_tween.tween_property(rays, "modulate:a", 0.0, 0.9)
	ray_tween.tween_callback(rays.queue_free)
	create_tween().tween_property(rays, "rotation", 0.9, BURST_SECONDS + 0.5)


func _play_fanfare() -> void:
	for path in FANFARE_PATHS:
		if ResourceLoader.exists(path):
			var player := AudioStreamPlayer.new()
			player.stream = load(path)
			player.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(player)
			player.play()
			player.finished.connect(player.queue_free)
			return


func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.name = "FinaleOverlay"
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var full_screen := Control.new()
	full_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(full_screen)
	_fx_root = Control.new()
	_fx_root.name = "VictoryFx"
	_fx_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_screen.add_child(_fx_root)
