@tool
extends "res://levels/level_1/castle_f2_gate.gd"

## One physical doorway belongs to both adjacent Castle F2 encounters.
## The preceding room keeps its exit locked until clear; the next room can
## relock the same bars only after Foxy enters its trigger.
@export var preceding_room: NodePath
@export var following_room: NodePath


func _ready() -> void:
	if not Engine.is_editor_hint():
		var prior := get_node_or_null(preceding_room) as BasementRoom
		start_open = prior != null and GameManager.is_door_unlocked(prior.clear_flag)
	super._ready()
	if not Engine.is_editor_hint():
		call_deferred("_sync_from_rooms", false)


func open(animated := true) -> void:
	_sync_from_rooms(animated)


func close(animated := true) -> void:
	_sync_from_rooms(animated)


func _sync_from_rooms(animated: bool) -> void:
	var prior := get_node_or_null(preceding_room) as BasementRoom
	var next := get_node_or_null(following_room) as BasementRoom
	if prior == null or next == null:
		return
	var prior_cleared := prior.is_cleared or GameManager.is_door_unlocked(prior.clear_flag)
	var next_active := next._locked_in and not next.is_cleared
	if prior_cleared and not next_active:
		super.open(animated)
	else:
		super.close(animated)
