extends "res://tests/space_regions_check.gd"

func run() -> void:
	get_window().size = Vector2i(1152, 648)
	SaveSystem.save_path = "user://space-aim-check.json"
	GameManager.reset()
	GameManager._booted = true
	GameManager.flags["castle_summit_chronos_defeated"] = true
	get_tree().current_scene = null
	for region in 3:
		GameManager.change_stage(BASE + PATHS[region] + ".tscn", ["space_entry","space_archive_entry","space_bastion_entry"][region])
		await travel(PATHS[region])
		var player := stage.player
		# Keep the player alive across all rooms while enemy casts continue.
		player.get_node("Direction/HurtArea3D").time_guard = true
		await open_rooms()
		for enemy in stage.get_children():
			if not enemy is EnemyCharacter: continue
			await place(enemy.global_position + Vector3.BACK * 2.5)
			player.face_movement(Vector3.BACK)
			var label := str(region) + " " + str(enemy.name)
			check(player.get_melee_attack_direction().dot(Vector3.FORWARD) > 0.99, "melee " + label)
			check(player.get_skill_aim_direction().dot(Vector3.FORWARD) > 0.99, "tap " + label)
			var hp: float = enemy.health
			Input.action_press("attack")
			await frames(3)
			Input.action_release("attack")
			await frames(27)
			check(enemy.health < hp, "sword damage " + label)
			await frames(15)
		if region == 0:
			var manta := stage.get_node("VoidManta_0_0") as EnemyCharacter
			await place(manta.global_position + Vector3.BACK * 5)
			player.face_movement(Vector3.BACK)
			var hp := manta.health
			GameManager.weapon_form = "fire"
			GameManager.unlocked_skills.assign(["active_fire_1"])
			check(player.get_active_skill_id_for_slot(1) == "active_fire_1", "fire projectile equipped")
			var tap := InputEventAction.new()
			tap.action = "active_skill_1"
			tap.pressed = true
			player._unhandled_input(tap)
			tap.pressed = false
			player._unhandled_input(tap)
			await frames(35)
			check(manta.health < hp, "tap projectile hits Manta behind player")
			GameManager.weapon_form = ""
		if region == 1:
			var a := stage.get_node("CometWarden_0_0") as EnemyCharacter
			var b := stage.get_node("NebulaEye_0_1") as EnemyCharacter
			await place(a.global_position + Vector3.BACK * 2.5)
			a.blink_b = b.global_position
			a._rest = 1.16
			b._rest = 1.6
			await frames(3)
			check(a.global_position.distance_to(b.global_position) < 0.1, "pair shares a blink pad")
			await place(a.global_position + Vector3.BACK * 2.5)
			player.face_movement(Vector3.BACK)
			check(player.get_melee_attack_direction().dot(Vector3.FORWARD) > 0.99, "melee on shared pad")
			check(player.get_skill_aim_direction().dot(Vector3.FORWARD) > 0.99, "tap on shared pad")
			var wall := StaticBody3D.new()
			var shape := CollisionShape3D.new()
			shape.shape = BoxShape3D.new()
			shape.shape.size = Vector3(3, 3, 0.2)
			wall.add_child(shape)
			stage.add_child(wall)
			wall.global_position = player.global_position + Vector3.FORWARD * 1.25
			await frames(2)
			check(player._find_auto_aim_target(12) == null, "wall still blocks shared pad")
			wall.queue_free()
			await frames(2)
			var before := a.health + b.health
			Input.action_press("attack")
			await frames(3)
			Input.action_release("attack")
			await frames(16)
			check(a.health + b.health < before, "sword lands on shared pad")
		if region == 2:
			var zone := "space_zone_2_3"
			var room: Rect2 = stage.data.rooms[3]
			var center := room.get_center()
			player.health = player.max_health - 2
			for wave in 3:
				var hp := player.health
				for mob in stage.get_children():
					if mob is EnemyCharacter and mob.health > 0 and mob.territory == room:
						mob.get_node("Direction/HurtArea3D").take_damage(Vector3.FORWARD,1000,player)
						check(mob.health == 0 and mob._death_feedback_played and player.health == hp, "lethal hit gives no free HP")
				var chests := stage.get_children().filter(func(n): return "chest_id" in n and n.chest_id == zone)
				check(chests.size() == (1 if wave == 2 else 0), "only final wave awards chest")
				if wave == 2: break
				await place(Vector3(0,1.04,33))
				await frames(95)
				check(stage.groups[zone] == 0, "no new wave outside room")
				await place(Vector3(center.x,1.04,center.y))
				if wave == 0:
					check(player.time_core.activate(), "Core during intermission")
					await frames(100)
					check(stage.groups[zone] == 0, "Core pauses intermission")
					player.time_core._release(false)
				await frames(92)
				check(stage.groups[zone] == 3, "next wave resumes")
				if wave == 1: await shot("wave_final")
	print("SPACE AIM ",passed," failures ",failed)
	get_tree().quit(1 if failed else 0)
