extends AudioStreamPlayer

const DEFAULT_MUSIC = preload("res://assets/music/keys_to_the_keep.mp3")
const BASEMENT_MUSIC = preload("res://assets/music/Through_the_Gilded_Vaults.mp3")
const BASEMENT_1_MUSIC = preload("res://assets/music/once_upon_a_time_loop_fixed.mp3")
const GARDEN_MUSIC = preload("res://assets/music/fairy_adventure_loop_fixed.mp3")
const BATTLE_MUSIC = preload("res://assets/music/heartfelt-battle_fixed.mp3")
const BOSS_STINGER = preload("res://assets/music/heavy_concept_b_trimmed.mp3")

var _battle_depth := 0
var _resume_position := 0.0
var _scene_music: AudioStream = DEFAULT_MUSIC
var _stinger: AudioStreamPlayer


func _ready() -> void:
	# The new tracks are imported with loop off; looping is turned on here.
	for track in [BASEMENT_1_MUSIC, GARDEN_MUSIC, BATTLE_MUSIC]:
		track.loop = true
	_stinger = AudioStreamPlayer.new()
	_stinger.bus = bus
	_stinger.stream = BOSS_STINGER
	add_child(_stinger)
	get_tree().scene_changed.connect(_on_scene_changed)
	_update_music.call_deferred()


func _on_scene_changed() -> void:
	_battle_depth = 0
	_resume_position = 0.0
	_update_music()


func enter_battle(is_boss := false) -> void:
	_battle_depth += 1
	if is_boss:
		_stinger.play()
	if _battle_depth == 1 and stream != BATTLE_MUSIC:
		_resume_position = get_playback_position() if playing else 0.0
		_switch_to(BATTLE_MUSIC)


func exit_battle() -> void:
	if _battle_depth <= 0:
		return
	_battle_depth -= 1
	if _battle_depth == 0:
		_switch_to(_scene_music, _resume_position)
		_resume_position = 0.0


func _update_music() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return

	var next_stream: AudioStream = DEFAULT_MUSIC
	match scene.scene_file_path:
		"res://levels/level_1/basement_1.tscn":
			next_stream = BASEMENT_1_MUSIC
		"res://levels/level_1/basement_2.tscn", \
		"res://levels/level_1/basement_3.tscn", \
		"res://levels/level_1/basement_b3.tscn":
			next_stream = BASEMENT_MUSIC
		"res://levels/level_1/garden.tscn":
			next_stream = GARDEN_MUSIC

	_scene_music = next_stream
	if _battle_depth == 0:
		_switch_to(next_stream)


func _switch_to(next_stream: AudioStream, from_position := 0.0) -> void:
	if stream == next_stream and playing:
		return
	stream = next_stream
	play(from_position)
