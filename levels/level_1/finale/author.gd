extends EnemyCharacter
## Each page has its own health pool. A large hit cannot skip the exile.
signal page_closed(number: int)
const ART := [preload("scribe.png"), preload("quill.png"), preload("pantheon.png")]
const ASCENT := preload("ascension.png")
const STRIKES := preload("strikes.gd")
const G := preload("../orbit_art/gravity_vfx.gd")
const HP := [165.0, 205.0, 260.0]
const WIDTH := [3.8, 4.9, 6.3]
const SETS := [
	["ink","clock","portal","orbit","ink","portal"],
	["cut","portal","cross","orbit","ink","cut","clock"],
	["eclipse","clock","judgment","orbit","cross","portal","ink"]
]
const CAST := {
	"ink":[0.68,"Mực sao  ·  Lách giữa các tia"],
	"clock":[1.35,"Core of Cronos  ·  Rời đồng hồ trước khi thời gian ngừng"],
	"portal":[1.05,"Portal of Astral  ·  Né cổng xanh"],
	"orbit":[1.36,"Core of Orbit  ·  Thoát vòng trọng lực"],
	"cut":[1.08,"Chém ngang trang giấy  ·  Tránh đường kiếm"],
	"cross":[1.38,"Xé giao ước  ·  Rời giao điểm"],
	"eclipse":[1.63,"Nhật thực  ·  Né đường cắt và vòng tím"],
	"judgment":[2.28,"Phán quyết  ·  Đến ngôi sao xanh"]
}
var phase := 1
var active := false
var strikes: STRIKES
var spell := ""
var turn := 0
var elapsed := 0.0
var duration := 0.0
var breathing := 0.0
var _rest := 0.0
var _pose := 0
var _fired := false
var _target: Player


func _ready() -> void:
	damage_stagger_enabled = false
	status_effects_immune = true
	invincible = true
	super._ready()
	_target = get_parent().player
	strikes = STRIKES.new()
	add_child(strikes)
	show_form(1)
	seal()


func _setup_boss_presentation() -> void:
	var hud := preload("res://ui/boss_health_hud.gd").new()
	hud.name = "BossHUD"
	add_child(hud)
	# Reserve the second line for the spell telegraph on this stage only.
	hud.offset.y = -34
	var align := func():
		var w := get_viewport().get_visible_rect().size.x
		hud.bar.size.x = minf(w*0.39,245.0)
		hud.bar.position.x = (w-hud.bar.size.x)*0.5
		hud.title.position.y = 56
	get_viewport().size_changed.connect(align)
	align.call()


func ascend(number: int) -> void:
	phase = number
	breathing = 0
	sprite.frame = 0
	sprite.texture = ASCENT
	sprite.hframes = 2
	sprite.vframes = 2
	sprite.pixel_size = WIDTH[number-1] * 2.0 / ASCENT.get_width()
	sprite.frame = (number-2)*2


func show_form(number: int) -> void:
	phase = number
	sprite.texture = ART[phase-1]
	sprite.hframes = 4
	sprite.vframes = 3
	sprite.pixel_size = WIDTH[phase-1] / 362.0
	sprite.shaded = false
	sprite.position.y = WIDTH[phase-1] * 0.47
	sprite.modulate = Color.WHITE
	sprite.frame = 0
	show()


func start_phase() -> void:
	max_health = HP[phase-1]
	health = max_health
	_feedback_health = health
	turn = 0
	spell = ""
	_rest = 0.83
	active = true
	invincible = false
	found_player = _target
	remove_meta("boss_intro_pending")
	$Direction/HurtArea3D.set_deferred("collision_layer",16)
	$CollisionShape3D.set_deferred("disabled",false)


func seal() -> void:
	active = false
	invincible = true
	set_meta("boss_intro_pending",true)
	$Direction/HurtArea3D.set_deferred("collision_layer",0)
	$CollisionShape3D.set_deferred("disabled",true)
	strikes.reset()
	get_parent().hud.eclipse = 0.0
	spell = ""


func _physics_process(delta: float) -> void:
	if not visible: return
	breathing += delta
	sprite.position.y = WIDTH[phase-1]*0.47 + 0.1*sin(breathing*3.8)
	if sprite.texture == ASCENT:
		sprite.frame = (phase-2)*2 + int(breathing > (0.75 if phase == 2 else 1.06))
		return
	if not active:
		sprite.frame = [0,1,2,3,2,1][int(breathing*8)%6]
		return
	if _target.health <= 0.0 or GameManager.is_changing():
		seal()
		return
	if _target.time_core.active or is_skill_frozen() or _skill_stun_running: return
	if spell.is_empty():
		_rest -= delta
		sprite.frame = [0,1,2,3,2,1][int(breathing*7)%6]
		sprite.flip_h = _target.global_position.x > global_position.x
		var direction := (_target.global_position-global_position).slide(Vector3.UP)
		if direction.length() > 4.3:
			global_position += direction.normalized() * 2.0 * delta
		strikes.tick(delta,0)
		if _rest <= 0.0:
			var moves: Array = SETS[phase-1]
			begin_spell(moves[turn % moves.size()])
		return
	elapsed += delta
	var progress := minf(1.0,elapsed/duration)
	strikes.tick(delta,progress)
	if spell == "eclipse":
		get_parent().hud.eclipse = smoothstep(0.0,0.28,progress) * (1.0-smoothstep(0.8,1.0,progress))
	# Hold anticipation, hit on the release frame and finish the follow-through.
	if not _fired:
		var release_frame := 2 if phase == 2 and _pose == 4 else 3
		sprite.frame = _pose + mini(release_frame-1,int(progress * release_frame))
		if progress >= 1.0:
			_fired = true
			sprite.frame = _pose + release_frame
			strikes.fire(phase == 3)
	elif elapsed >= duration + 0.33:
		spell = ""
		_rest = 0.40 if phase == 3 else 0.68
		get_parent().hud.hint("")
	elif elapsed > duration + 0.11:
		sprite.frame = _pose + 3


func begin_spell(id: String) -> void:
	spell = id
	_fired = false
	elapsed = 0.0
	duration = CAST[id][0]
	_pose = 4 if id in ["cut","cross","ink"] else 8
	if phase == 3: _pose = 8 if id in ["eclipse","judgment","orbit"] else 4
	strikes.prepare(id,phase == 3,turn)
	turn += 1
	get_parent().hud.hint(CAST[id][1])
	BattleFX.play_skill_sound(self,"enemy_hit")


func on_orbit_lift() -> void:
	strikes.clear_cast()
	spell = ""
	_rest = 0.72
	get_parent().hud.eclipse = 0.0
	get_parent().hud.hint("")


func _on_hurt_area_3d_hurt(_direction: Vector3, damage: float) -> void:
	take_damage(damage)


func _on_feedback_health_changed(current: float, maximum: float) -> void:
	if phase < 3 and current <= 0: return
	super._on_feedback_health_changed(current,maximum)


func take_damage(damage: float) -> void:
	if not active or invincible or damage <= 0 or health <= 0: return
	super.take_damage(damage)
	if health > 0: return
	seal()
	G.slam(get_parent(),global_position,6.0,Color("ffe491"),0.7)
	page_closed.emit(phase)
