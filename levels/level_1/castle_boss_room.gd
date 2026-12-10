extends "res://levels/objects/room/basement_room.gd"

## The authored Castle boss keeps its own story and chest. Its chamber opens
## only after both the native finite waves and that existing boss are defeated.
@export var boss: EnemyCharacter
var _waves_finished := false
var _boss_body_layer := 0
var _boss_process_mode := Node.PROCESS_MODE_INHERIT
var _boss_hurt_area: Area3D
var _boss_hurt_layer := 0
var _boss_hurt_monitoring := true
var _boss_detector: Area3D
var _boss_detector_monitoring := true

func _ready() -> void:
	if is_instance_valid(boss):
		_boss_body_layer = boss.collision_layer
		_boss_process_mode = boss.process_mode
		_boss_hurt_area = boss.get_node_or_null("Direction/HurtArea3D") as Area3D
		_boss_detector = boss.get_node_or_null("Direction/DetectPlayerArea3D") as Area3D
		if is_instance_valid(_boss_hurt_area):
			_boss_hurt_layer = _boss_hurt_area.collision_layer
			_boss_hurt_monitoring = _boss_hurt_area.monitoring
		if is_instance_valid(_boss_detector):
			_boss_detector_monitoring = _boss_detector.monitoring
		boss.defeated.connect(_on_boss_defeated)
		_set_boss_available(false)
	if wave_spawner != null:
		wave_spawner.wave_changed.connect(_on_wave_changed)
	super._ready()
	if is_instance_valid(boss):
		call_deferred("_set_boss_available", false)

func _on_wave_changed(current: int, total: int) -> void:
	if current >= total:
		_set_boss_available(true)

func _set_boss_available(available: bool) -> void:
	if not is_instance_valid(boss):
		return
	boss.visible = available
	boss.process_mode = _boss_process_mode if available else Node.PROCESS_MODE_DISABLED
	boss.collision_layer = _boss_body_layer if available else 0
	if is_instance_valid(_boss_hurt_area):
		_boss_hurt_area.collision_layer = _boss_hurt_layer if available else 0
		_boss_hurt_area.monitoring = _boss_hurt_monitoring and available
	if is_instance_valid(_boss_detector):
		_boss_detector.monitoring = _boss_detector_monitoring and available
	var intro_trigger := boss.get_node_or_null("NecromancerIntroTrigger") as Area3D
	if is_instance_valid(intro_trigger):
		intro_trigger.monitoring = available

func _on_waves_completed() -> void:
	_waves_finished = true
	if not is_instance_valid(boss) or boss.health <= 0.0:
		super._on_waves_completed()

func _on_boss_defeated() -> void:
	if _waves_finished:
		super._on_waves_completed()
