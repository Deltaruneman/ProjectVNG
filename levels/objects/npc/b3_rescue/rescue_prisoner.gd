extends Node3D

const QUEST := preload("res://scripts/b3_rescue_quest.gd")
const CAGE := preload("res://levels/objects/npc/b3_rescue/rescue_cage.gd")
const DIALOGUE := "res://dialog/timelines/b3_rescue_"

var _busy := false
var _offer_selected := false

@onready var cage: CAGE = $Cage
@onready var sprite: Sprite3D = $Prisoner
@onready var interaction: InteractiveArea3D = $Interact


func _ready() -> void:
	interaction.interacted.connect(_on_interact)
	sprite.pixel_size = 2.35 / float(sprite.texture.get_height())
	if QUEST.phase() in ["supplies", "complete"]:
		cage.restore_open()
		sprite.position = $FreedPosition.position
		_mark_freed()


func _on_interact() -> void:
	var stage := get_tree().current_scene as Stage
	if _busy or GameManager.is_changing() or stage == null or Dialogic.current_timeline != null:
		return
	var fox := stage.player
	if not is_instance_valid(fox) or not fox.can_interact():
		return
	_busy = true
	match QUEST.phase():
		"key":
			if QUEST.unlock():
				await cage.open()
				var move := create_tween()
				move.tween_property(sprite, "position", Vector3(0, 1.175, 1.38), 0.24)
				move.tween_property(sprite, "position", $FreedPosition.position, 0.32)
				await move.finished
				_mark_freed()
				if _can_continue(stage, fox):
					await _offer(stage, fox)
		"supplies":
			await _offer(stage, fox)
		"complete":
			await Conversation.play(DIALOGUE + "thanks.dtl", fox)
		_:
			QUEST.discover()
			await Conversation.play(DIALOGUE + "captive.dtl", fox)
	_busy = false


func _mark_freed() -> void:
	var standing: Vector3 = $FreedPosition.position
	interaction.position = Vector3(standing.x, 0, standing.z + 0.44)
	interaction.prompt_height = 2.55
	if is_instance_valid(interaction._prompt):
		interaction._prompt.position.y = interaction.prompt_height
	$Name.position = Vector3(standing.x, 2.55, standing.z)


func _offer(stage: Stage, fox: Player) -> void:
	_offer_selected = false
	Dialogic.signal_event.connect(_on_choice)
	await Conversation.play(DIALOGUE + "offer.dtl", fox)
	if Dialogic.signal_event.is_connected(_on_choice):
		Dialogic.signal_event.disconnect(_on_choice)
	if not _offer_selected or not _can_continue(stage, fox):
		return
	var donated := QUEST.donate()
	if donated:
		GameManager.present_item_receipt(QUEST.REWARD, 1, global_position)
	await get_tree().process_frame
	if _can_continue(stage, fox):
		await Conversation.play(DIALOGUE + ("thanks.dtl" if donated else "missing.dtl"), fox)


func _on_choice(argument: Variant) -> void:
	if argument == "b3_rescue_donate":
		_offer_selected = true


func _can_continue(stage: Stage, fox: Player) -> bool:
	return is_inside_tree() and get_tree().current_scene == stage and is_instance_valid(fox) \
		and fox.can_interact() and not GameManager.is_changing()
