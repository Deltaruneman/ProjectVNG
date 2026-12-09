extends AudioStreamPlayer

const DEFAULT_MUSIC = preload("res://assets/music/keys_to_the_keep.mp3")
const BASEMENT_MUSIC = preload("res://assets/music/Through_the_Gilded_Vaults.mp3")
const GARDEN_MUSIC = preload("res://assets/music/Porch_Swing_Morning.mp3")


func _ready() -> void:
	get_tree().scene_changed.connect(_update_music)
	_update_music.call_deferred()


func _update_music() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return

	var next_stream: AudioStream = DEFAULT_MUSIC
	match scene.scene_file_path:
		"res://levels/level_1/basement_1.tscn", \
		"res://levels/level_1/basement_2.tscn", \
		"res://levels/level_1/basement_3.tscn", \
		"res://levels/level_1/basement_b3.tscn":
			next_stream = BASEMENT_MUSIC
		"res://levels/level_1/garden.tscn":
			next_stream = GARDEN_MUSIC

	if stream != next_stream:
		stream = next_stream
		play()
