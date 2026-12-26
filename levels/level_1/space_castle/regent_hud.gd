extends "res://ui/boss_health_hud.gd"
## The second reserve stays visible while Astral spends the first.
var reserve: TextureProgressBar
var reserve_drain: HEALTH_BAR_DRAIN
var first_max: float


func _ready() -> void:
	first_max = get_parent().max_health
	super._ready()
	bar.material.set_shader_parameter("boss_tint", Color("49e6ff"))
	reserve = bar.duplicate() as TextureProgressBar
	reserve.name = "PhaseTwo"
	reserve.material = bar.material.duplicate()
	reserve.material.set_shader_parameter("boss_tint", Color("ff376c"))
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


func sync_health(current: float, maximum: float, animate := true) -> void:
	var second: bool = actor.phase == 2
	super.sync_health(0.0 if second else current, first_max, animate)
	if reserve_drain:
		reserve_drain.sync(current if second else actor.phase_two_hp, actor.phase_two_hp, animate)


func refresh() -> void:
	super.refresh()
	if not reserve or not is_instance_valid(actor):
		return
	var shown: bool = actor.active and not actor._hero.is_talking and not GameManager.is_changing()
	for control in [bar,reserve,title]:
		control.visible = shown
	bar.modulate.a = 1.0 if actor.phase == 1 else 0.45
	reserve.modulate.a = 0.5 if actor.phase == 1 else 1.0
	title.text = "ASTRAL REGENT · CHÚA TỂ HƯ KHÔNG" if actor.phase == 1 else "ASTRAL REGENT · KẺ NUỐT SAO"
	if actor.active and actor.health == 0:
		title.text = "ASTRAL REGENT · THỨC TỈNH"
