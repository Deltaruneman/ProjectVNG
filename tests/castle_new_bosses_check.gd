extends SceneTree
var manager: Node
var stage: Node
var player: Node
var checks := 0
var failures := 0
func _initialize() -> void:
	run.call_deferred()
	watchdog.call_deferred()
func watchdog() -> void:
	await create_timer(180,true,false,true).timeout
	push_error("N181 timeout")
	quit(2)
func ticks(n := 2) -> void:
	for i in n:
		await physics_frame
		await process_frame
func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ",label)
func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://n181-"+label+".png")
func prepare_player(at: Vector3) -> void:
	player.fsm.change_state(player.fsm.states.idle)
	player.fsm._update(0.0)
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.invincible = false
	player.is_invulnerable = false
	player.ice_shield = 0
	player._brimstone_grace_remaining = 0
	player.set_physics_process(false)
func ready_boss(boss: Node,at: Vector3,target: Vector3) -> void:
	boss._cancel_attack()
	boss.state = &"idle"
	boss.anim_player.play("idle")
	boss.global_position = at
	boss.velocity = Vector3.ZERO
	boss.found_player = player
	boss.cooldown = 999
	boss.set_physics_process(false)
	prepare_player(target)
	stage.camera_rig.snap_to_target()
func start(boss: Node,action: String) -> void:
	boss.begin_attack(action)
	boss.cooldown = 999
	boss.set_physics_process(true)
func wait_done(boss: Node) -> void:
	for i in 250:
		if boss.state == &"idle": break
		await ticks(1)
	boss.set_physics_process(false)
func test_boss(boss: Node,at: Vector3,label: String) -> void:
	await finish_intro(boss,at)
	var target := at+Vector3(3,0,0)
	ready_boss(boss,at,target)
	await ticks(5)
	check(boss.max_health == 180 and boss.is_in_group("bosses"),label+" Castle boss HP excludes regular mob bonus")
	check(boss.get_node("BossHUD").panel.visible and boss.get_node("BossHUD").title.text.begins_with(boss.boss_title.to_upper()),label+" named HP HUD visible in actual chamber")
	check(boss.get_node("BossHUD").panel.size.y <= 44 and boss.get_node("BossHUD").panel.get_global_rect().end.x <= root.get_visible_rect().size.x,label+" boss HUD compact and inside viewport")
	for name in ["idle","walk","attack","cast","hurt","death"]:
		check(boss.anim_player.has_animation(name),label+" full animation "+name)
	await capture(label+"-idle")
	start(boss,"slash")
	check(boss.state == &"windup" and is_instance_valid(boss._warning),label+" visible committed warning before damage")
	var before: float = player.health
	await ticks(4)
	check(player.health == before,label+" warning has no damage")
	await wait_done(boss)
	check(player.health < before,label+" real animation impact damages in range")
	check(boss.cooldown > 0,label+" attack has recovery")
	ready_boss(boss,at,target)
	start(boss,"slash")
	player.global_position = at+Vector3(-3,0,0)
	await wait_done(boss)
	check(player.health == player.max_health,label+" dodge behind locked heading avoids damage")
	ready_boss(boss,at,target)
	start(boss,"slash")
	player.global_position = at+Vector3(3,8,0)
	await wait_done(boss)
	check(player.health == player.max_health,label+" another floor is not hit")
	ready_boss(boss,at,target)
	start(boss,"slash")
	boss.get_node("Direction/HurtArea3D").take_damage(Vector3.LEFT,2.5,player)
	check(boss.health == boss.max_health-2.5 and boss.state == &"windup",label+" ordinary hit damages without cancelling boss tell")
	# Real Player parry state receives source-attributed actual animation damage.
	for i in 150:
		if boss.state == &"attack" and boss.anim_player.current_animation_position >= (0.43 if label == "bringer" else 0.65): break
		await ticks(1)
	player.fsm.change_state(player.fsm.states.parry)
	player.fsm._update(0.0)
	player.set_physics_process(true)
	before = player.health
	for i in 100:
		if boss.state == &"hurt": break
		await ticks(1)
	check(player.health == before and boss.state == &"hurt",label+" actual Player parry interrupts boss into hurt")
	check(not is_instance_valid(boss._warning),label+" parry removes tell")
	await ticks(20)
	boss.set_physics_process(false)
	ready_boss(boss,at,target)
	start(boss,"slash")
	boss.apply_skill_freeze(0.25)
	var windup: float = boss._windup
	await ticks(4)
	check(not boss.is_skill_frozen() and boss._windup < windup,label+" freeze cannot stop the windup")
	await wait_done(boss)
	ready_boss(boss,at,target)
	boss.apply_skill_slow(0.2,0.5)
	check(boss.movement_speed < boss._skill_slow_base_speed,label+" native slow changes approach speed")
	await ticks(20)
	check(not boss.is_skill_slowed(),label+" slow recovers baseline")
	var hp: float = boss.health
	boss.apply_skill_burn(player)
	await ticks(45)
	check(is_equal_approx(boss.health,hp-0.5),label+" native burn deals fractional damage")
	boss.get_node("Direction/HurtArea3D").take_damage(Vector3.LEFT,boss.max_health * 0.5,player)
	check(boss.enraged and boss.health < boss.max_health * 0.5,label+" below-half phase without healing")
	var phase_hp: float = boss.health
	boss.get_node("Direction/HurtArea3D").take_damage(Vector3.LEFT,1,player)
	check(boss.enraged and is_equal_approx(boss.health,phase_hp-1),label+" phase remains one-way without stat stacking")
	await capture(label+"-enraged")
	if label == "bringer": await test_pillars(boss,at)
	else: await test_dash_combo(boss,at)
	ready_boss(boss,at,target)
	start(boss,"slash")
	var count := {"value":0}
	boss.defeated.connect(func():count.value += 1)
	boss.get_node("Direction/HurtArea3D").take_damage(Vector3.LEFT,999,player)
	boss._die()
	check(boss.health == 0 and boss.state == &"death" and count.value == 1,label+" real lethal hit emits defeat once and animates death")
	check(boss.hazards.is_empty(),label+" death clears owned hazards")
	await ticks(4)
	check(boss.get_node("CollisionShape3D").disabled and not boss.get_node("BossHUD").panel.visible,label+" death releases body collision and hides HP HUD")
	await capture(label+"-death")
	await ticks(80)
	check(not is_instance_valid(boss),label+" death animation completes and frees actor")
