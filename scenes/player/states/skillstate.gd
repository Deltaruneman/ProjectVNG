class_name PlayerSkillState
extends PlayerState
const BattleFX := preload("res://scenes/player/battle_vfx.gd")
const ORB_SCENE := preload("res://scenes/objects/elemental_orb.tscn")
const SKILL_ANIMATION_SPEED_SCALE := 1.2
@export var skill_scene: PackedScene
@export var cast_time := 0.3
@export var spawn_height := 0.8
@export var spawn_forward := 0.5

var active: Node3D = null
var _time := 0.0
var _cast_duration := 0.0
var _cast_blade_suppressed := false
var _previous_animation_speed_scale := 1.0
var _animation_speed_overridden := false


func can_throw() -> bool:
	return skill_scene != null and not is_instance_valid(active)


func _play_one_shot(animation: String) -> void:
	obj.change_animation(animation)
	var animation_speed_scale := SKILL_ANIMATION_SPEED_SCALE
	if obj.anim_player != null:
		_previous_animation_speed_scale = obj.anim_player.speed_scale
		animation_speed_scale *= _previous_animation_speed_scale
		obj.anim_player.speed_scale = animation_speed_scale
		_animation_speed_overridden = true
	var animation_name := "%s_%s" % [animation, obj.direction]
	if obj.anim_player.has_animation(animation_name):
		_cast_duration = maxf(cast_time, obj.anim_player.get_animation(animation_name).length / maxf(animation_speed_scale, 0.01))
	else:
		_cast_duration = cast_time


