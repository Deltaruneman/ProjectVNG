extends Node3D
## Small, one-time B1 side-room conversations. Reward operations use existing manager APIs.
const FOXY_FRAME_SIZE := 64.0
const FOXY_PIXEL_SIZE := 0.0625

@export_file("*.dtl") var dialogue_timeline := ""
@export_file("*.dtl") var repeat_timeline := ""
@export var reward_flag := ""
@export var reward_experience := 0
@export var reward_item := ""
@export var npc_name := "Traveler"
@export var body_color := Color(0.42, 0.58, 0.78, 1)
@export var npc_texture: Texture2D
## Optional animated sheet: npc_texture is a horizontal strip of `sheet_hframes` frames.
## Frames [0, idle_frames) loop at rest; [cheer_from, cheer_to] play once after the reward is given.
@export var sheet_hframes := 1
@export var idle_frames := 2
@export var cheer_from := 2
@export var cheer_to := 7
## Multiplies the sprite size (1.0 = old size).
@export var sprite_scale := 1.0

const IDLE_FPS := 2.0
const CHEER_FPS := 6.0

var _anim_time := 0.0
var _cheer_time := -1.0

var _talking := false

func _ready() -> void:
	$InteractiveArea3D.interacted.connect(_talk)
	if npc_texture != null:
		$Sprite3D.texture = npc_texture
		$Sprite3D.hframes = maxi(sheet_hframes, 1)
		set_process(sheet_hframes > 1)
		$Sprite3D.pixel_size = FOXY_PIXEL_SIZE * FOXY_FRAME_SIZE / float(npc_texture.get_height()) * sprite_scale
		$Sprite3D.show()
		$Body.hide()
		$Head.hide()
		$Name.position.y = npc_texture.get_height() * $Sprite3D.pixel_size + 0.2
	else:
		$Body.material_override.albedo_color = body_color
		$Name.position.y = 2.25
	$Name.text = npc_name
	if sheet_hframes <= 1:
		set_process(false)

func _process(delta: float) -> void:
	if _cheer_time >= 0.0:
		_cheer_time += delta
		var cheer_frame := cheer_from + int(_cheer_time * CHEER_FPS)
		if cheer_frame <= cheer_to:
			$Sprite3D.frame = cheer_frame
			return
		_cheer_time = -1.0
		_anim_time = 0.0
	_anim_time += delta
	$Sprite3D.frame = int(_anim_time * IDLE_FPS) % maxi(idle_frames, 1)

func _cheer() -> void:
	if sheet_hframes > 1:
		_cheer_time = 0.0

func _talk() -> void:
	if _talking or GameManager.is_changing() or Dialogic.current_timeline != null:
		return
	var stage := get_tree().current_scene as Stage
	if stage == null or not is_instance_valid(stage.player) or not stage.player.can_interact():
		return
	_talking = true
	var has_reward := bool(GameManager.flags.get(reward_flag, false))
	await Conversation.play(repeat_timeline if has_reward else dialogue_timeline, stage.player)
	if not has_reward and is_inside_tree() and GameManager.current_stage == stage \
			and is_instance_valid(stage.player) and stage.player.health > 0 \
			and not GameManager.flags.get(reward_flag, false):
		GameManager.flags[reward_flag] = true
		GameManager.save_game()
		if reward_experience > 0:
			GameManager.award_experience(GameManager.PROGRESSION.EXP_PER_POINT * reward_experience, reward_flag)
		if not reward_item.is_empty() and not GameManager.grant_item(reward_item).is_empty():
			GameManager.present_item_receipt(reward_item, 1, global_position)
			_cheer()
	_talking = false
