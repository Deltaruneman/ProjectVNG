extends Node3D
## Rà animation idle/move theo vũ khí đang equip và hướng nhìn. Chạy có đồ họa (xvfb khi ở Linux):
##   godot --rendering-driver opengl3 --audio-driver Dummy --path . res://tests/weapon_move_animation_check.tscn
## Không ghi save thật. Kiểm: clip khớp hướng nhìn, hướng lật sprite vũ khí, lớp hiển thị
## vũ khí so với thân, sprite vũ khí khớp món đang cầm, đổi vũ khí lúc đang chạy, và
## các dạng nguyên tố. Không đổi tốc độ, hitbox hay timing combat.
const COLUMNS := {"down": 0, "left": 1, "right": 1, "up": 2}
const DIRS := {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", label)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func same_texture(a: Texture2D, b: Texture2D) -> bool:
	if a is AtlasTexture and b is AtlasTexture:
		return a.atlas == b.atlas and a.region == b.region
	return a == b or (a != null and b != null and a.resource_path != "" and a.resource_path == b.resource_path)

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	GameManager.reset()
	GameManager.flags["story_possession"] = true
	GameManager.flags["story_dark_fairy_intro"] = true
	SaveSystem.save_path = "user://weapon-move-fixture.json"
	var stage = load("res://levels/level_1/basement_b3.tscn").instantiate()
	add_child(stage)
	await frames(25)
	var player: Player = stage.get_node("Player")
	player.invincible = true
	var rig: CameraRig = stage.get_node("CameraRig")
	var blade: Node3D = player.get_node("Direction/Blade")
	var weapon: Sprite3D = blade.get_node("Sprite3D")
	var body: Sprite3D = player.get_node("Sprite3D")
	var speed := player.movement_speed

	var uids := {}
	for candidate: String in GameManager.inventory.items:
		if GameManager.inventory.items[candidate].definition == "starter_blade":
			uids["starter_blade"] = candidate
	for kind in ["sword", "axe", "spear", "dagger"]:
		uids[kind] = GameManager.grant_item(kind)

	# 1. Từng món × từng hướng × idle/chạy.
	for kind: String in uids:
		GameManager.equip_item(uids[kind])
		await frames(3)
		check(same_texture(weapon.texture, GameManager.inventory.texture_for_slot("main")), "%s: sprite vũ khí là món đang cầm" % kind)
		for anim in ["idle", "run"]:
			for facing: String in DIRS:
				player.face_movement(rig.movement_vector(DIRS[facing]))
				player.change_animation(anim)
				await frames(4)
				var view: String = player._view_direction()
				var label := "%s %s %s" % [kind, anim, facing]
				check(view == facing, label + ": hướng nhìn trên màn hình khớp phím")
				check(player.anim_player.current_animation == "%s_%s" % [anim, view] and player.anim_player.is_playing(), label + ": clip khớp hướng")
				check(weapon.flip_h == (view in ["down", "right"]), label + ": hướng lật sprite vũ khí")
				check(blade.visible and player.has_weapon, label + ": vũ khí hiện")
				if view == "up":
					check(weapon.render_priority < body.render_priority, label + ": quay lưng thì thân che vũ khí")
				else:
					check(weapon.render_priority > body.render_priority, label + ": vũ khí nằm trước thân")
				check(player.movement_speed == speed, label + ": tốc độ di chuyển không đổi")

	# 2. Đổi vũ khí liên tục lúc đang chạy và đổi hướng.
	player.change_animation("run")
	var order := ["sword", "axe", "spear", "dagger"]
	var facings := DIRS.keys()
	var bad := 0
	for i in 60:
		var kind: String = order[i % 4]
		if i % 3 == 0:
			GameManager.equip_item(uids[kind])
		if i % 5 == 0:
			player.face_movement(rig.movement_vector(DIRS[facings[(i / 5) % 4]]))
		await frames(1)
		var ok: bool = player.anim_player.current_animation == "run_" + player._view_direction() and player.anim_player.is_playing() \
			and same_texture(weapon.texture, GameManager.inventory.texture_for_slot("main")) and blade.visible \
			and weapon.flip_h == (player._view_direction() in ["down", "right"]) and player.movement_speed == speed
		if not ok:
			bad += 1
	check(bad == 0, "đổi vũ khí và hướng liên tục lúc chạy: clip, sprite, lật, tốc độ đều đúng (lệch %d/60 frame)" % bad)

	# 3. Dừng lại và quay hướng sau khi đổi vũ khí.
	GameManager.equip_item(uids["spear"])
	player.change_animation("idle")
	await frames(4)
	check(player.anim_player.current_animation == "idle_" + player._view_direction(), "đổi vũ khí rồi dừng: idle đúng hướng")
	player.face_movement(rig.movement_vector(Vector2.LEFT))
	await frames(4)
	check(player.anim_player.current_animation == "idle_left" and not weapon.flip_h, "đổi vũ khí rồi quay trái: idle_left, sprite không lật")

	# 4. Dạng nguyên tố bậc 2 và 3: idle/chạy dùng đúng cột thân.
	for element in ["fire", "ice", "lightning", "wind"]:
		for tier in [1, 2]:
			GameManager.weapon_form = element
			GameManager.unlocked_skills.clear()
			GameManager.unlocked_skills.append("ultimate_%s_1" % element)
			if tier == 2:
				GameManager.unlocked_skills.append("ultimate_%s_2" % element)
			GameManager._publish_skill_progress()
			await frames(4)
			for anim in ["idle", "run"]:
				for facing: String in DIRS:
					player.face_movement(rig.movement_vector(DIRS[facing]))
					player.change_animation(anim)
					await frames(4)
					var view: String = player._view_direction()
					var label := "%s bậc %d %s %s" % [element, tier + 1, anim, facing]
					check(player.anim_player.current_animation == "%s_%s" % [anim, view] and player.anim_player.is_playing(), label + ": clip khớp hướng")
					check(player.sprite.frame % 4 == COLUMNS[view] and player.sprite.vframes == 38, label + ": đúng cột thân của sheet nguyên tố")
					check(weapon.flip_h == (view in ["down", "right"]) and blade.visible, label + ": vũ khí đúng hướng lật và hiện")

	print("WEAPON_MOVE_RESULT checks=%d failures=%d" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
