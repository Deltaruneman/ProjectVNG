extends Stage
## The portal sequence is a single visit. Normal tower clears and checkpoints stay intact.
const DAIS := preload("dais.gd")
const HUD := preload("battle_ui.gd")
const AUTHOR := preload("author.tscn")
const SPACE := preload("../space_castle/space_art.gd")
const G := preload("../orbit_art/gravity_vfx.gd")
const BattleFX := preload("res://scenes/player/battle_vfx.gd")
const FX := preload("res://scenes/enemies/spell_fx.gd")
const GARDEN := "res://levels/level_1/garden.tscn"
const NAMES := ["Đài Giao Ước", "Basement", "Tower of Time", "Tower of Space", "Tower of Gravity"]
const MOBS := [
	preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn"),
	preload("res://scenes/enemies/skeleton/skeleton_mage.tscn"),
	preload("res://scenes/enemies/evolved/castle_grandwarrior.tscn"),
	preload("res://scenes/enemies/evolved/castle_grandmage.tscn"),
	preload("../space_castle/manta.tscn"),
	preload("../orbit_art/gravity_mob.tscn")
]
# Positive indexes after 5 are the three separate Gravity variants.
const TRIALS := [[],[[0,0,1]],[[2,3]],[[4,4]],[[5,6],[7]]]
const JEWELS := [
	preload("res://assets/ui/divine_powers/core_of_cronos.png"),
	preload("res://assets/ui/divine_powers/portal_of_astral.png"),
	preload("res://assets/ui/divine_powers/core_of_orbit.png"),
	preload("../basement_expansion/void_combat.png")
]
enum Mode { INTRO, DUEL, CHANGE, TRANSIT, WAVE, FINISH }
var mode := Mode.INTRO
var dais := DAIS.new()
var hud := HUD.new()
var boss
var room_index := 0
var wave := 0
var mobs: Array[EnemyCharacter] = []
var _music := false
var _held := 0.0
var _lift := false
var _base := Vector3.ZERO
var _started := false
var _changing_page := 0


func _ready() -> void:
	add_child(dais)
	add_child(hud)
	super._ready()
	dais.build($GameplayBackdrop)
	$MentorGuide.hide()
	$MentorGuide.set_process(false)
	$AreaNameHUD.hide()
	camera_rig.target = $Focus
	camera_rig.snap_to_target()
	_fit()
	get_viewport().size_changed.connect(_fit)
	boss = AUTHOR.instantiate()
	boss.position = Vector3(0,1,-2.2)
	boss.page_closed.connect(_close_page)
	add_child(boss)


func _fit() -> void:
	var s := get_viewport().get_visible_rect().size
	camera_rig.camera.fov = clampf(44.0*maxf(1.0,s.y/s.x*1.28),44.0,78.0)


func _process(_delta: float) -> void:
	var center := DAIS.center(room_index)
	$Focus.position = center + (player.position-center).slide(Vector3.UP)*0.37


func _physics_process(delta: float) -> void:
	if GameManager.is_changing() or GameManager.current_stage != self or player.health <= 0: return
	if _held > 0:
		_held = maxf(0.0,_held-delta)
		if _lift:
			var t := 1.0 - _held/0.78
			player.position = _base + Vector3.UP * 3.55 * (1.0-pow(absf(t*2-1),3))
		if _held <= 0:
			player.position = _base
			player.set_physics_process(true)
			player.finish_talk()
			if _lift:
				G.slam(self,_base,6.5,G.PULL_COLOR,0.65)
				BattleFX.camera_impulse(player,0.115,0.22)
				player.get_node("Direction/HurtArea3D").take_damage(Vector3.BACK,3.5,boss)
		return
	if player.time_core.active or player.orbit_core.active or player._ultimate_cinematic_running: return
	if not _started and player.can_interact():
		_started = true
		if not GameManager.flags.get("story_book_betrayal",false) or GameManager.flags.get("scribe_defeated",false):
			GameManager.change_stage(GARDEN,"garden_start")
			return
		BackgroundMusic.enter_battle(true)
		_music = true
		_transform(1)
	elif _changing_page > 0 and player.can_interact():
		var page := _changing_page
		_changing_page = 0
		match page:
			1: _transform(2)
			2: _travel(1)
			3: _finish()
	elif mode == Mode.WAVE:
		for mob in mobs:
			if is_instance_valid(mob) and mob.is_inside_tree(): return
		if not player.can_interact(): return
		if wave + 1 < TRIALS[room_index].size():
			wave += 1
			_spawn()
		else:
			_travel((room_index + 1) % 5)