func _enter() -> void:
	_time = 0.0
	_cast_blade_suppressed = false
	_cast_duration = cast_time
	obj.stop_horizontal()
	obj.face_movement(obj.get_skill_aim_direction())
	var weapon_throw_requested: bool = obj.weapon_throw_requested
	obj.weapon_throw_requested = false
	var selected_skill_id: String = "" if weapon_throw_requested else obj.get_selected_active_skill_id()
	if obj.stamina < Player.STAMINA_SKILL_COST or obj.get_active_skill_cooldown_for_id(selected_skill_id) > 0.0:
		obj.clear_skill_cast_aim()
		change_state(fsm.states.idle)
		return
	if weapon_throw_requested and GameManager.weapon_form == "" and obj.selected_active_slot == 1:
		var weapon_id: String = GameManager.inventory.id_for_slot("main")
		if weapon_id == "":
			obj.clear_skill_cast_aim()
			change_state(fsm.states.idle)
			return
		var thrown := preload("res://scenes/player/thrown_weapon.gd").new()
		thrown.thrower = obj
		thrown.definition = weapon_id
		var equipped_sprite := obj.get_node("Direction/Blade/Sprite3D") as Sprite3D
		thrown.visual_texture = equipped_sprite.texture
		thrown.visual_pixel_size = equipped_sprite.pixel_size
		thrown.visual_scale = equipped_sprite.global_basis.get_scale()
		thrown.item_uid = str(GameManager.inventory.equipped.main)
		var rolled_damage: float = obj.roll_weapon_damage(obj.attack_damage)
		thrown.is_critical = rolled_damage > obj.attack_damage
		thrown.damage = rolled_damage
		thrown.origin = obj.global_position + Vector3.UP * spawn_height
		thrown.target = thrown.origin + obj.get_skill_aim_direction() * thrown.MAX_DISTANCE
		thrown.duration = thrown.MAX_DISTANCE / thrown.FLIGHT_SPEED
		var point: Vector3 = obj.global_position # Safe recovery if saved before the throw lands.
		GameManager.flags["thrown_main_weapon"] = {"flight_version": 2, "uid": thrown.item_uid, "stage": obj.get_tree().current_scene.scene_file_path, "position": [point.x, point.y, point.z]}
		GameManager.inventory.equipped.main = ""
		GameManager.notify_inventory_changed()
		obj.get_parent().add_child(thrown)
		thrown.global_position = thrown.origin
		BattleFX.play_skill_sound(obj, "weapon_throw")
		obj.try_spend_stamina(Player.STAMINA_SKILL_COST)
		obj.start_active_skill_cooldown(selected_skill_id)
		obj.clear_skill_cast_aim()
		_play_one_shot("throw")
		return
	obj.begin_offhand_cast()
	var cast_aim: Vector3 = obj.get_skill_aim_direction()
	if obj.cast_active_skill(selected_skill_id):
		obj.try_spend_stamina(Player.STAMINA_SKILL_COST)
		obj.clear_skill_cast_aim()
		obj.suppress_blade(true)
		_cast_blade_suppressed = true
		if not obj.consume_active_skill_cooldown_reset(selected_skill_id):
			obj.start_active_skill_cooldown(selected_skill_id)
		BattleFX.play_skill_sound(obj, selected_skill_id)
		if selected_skill_id in ["active_wind_3", "active_ice_2"]:
			BattleFX.emberline_slash(obj, obj.skill_effect_position(cast_aim, 1.2, 0.8), GameManager.weapon_form, cast_aim, 1.0)
		_play_one_shot("attack")
		return
	if not can_throw():
		obj.clear_skill_cast_aim()
		return

	obj.try_spend_stamina(Player.STAMINA_SKILL_COST)
	obj.start_active_skill_cooldown(selected_skill_id)
	var flat_dir: Vector3 = obj.get_skill_aim_direction()
	var spawn_position: Vector3 = obj.global_position + Vector3.UP * spawn_height + flat_dir * spawn_forward
	var hand_position: Vector3 = obj.global_position + Vector3.UP * spawn_height
	if not obj.attack_path_clear(hand_position, spawn_position):
		spawn_position = hand_position
	var dir: Vector3 = obj.get_projectile_aim_direction(spawn_position)
	_play_one_shot("throw")
	var elemental_form: String = GameManager.weapon_form if obj.selected_active_slot == 1 else ""
	BattleFX.play_skill_sound(obj, selected_skill_id if selected_skill_id != "" else "orb_white")
	if elemental_form == "wind":
		BattleFX.slash(obj, obj.global_position + Vector3.UP * 0.85 + flat_dir * 0.55, elemental_form, flat_dir, 0.34)
		BattleFX.emberline_slash(obj, obj.global_position + Vector3.UP * 0.85 + flat_dir * 0.55, elemental_form, flat_dir, 0.7)

	active = skill_scene.instantiate() if elemental_form == "wind" else ORB_SCENE.instantiate()
	if elemental_form != "wind":
		active.set("elemental_form", elemental_form)
	var upgraded := GameManager.is_skill_upgraded(selected_skill_id)
	if upgraded:
		active.set("max_distance", 9.0)
		if elemental_form == "wind":
			active.set("return_speed", float(active.get("return_speed")) * 1.35)
	if elemental_form == "wind" and int(GameManager.skill_allocations.get("evo_wind_return", 0)) > 0:
		active.set("max_distance", float(active.get("max_distance")) * 1.25)
		active.set("return_speed", float(active.get("return_speed")) * 1.2)
	obj.get_parent().add_child(active)
	var hit_area := active.get_node_or_null("HitArea3D") as HitArea3D
	if hit_area != null:
		hit_area.damage = obj.scaled_skill_damage(obj.skill_attack_power() + obj.projectile_bonus(elemental_form)) * (1.5 if upgraded else 1.0)
		hit_area.hitted.connect(obj._on_skill_hit.bind(elemental_form))
	active.global_position = spawn_position
	active.setup(obj, dir)
	if upgraded:
		BattleFX.upgrade_cast(obj, spawn_position, elemental_form, dir)
	obj.clear_skill_cast_aim()


func _update(delta: float) -> void:
	# Dash exits the cast animation through this state's normal cleanup. The active
	# skill cooldown was already started in _enter() and intentionally remains spent.
	if control_dash():
		return
	_time += delta
	if _time >= _cast_duration:
		change_state(fsm.states.idle)


func _exit() -> void:
	obj.end_offhand_cast()
	_restore_animation_speed()
	_release_cast_blade()


func _finish() -> void:
	if is_instance_valid(obj):
		obj.end_offhand_cast()
	_restore_animation_speed()
	_release_cast_blade()
	queue_free()


func _restore_animation_speed() -> void:
	if not _animation_speed_overridden:
		return
	if is_instance_valid(obj) and is_instance_valid(obj.anim_player):
		obj.anim_player.speed_scale = _previous_animation_speed_scale
	_animation_speed_overridden = false


func _release_cast_blade() -> void:
	if not _cast_blade_suppressed:
		return
	if is_instance_valid(obj) and obj.has_method("suppress_blade"):
		obj.suppress_blade(false)
	_cast_blade_suppressed = false
