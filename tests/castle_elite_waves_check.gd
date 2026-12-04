extends "res://tests/basement_fixture_helpers.gd"
const PREFIX:="res://scenes/enemies/evolved/castle_"
func run() -> void:
	if not "N208" in OS.get_user_data_dir():quit(3);return
	manager=root.get_node("GameManager")
	root.get_node("SaveSystem").save_path="user://n208-waves.json"
	manager.reset()
	for flag in ["story_castle_first_arrival_seen","story_castle_executioner_intro_seen","story_castle_necromancer_intro_seen","story_possession","story_basement_practice"]:manager.flags[flag]=true
	Engine.time_scale=2
	var roster:Dictionary={}
	var observed_native_cast:=false
	for path in ["res://levels/level_1/castle.tscn","res://levels/level_1/castle_b2.tscn"]:
		manager.change_stage(path,"castle_f2_start" if path.ends_with("castle.tscn") else "castle_b2_start",false)
		stage=await loaded(path)
		stage.player.invincible=true
		var rooms:Array=[]
		if path.ends_with("castle.tscn"):
			rooms.assign([stage.get_node("F2/Rooms/RoomA"),stage.get_node("F2/Rooms/RoomB")])
			check(stage.get_node("F2/Rooms/RoomC").wave_spawner.config==rooms[1].wave_spawner.config,"Castle boss room uses same fully replaced mixed waves")
		else:rooms=stage.get_node("Rooms").get_children()
		for room in rooms:
			await place(room.get_node("Trigger").global_position-Vector3.UP*0.8)
			check(room._locked_in and room.wave_spawner._started,str(room.name)+" actual overlap starts native replaced encounter")
			for gate in room.entry_gates+room.exit_gates:check(not gate.is_open,str(room.name)+" gates contain encounter")
			var seen:Dictionary={}
			for frame in 2400:
				if room.is_cleared:break
				var wave=room.wave_spawner
				if not wave._spawning_wave and wave._pending_spawns==0 and not wave._remaining.is_empty() and not seen.has(wave._active_wave):
					seen[wave._active_wave]=true
					var count:=0
					var expected:=0
					for entry in wave.config.waves[wave._active_wave].entries:expected+=entry.count
					for enemy in room.enemies.get_children():
						if enemy.health<=0:continue
						count+=1
						check(enemy.scene_file_path.begins_with(PREFIX),"old ordinary spawn is replaced, never added alongside elite")
						check(enemy._combat_room==room and enemy.attack_damage==2,"native spawn has evolved combat and bounded room ownership")
						roster[enemy.archetype]=true
					check(count==expected,str(room.name)+" original native wave total retained")
					if not observed_native_cast and path.ends_with("castle_b2.tscn"):
						var caster:Node=null
						for enemy in room.enemies.get_children():
							if enemy.archetype=="mage":caster=enemy
							else:enemy.set_physics_process(false)
						if caster!=null:
							for tick in 600:
								var live:Array=caster._owned.filter(func(child):return is_instance_valid(child) and not child.is_queued_for_deletion())
								if not live.is_empty():
									check(live.all(func(child):return child.get_parent()==stage),"native in-room AI casts into Stage effects, not enemy spawn container")
									observed_native_cast=true
									break
								await ticks(1)
							check(observed_native_cast,"actual Castle B2 caster approaches/aims/warns and casts without manual action calls")
					await capture("n208-"+("castle-" if path.ends_with("castle.tscn") else "cb2-")+str(room.name)+"-wave"+str(wave._active_wave+1))
					for enemy in room.enemies.get_children():
						if enemy.health>0:lethal(enemy)
				await ticks(1)
			check(room.is_cleared and seen.size()==room.wave_spawner.config.waves.size(),str(room.name)+" all finite native waves clear by real damage")
			check(manager.flags.get(room.clear_flag,false),"original native completion ID persisted")
			for gate in room.entry_gates+room.exit_gates:check(gate.is_open,"gates reopen after replaced mob deaths")
			check(room.clear_reward.get_child_count()==0,"ordinary encounters keep boss-only chest rule")
			stage.get_node("ArcanaRewards").scan_rooms()
			check(stage.get_node("ArcanaRewards").pending.count(room.clear_flag)==1,"one native Arcana offer, no additive reward")
		manager.save_game()
		manager.change_stage(path,"castle_f2_start" if path.ends_with("castle.tscn") else "castle_b2_start",false)
		stage=await loaded(path)
		for room_path in (["F2/Rooms/RoomA","F2/Rooms/RoomB"] if path.ends_with("castle.tscn") else ["Rooms/Hall","Rooms/Armory","Rooms/Archives","Rooms/Observatory","Rooms/Sanctum"]):
			var restored=stage.get_node(room_path)
			check(restored.is_cleared and restored.enemies.get_child_count()==0,"reload preserves completed replaced encounter without respawn")
	check(roster.size()==4,"both Castle stages include all four upgraded roles")
	print("N208_WAVE_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures==0 else 1)