func bind_player(lift: bool) -> void:
	if _held > 0 or player.health <= 0 or player.is_talking or player.time_core.active or player._ultimate_cinematic_running: return
	_held = 0.78 if lift else 0.48
	_lift = lift
	_base = player.position
	player.start_talk()
	player.set_physics_process(false)
	if not lift:
		FX.play(self,FX.CLOCK,_base + Vector3.UP,4.2,G.GOLD_COLOR,0.51)


func _close_page(number: int) -> void:
	_changing_page = number
	hud.hint("")
	mode = Mode.CHANGE


func _transform(number: int) -> void:
	mode = Mode.CHANGE
	player.start_talk()
	var duration := 2.6 if number != 3 else 3.6
	match number:
		1: hud.card("I   ·   Người viết giao ước","Cổ Thư   —   Cậu còn nhớ bài học đầu tiên chứ?",duration)
		2: hud.card("II   ·   Lưỡi bút phán quyết","Cổ Thư   —   Vậy tôi sẽ viết lại con đường của cậu.",duration)
		3:
			hud.card("III   ·   Ngũ Thể","Bốn thần lực. Một linh hồn giữ chúng.",duration)
			dais.ascend()
			_absorb()
	var at := Vector3(0,1,-1.4 if number == 3 else -2.2)
	if at.distance_to(player.position) < 3: at.z = 2.6
	boss.position = at
	boss.show()
	if number > 1: boss.ascend(number)
	G.vortex(self,at,8.0,Color("cf69ff"),duration)
	await get_tree().create_timer(duration*0.56,false).timeout
	if not _live(): return
	boss.show_form(number)
	G.burst(self,at + Vector3.UP*1.8,8.0,Color("ffcf63"))
	BattleFX.camera_impulse(boss,0.085,0.24)
	await get_tree().create_timer(duration*0.44,false).timeout
	if not _live(): return
	player.finish_talk()
	mode = Mode.DUEL
	boss.start_phase()


func _absorb() -> void:
	for i in 4:
		var sigil := Sprite3D.new()
		sigil.texture = JEWELS[i]
		if i == 3:
			sigil.region_enabled = true
			sigil.region_rect = Rect2(850,836,398,376)
		sigil.pixel_size = 2.65 / (398.0 if i == 3 else float(sigil.texture.get_width()))
		sigil.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sigil.shaded = false
		add_child(sigil)
		var start := Vector3(0,3,-6.4).rotated(Vector3.UP,i*PI/2)
		sigil.position = start
		var tw := sigil.create_tween()
		tw.tween_method(_spiral.bind(sigil,start),0.0,1.0,1.95)
		tw.tween_callback(sigil.queue_free)


func _spiral(t: float, sigil: Sprite3D, origin: Vector3) -> void:
	var p := origin.rotated(Vector3.UP,t*TAU)
	sigil.position = p.lerp(boss.position+Vector3.UP*2.4,t*t)
	sigil.scale = Vector3.ONE*(1.0-0.94*pow(t,4))


