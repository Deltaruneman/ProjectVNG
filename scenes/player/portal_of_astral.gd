extends Node
## Portal of Astral: opens a space rift to teleport to any checkpoint in areas already visited.

const POWERS := preload("res://scripts/divine_powers.gd")
const Art := preload("res://levels/level_1/space_castle/space_art.gd")
const FX := preload("res://scenes/enemies/spell_fx.gd")
const MENU := preload("res://ui/astral_teleport_menu.gd")
const COST := 0.0
const COOLDOWN := 5.0

var active := false
var cooldown := 0.0
var remaining := 0.0

var _hero: Player
var _menu: CanvasLayer
var _previous_mouse := Input.MOUSE_MODE_VISIBLE
var _owns_pause := false
var _teleporting := false


func _ready() -> void:
	_hero = get_parent() as Player
	process_physics_priority = 50


func unlocked() -> bool:
	return "astral" in POWERS.owned()


func available_destinations() -> Array[Dictionary]:
	return GameManager.visited_checkpoints()


func activate() -> bool:
	if _hero.orbit_core.active or _hero.orbit_core.cooldown > 0.0 or active or _teleporting or cooldown > 0.0 or _hero.time_core.active or _hero.time_core.cooldown > 0.0:
		return false
	if POWERS.equipped() != "astral" or not unlocked():
		return false
	if GameManager.is_changing() or GameManager.has_checkpoint_conflict() or GameManager.is_dialogue_active():
		return false
	if not _hero.can_interact() or _hero._ultimate_cinematic_running:
		return false
	var destinations := available_destinations()
	if destinations.is_empty():
		return false
	_hero._cancel_skill_aim()
	_previous_mouse = Input.mouse_mode
	_owns_pause = not get_tree().paused
	if _owns_pause:
		get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	active = true
	remaining = 0.0
	_menu = MENU.new()
	_menu.name = "AstralTeleportMenu"
	_menu.setup(destinations, GameManager.current_stage, GameManager.checkpoint_stage, GameManager.checkpoint_id)
	_menu.destination_selected.connect(_on_destination_selected)
	_menu.closed.connect(cancel)
	_hero.get_parent().add_child(_menu)
	return true


func teleport_to(stage_path: String, checkpoint_id: String) -> bool:
	if _teleporting or GameManager.is_changing() or GameManager.has_checkpoint_conflict():
		return false
	if POWERS.equipped() != "astral" or not unlocked():
		return false
	if _hero.time_core.active or _hero.time_core.cooldown > 0.0 or cooldown > 0.0:
		return false
	var allowed := false
	for entry in available_destinations():
		if str(entry.stage) == stage_path and str(entry.id) == checkpoint_id:
			allowed = true
			break
	if not allowed:
		return false
	_close_menu(false)
	cooldown = COOLDOWN
	_teleporting = true
	_spawn_departure_fx()
	GameManager.change_stage(stage_path, checkpoint_id, true)
	if not GameManager.is_changing():
		_teleporting = false
		return false
	return true


func _on_destination_selected(stage_path: String, checkpoint_id: String) -> void:
	teleport_to(stage_path, checkpoint_id)


func _spawn_departure_fx() -> void:
	if not is_instance_valid(_hero) or not is_instance_valid(_hero.get_parent()):
		return
	var host := Node3D.new()
	host.name = "AstralTeleportFX"
	_hero.get_parent().add_child(host)
	var center := _hero.global_position + Vector3.UP
	var ring := Art.portal(host, center, false, 2.2)
	var spin := ring.create_tween()
	spin.tween_property(ring, "scale", Vector3.ONE * 1.45, 0.25)
	FX.burst(host, center, 3.2, Color("9ef8ff"))


func _close_menu(restore_mouse: bool) -> void:
	active = false
	remaining = 0.0
	if is_instance_valid(_menu):
		_menu.queue_free()
		_menu = null
	if _owns_pause:
		_owns_pause = false
		if is_inside_tree() and not GameManager.is_changing():
			get_tree().paused = false
	if restore_mouse and not GameManager.is_changing():
		Input.mouse_mode = _previous_mouse


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	cooldown = maxf(0.0, cooldown - delta)
	if active and (not is_instance_valid(_hero) or _hero.health <= 0.0 or GameManager.is_changing()):
		cancel()


func cancel() -> void:
	if active or is_instance_valid(_menu) or _owns_pause:
		_close_menu(true)
	remaining = 0.0


func _exit_tree() -> void:
	cancel()