func test_pillars(boss: Node,at: Vector3) -> void:
	ready_boss(boss,at,at+Vector3(3,0,0))
	start(boss,"pillar")
	for i in 200:
		if boss.hazards.size() == 2: break
		await ticks(1)
	check(boss.hazards.size() == 2,"Bringer enraged cast creates two bounded pillars")
	var pillar = boss.hazards[0]
	check(not pillar.impacted and player.health == player.max_health,"pillar warns before damaging")
	var at_locked: Vector3 = pillar.global_position
	await capture("bringer-pillar-warning")
	for i in 150:
		if pillar.impacted: break
		await ticks(1)
	check(player.health < player.max_health,"pillar actual visible rise damages target")
	await capture("bringer-pillar-impact")
	await wait_done(boss)
	await ticks(90)
	check(not is_instance_valid(pillar),"pillar finite animation cleanup")
	ready_boss(boss,at,at+Vector3(3,0,0))
	start(boss,"pillar")
	for i in 200:
		boss.hazards = boss.hazards.filter(func(n):return is_instance_valid(n))
		if not boss.hazards.is_empty(): break
		await ticks(1)
	var locked = boss.hazards[0]
	player.global_position = at+Vector3(-4,0,0)
	await ticks(50)
	check(player.health == player.max_health and locked.global_position.distance_to(at_locked) < 0.1,"pillar locks original ground point and sideways escape avoids damage")
	boss.on_parried(Vector3.LEFT)
	await ticks(3)
	check(boss.hazards.is_empty(),"parry cancels remaining owned pillar effects")
	await ticks(20)
func test_dash_combo(boss: Node,at: Vector3) -> void:
	var dash_at := at+Vector3(-4,0,-12) # Open F2 lane; the center sample is next to authored furniture.
	ready_boss(boss,dash_at,dash_at+Vector3(3.4,0,0))
	check(not boss._safety.safe_direction(Vector3.RIGHT,0.7).is_zero_approx(),"NightBorne dash fixture starts in a physically clear lane")
	start(boss,"dash")
	var start_at: Vector3 = boss.global_position
	player.global_position = dash_at+Vector3(0,0,6)
	for i in 100:
		if boss._attack_elapsed >= 0.22 and boss.state == &"attack": break
		await ticks(1)
	check(boss.global_position.x > start_at.x+0.5 and absf(boss.global_position.z-start_at.z) < 0.2,"NightBorne real dash commits original heading after dodge")
	await capture("nightborne-dash")
	await wait_done(boss)
	check(player.health == player.max_health,"NightBorne dash can be dodged")
	ready_boss(boss,at,at+Vector3(3,0,0))
	start(boss,"combo")
	await wait_done(boss)
	check(boss._impacts.size() == 3 and player.health < player.max_health,"NightBorne native animation dispatches three finite combo impacts")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.3,4,6)
	shape.shape = box
	wall.add_child(shape)
	stage.add_child(wall)
	wall.global_position = at+Vector3(1.4,1,0)
	await ticks(3)
	ready_boss(boss,at,at+Vector3(3,0,0))
	start(boss,"dash")
	await wait_done(boss)
	check(boss.global_position.x < wall.global_position.x and player.health == player.max_health,"dash body collision and damage line-of-sight respect wall")
	wall.queue_free()