func _travel(destination: int) -> void:
	mode = Mode.TRANSIT
	hud.hint("")
	player.start_talk()
	player.set_physics_process(false)
	var start := player.position
	var origin := DAIS.center(room_index)
	var point := Vector3(clampf(start.x+2.5,origin.x-7.3,origin.x+7.3),1,clampf(start.z-3.5,-7.3,6.0))
	var ring := SPACE.portal(self,point,true,4.8,true)
	G.vortex(self,point,6.0,G.PULL_COLOR,1.15)
	var tw := create_tween()
	tw.tween_method(_throw_hero.bind(start,point),0.0,1.0,0.88)
	tw.parallel().tween_property(hud,"warp",1.0,0.45).set_delay(0.43)
	await tw.finished
	if not _live(): return
	ring.queue_free()
	boss.hide()
	room_index = destination
	wave = 0
	var center := DAIS.center(room_index)
	player.position = center + Vector3(0,0.13,4.2)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	$Focus.position = center
	camera_rig.snap_to_target()
	dais.sky.set_shader_parameter("dust",DAIS.COLORS[room_index])
	G.burst(self,player.position,6.0,G.PUSH_COLOR)
	create_tween().tween_property(hud,"warp",0.0,0.43)
	if room_index > 0:
		hud.card(NAMES[room_index],"Trang ký ức   ·   %d / 4" % room_index,1.36)
	await get_tree().create_timer(1.43 if room_index != 0 else 0.58,false).timeout
	if not _live(): return
	player.set_physics_process(true)
	if room_index == 0:
		_transform(3)
	else:
		player.finish_talk()
		_spawn()


func _throw_hero(t: float, start: Vector3, end: Vector3) -> void:
	player.position = start.lerp(end,t*t) + Vector3.UP * (3.0*sin(t*PI))


func _spawn() -> void:
	mode = Mode.WAVE
	mobs.clear()
	var lineup: Array = TRIALS[room_index][wave]
	var center := DAIS.center(room_index)
	var origin := Vector2(center.x,center.z)
	for i in lineup.size():
		var kind: int = lineup[i]
		var mob := MOBS[mini(kind,5)].instantiate() as EnemyCharacter
		mob.position = center + Vector3((i-(lineup.size()-1)*0.5)*4,0.12,-3)
		if kind >= 4:
			mob.set("territory",Rect2(origin-Vector2.ONE*10,Vector2.ONE*20))
			mob.set("blink_a",center+Vector3(-5,0,-4+i*5))
			mob.set("blink_b",center+Vector3(5,0,-4+i*5))
			mob.set("cast_offset",i*0.55)
		if kind >= 5:
			mob.set("deck_y",1.0)
			mob.set("kind",kind-5)
		mob.exp_point_drop = 0
		mob.gold_drop = 0
		add_child(mob)
		mob.found_player = player
		mobs.append(mob)
		G.spawn_flash(self,mob.position,DAIS.COLORS[room_index])
	hud.hint("%s   ·   Đợt %d / %d" % [NAMES[room_index], wave+1, TRIALS[room_index].size()])


func _finish() -> void:
	mode = Mode.FINISH
	player.start_talk()
	boss.show_form(1)
	hud.card("CỔ THƯ","Tôi đã hứa đưa họ về. Cả cậu nữa.",2.8)
	await get_tree().create_timer(2.85,false).timeout
	if not _live(): return
	hud.card("THE UNKNOWN","Vậy lần này, để tôi mở sách.",2.8)
	var fade := create_tween()
	fade.tween_property(boss.sprite,"modulate:a",0.0,2.25)
	G.burst(self,boss.position + Vector3.UP,5.0,G.GOLD_COLOR)
	await get_tree().create_timer(2.86,false).timeout
	if not _live(): return
	GameManager.unlock_door("scribe_defeated")
	player.finish_talk()
	GameManager.change_stage(GARDEN,"garden_start")


func _live() -> bool:
	return is_inside_tree() and not GameManager.is_changing() and player.health > 0


func _exit_tree() -> void:
	if _music: BackgroundMusic.exit_battle()
