extends "res://ui/boss_health_hud.gd"
## Dual-phase health bar for Orbit, mirroring Astral Regent's two-bar layout.

var reserve: TextureProgressBar
var reserve_drain: HEALTH_BAR_DRAIN
var first_max: float


func _ready() -> void:
	first_max = get_parent().max_health
	super._ready()
	bar.material.set_shader_parameter("boss_tint", Color("54dbfa"))
	reserve = bar.duplicate() as TextureProgressBar
	reserve.name = "PhaseTwo"
	reserve.material = bar.material.duplicate()
	reserve.material.set_shader_parameter("boss_tint", Color("d84dff"))
	add_child(reserve)
	reserve_drain = HEALTH_BAR_DRAIN.attach(reserve)
	_layout()
	refresh()


func _layout() -> void:
	super._layout()
	if reserve:
		reserve.position = bar.position + Vector2.DOWN * 12
		reserve.size = bar.size
		title.position.y = bar.position.y + 24


func sync_health(current: float, _maximum: float, animate := true) -> void:
	var second: bool = actor.phase == 2
	super.sync_health(0.0 if second else current, first_max, animate)
	if reserve_drain:
		reserve_drain.sync(current if second else actor.phase_two_hp, actor.phase_two_hp, animate)


func refresh() -> void:
	super.refresh()
	if not reserve or not is_instance_valid(actor):
		return
	var hero_talking: bool = is_instance_valid(actor._hero) and actor._hero.is_talking
	var shown: bool = actor.active and not hero_talking and not GameManager.is_changing()
	for control in [bar, reserve, title]:
		control.visible = shown
	bar.modulate.a = 1.0 if actor.phase == 1 else 0.45
	reserve.modulate.a = 0.5 if actor.phase == 1 else 1.0
	title.text = "ORBIT · NGƯỜI GIỮ TRỌNG LỰC" if actor.phase == 1 else "ORBIT · TÂM ĐIỂM HỐ ĐEN"
	if actor.active and actor.health <= 0.0 and actor.phase == 1:
		title.text = "ORBIT · THỨC TỈNH HỐ ĐEN"