func run() -> void:
	if not ("N181" in OS.get_user_data_dir() or "BossN199" in OS.get_user_data_dir()):
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n181-fixture.json"
	manager.reset()
	for flag in ["story_castle_first_arrival_seen","story_castle_executioner_intro_seen","story_castle_necromancer_intro_seen","story_castle_shovel","story_castle_map"]: manager.flags[flag] = true
	Engine.time_scale = 2
	if OS.get_cmdline_user_args().has("--story-checks"):
		manager.flags.erase("story_castle_executioner_intro_seen")
		manager.flags.erase("story_castle_necromancer_intro_seen")
	manager.change_stage("res://levels/level_1/castle.tscn","",false)
	for i in 1800:
		if is_instance_valid(manager.current_stage) and not manager.is_changing(): break
		await process_frame
	stage = manager.current_stage
	player = stage.player
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	for room in stage.get_node("F2/Rooms").get_children(): room.wave_spawner.mark_completed()
	var bringer = stage.get_node("UndeadExecutionerEncounter/UndeadExecutioner")
	var nightborne = stage.get_node("NecromancerEncounter/Necromancer")
	bringer.set_physics_process(false)
	nightborne.set_physics_process(false)
	if OS.get_cmdline_user_args().has("--presentation-checks"):
		await test_presentation(bringer,nightborne)
		print("N182_CHECKS=",checks," FAILURES=",failures)
		quit(0 if failures == 0 else 1)
		return
	if OS.get_cmdline_user_args().has("--ai-checks"):
		await test_ai(bringer,Vector3(52,1.1,32),"Bringer")
		await test_ai(nightborne,Vector3(86,9.1,20),"NightBorne")
		print("N181_AI_CHECKS=",checks," FAILURES=",failures)
		quit(0 if failures == 0 else 1)
		return
	if OS.get_cmdline_user_args().has("--story-checks"):
		await test_intros(bringer,nightborne)
		print("N181_STORY_CHECKS=",checks," FAILURES=",failures)
		quit(0 if failures == 0 else 1)
		return
	check(bringer.scene_file_path.ends_with("bringer_of_death.tscn") and nightborne.scene_file_path.ends_with("nightborne.tscn"),"actual Castle replaces both boss instances at stable encounter paths")
	await test_boss(bringer,Vector3(52,1.1,32),"bringer")
	check(manager.flags.get("castle_executioner_defeated",false) and stage.get_node("UndeadExecutionerRewardSpawn").get_child_count() == 1,"Bringer keeps existing clear flag and exactly one boss chest")
	var chamber := stage.get_node("F2/Rooms/RoomC")
	var count: int = chamber.wave_spawner.config.waves.size()
	chamber.wave_spawner.wave_changed.emit(count, count)
	await ticks(90)
	await test_boss(nightborne,Vector3(90,9.1,32),"nightborne")
	check(manager.flags.get("castle_necromancer_defeated",false) and stage.get_node("NecromancerRewardSpawn").get_child_count() == 1,"NightBorne keeps existing clear flag and exactly one boss chest")
	print("N181_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)

func test_intros(bringer: Node,nightborne: Node) -> void:
	var dialogue := root.get_node("Dialogic")
	for data in [[bringer,Vector3(52,1.1,32),"bringer_of_death","Bringer of Death","story_castle_executioner_intro_seen"],[nightborne,Vector3(90,9.1,20),"nightborne","NightBorne","story_castle_necromancer_intro_seen"]]:
		var boss: Node = data[0]
		ready_boss(boss,data[1],data[1]+Vector3(3,0,0))
		for i in 300:
			if dialogue.current_timeline != null: break
			await ticks(1)
		check(dialogue.current_timeline != null and dialogue.current_timeline.resource_path.ends_with(data[2]+"_intro.dtl"),data[2]+" actual proximity starts new Castle-only intro")
		var character = load("res://dialog/characters/"+data[2]+".dch")
		check(character.display_name == data[3],data[2]+" new speaker name resolves")
		check(boss.process_mode == Node.PROCESS_MODE_DISABLED,data[2]+" intro suspends boss attack")
		await ticks(5)
		if dialogue.current_state == 1: dialogue.Text.skip_text_reveal()
		await ticks(3)
		await ticks(25) # Let the native portrait entrance animation finish.
		var portrait: Node2D
		for candidate in root.find_children("*","Node2D",true,false):
			if candidate.has_method("_get_covered_rect") and candidate.get("character") != null and candidate.character.display_name == data[3] and candidate.is_visible_in_tree():
				portrait = candidate
		check(portrait != null,data[2]+" speaker portrait exists in textbox container")
		if portrait != null:
			var art = portrait.get_node("Portrait")
			var bounds: Rect2 = art.get_global_transform_with_canvas()*art.get_rect()
			print("PORTRAIT ",data[2]," rect=",bounds," local=",art.position," scale=",portrait.scale)
			check(bounds.position.y >= 0 and bounds.end.y <= root.get_visible_rect().size.y+1,data[2]+" portrait bounds inside viewport")
		await capture(data[2]+"-intro")
		for i in 500:
			if dialogue.current_timeline == null: break
			if dialogue.current_state == 3: dialogue.Choices.select_choice(1)
			elif dialogue.current_state == 1: dialogue.Text.skip_text_reveal()
			elif dialogue.current_state == 0: dialogue.handle_next_event()
			await ticks(1)
		await ticks(4)
		check(dialogue.current_timeline == null and not player.is_talking,data[2]+" dialogue completes and returns control")
		check(bool(manager.flags.get(data[4],false)) and boss.process_mode != Node.PROCESS_MODE_DISABLED,data[2]+" compatible seen flag and boss processing restored")
		prepare_player(Vector3(90,1.1,6))
		await ticks(4)

func test_ai(boss: Node,at: Vector3,label: String) -> void:
	ready_boss(boss,at,at+Vector3(10,0,0))
	boss.found_player = null
	await ticks(12)
	check(boss.found_player == player,label+" native whole-room awareness acquires player")
	boss.set_physics_process(true)
	await ticks(12)
	check(boss.global_position.x > at.x+0.2,label+" natural AI approaches along actual Castle floor")
	prepare_player(boss.global_position+Vector3(3,0,0))
	boss.cooldown = 0
	await ticks(4)
	check(boss.state == &"windup" and is_instance_valid(boss._warning),label+" natural AI starts its own warned attack")
	boss.apply_skill_stun(0.25)
	check(not boss.is_physics_processing() and not boss.anim_player.is_playing(),label+" stun suspends AI and animation")
	await ticks(20)
	check(boss.is_physics_processing() and not boss._skill_stun_running,label+" stun expires and AI resumes")
	ready_boss(boss,at,at+Vector3(3,0,0))
	start(boss,"slash")
	var remaining: float = boss._windup
	paused = true
	await create_timer(0.12,true,false,true).timeout
	check(is_equal_approx(boss._windup,remaining),label+" pause freezes attack warning")
	paused = false
	boss.set_physics_process(false)
	boss._cancel_attack()

func mesh_covers(mesh: Mesh,point: Vector2) -> bool:
	var faces := mesh.get_faces()
	for i in range(0,faces.size(),3):
		var a := Vector2(faces[i].x,faces[i].z)
		var b := Vector2(faces[i+1].x,faces[i+1].z)
		var c := Vector2(faces[i+2].x,faces[i+2].z)
		var area := (b-a).cross(c-a)
		if absf(area) < 0.00001: continue
		var u := (point-a).cross(c-a)/area
		var v := (b-a).cross(point-a)/area
		if u >= 0 and v >= 0 and u+v <= 1: return true
	return false

func test_presentation(bringer: Node,nightborne: Node) -> void:
	for data in [[bringer,Vector3(52,1.1,32),"bringer"],[nightborne,Vector3(90,9.1,20),"nightborne"]]:
		var boss: Node = data[0]
		var at: Vector3 = data[1]
		var label: String = data[2]
		for side in [-1.0,1.0]:
			ready_boss(boss,at,at+Vector3(side*3,0,0))
			boss._face(player.global_position-boss.global_position)
			check(boss.sprite.flip_h == (side < 0 if label == "nightborne" else side > 0),label+" faces "+("left" if side < 0 else "right")+" target with its own native art convention")
			await ticks(3)
			await capture(label+("-face-left" if side < 0 else "-face-right"))
		start(boss,"slash")
		boss._windup = 3
		await ticks(2)
		var warning: MeshInstance3D = boss._warning
		var sample := Vector2(0,boss.attack_range*0.45) if warning.mesh is ImmediateMesh else Vector2.ZERO
		check(not mesh_covers(warning.mesh,sample),label+" melee warning has a hollow interior")
		var bright: float = warning.material_override.albedo_color.a
		await capture(label+"-outline-bright")
		await ticks(7)
		check(absf(warning.material_override.albedo_color.a-bright) > 0.15,label+" outline pulses across real physics frames")
		await capture(label+"-outline-dim")
		var pulse_alpha: float = warning.material_override.albedo_color.a
		paused = true
		await create_timer(0.1,true,false,true).timeout
		check(is_equal_approx(warning.material_override.albedo_color.a,pulse_alpha),label+" paused warning holds pulse")
		paused = false
		boss.apply_skill_freeze(0.2)
		await ticks(3)
		check(not boss.is_skill_frozen() and not is_equal_approx(warning.material_override.albedo_color.a,pulse_alpha),label+" warning keeps pulsing through freeze")
		await ticks(15)
		boss._windup = 0.01
		for i in 100:
			if boss.state == &"attack" and boss.anim_player.current_animation_position >= (0.5 if label == "bringer" else 0.72): break
			await ticks(1)
		check(boss.sprite.flip_h == (false if label == "nightborne" else true) and boss.attack_direction.x > 0.9,label+" visible attack frame keeps committed right facing and damage heading")
		await capture(label+"-attack-right")
		boss.on_parried(Vector3.LEFT)
		await ticks(3)
		check(not is_instance_valid(boss._warning),label+" cancel cleans outline")
		boss.set_physics_process(false)
	# Dash lane keeps original extent with no filled center.
	ready_boss(nightborne,Vector3(90,9.1,20),Vector3(93,9.1,20))
	start(nightborne,"dash")
	nightborne._windup = 3
	await ticks(3)
	check(not mesh_covers(nightborne._warning.mesh,Vector2.ZERO),"dash lane is an empty bordered rectangle")
	check(is_equal_approx(nightborne._warning.mesh.get_aabb().size.x,2.0) and is_equal_approx(nightborne._warning.mesh.get_aabb().size.z,5.5),"dash outline preserves original lane footprint")
	await capture("nightborne-dash-outline")
	nightborne.on_parried(Vector3.LEFT)
	nightborne.set_physics_process(false)
	ready_boss(bringer,Vector3(52,1.1,32),Vector3(55,1.1,32))
	start(bringer,"pillar")
	bringer._windup = 3
	await ticks(3)
	check(not mesh_covers(bringer._warning.mesh,Vector2.ZERO),"cast warning is a hollow target ring")
	check(bringer._warning.global_position.distance_to(bringer.attack_target+Vector3.UP*0.06) < 0.1,"cast ring marks committed target point")
	await capture("bringer-cast-ring")
	bringer._clear_warning()
	bringer._spawn_pillar(bringer.attack_target)
	bringer.set_physics_process(false)
	var pillar = bringer.hazards.back()
	await ticks(3)
	check(not mesh_covers(pillar._warning.mesh,Vector2.ZERO),"pillar warning has no filled disk")
	check(is_equal_approx(pillar._warning.mesh.get_aabb().size.x,pillar.radius*2),"pillar border matches actual damage radius")
	var alpha: float = pillar._warning.material_override.albedo_color.a
	await ticks(7)
	check(absf(pillar._warning.material_override.albedo_color.a-alpha) > 0.15,"pillar ring visibly pulses before strike")
	await capture("bringer-pillar-ring")
	bringer.on_parried(Vector3.LEFT)
	await ticks(3)
	check(bringer.hazards.is_empty(),"cancel cleans owned ring warning")

func finish_intro(boss: Node,at: Vector3) -> void:
	boss.global_position = at
	prepare_player(at+Vector3(3,0,0))
	stage.camera_rig.snap_to_target()
	for frame in 900:
		var intro = boss.get_node_or_null("BossPresentation")
		if intro != null and intro.completed: return
		await ticks(1)
	check(false,"native Castle showcase finishes before mechanics probes")
