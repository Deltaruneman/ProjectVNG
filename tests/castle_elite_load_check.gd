extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	for kind in ["grandwarrior","grandmage","solar","lunar"]:
		var packed=load("res://scenes/enemies/evolved/castle_"+kind+".tscn")
		if packed==null:quit(1);return
		var actor=packed.instantiate()
		print("LOADED ",kind," ",actor.max_health," ",actor.archetype)
		actor.free()
	quit(0)
