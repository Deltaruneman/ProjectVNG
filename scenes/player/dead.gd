extends PlayerState

var _death_charm_uid := ""


func _enter() -> void:
	_death_charm_uid = str(GameManager.inventory.equipped.get("charm", "")) if GameManager.inventory.id_for_slot("charm") == "brimstone_rune" else ""
	obj.change_animation("dead")
	obj.stop_move()
	obj.movement_enabled = false
	timer = 2.0
	var death_animation := "dead_%s" % obj.direction
	if obj.anim_player.has_animation(death_animation):
		timer = maxf(timer, obj.anim_player.get_animation(death_animation).length)


func _update(delta: float) -> void:
	if update_timer(delta):
		if GameManager.try_revive_brimstone(obj as Player, _death_charm_uid):
			_death_charm_uid = ""
			return
		if obj.get_tree().current_scene is Stage:
			obj.died.emit()
		else:
			obj.get_tree().reload_current_scene()
func take_damage(_damage: float = 1.0) -> void:
	pass
