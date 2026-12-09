extends "res://tests/enemy_tactics_check.gd"
func _ready() -> void:
	if not "BossN199" in OS.get_user_data_dir(): get_tree().quit(3); return
	run_tactics.call_deferred()
