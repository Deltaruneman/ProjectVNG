extends "res://tests/basement_fixture_helpers.gd"
func run() -> void:
	if not "N207" in OS.get_user_data_dir():quit(3);return
	manager=root.get_node("GameManager")
	root.get_node("SaveSystem").save_path="user://n207-room.json"
	manager.reset()
	for flag in ["story_possession","story_basement_practice","story_b1_clear","story_b2_arrival"]:manager.flags[flag]=true
	var path:="res://levels/level_1/basement_2.tscn"
	manager.change_stage(path,"f2_start",false)
	stage=await loaded(path)
	stage.player.invincible=true
	var room=stage.get_node("B2/Room1")
	await place(room.get_node("Trigger").global_position)
	check(room._locked_in and room.wave_spawner._started,"actual B2 main-room overlap starts native waves")
	for gate in room.entry_gates+room.exit_gates:check(not gate.is_open,"native main-room gates lock")
	var seen:Dictionary={}
	var solar_count:=0
	var lunar_count:=0
	for frame in 2400:
		if room.is_cleared:break
		var provider=room.wave_spawner
		if not provider._spawning_wave and provider._pending_spawns==0 and not provider._remaining.is_empty() and not seen.has(provider._active_wave):
			seen[provider._active_wave]=true
			var count:=0
			for enemy in room.enemies.get_children():
				if enemy.health>0:
					count+=1
					check(enemy._combat_room==room,"wizard/native skeleton inherits actual combat room")
					if enemy.scene_file_path.ends_with("wizard_grandsolar.tscn"):solar_count+=1
					if enemy.scene_file_path.ends_with("wizard_grandlunar.tscn"):lunar_count+=1
			check(count==[3,4,6][provider._active_wave],"native wave keeps original3/4/6counts")
			await capture("n207-b2-main-wave"+str(provider._active_wave+1))
			for enemy in room.enemies.get_children():
				if enemy.health>0:lethal(enemy)
		await ticks(1)
	check(seen.size()==3 and solar_count==1 and lunar_count==2,"three waves include exactly1Solar and2Lunar with original skeleton composition")
	check(room.is_cleared and manager.flags.get(room.clear_flag,false),"native deaths complete original B2 main-room ID")
	for gate in room.entry_gates+room.exit_gates:check(gate.is_open,"main-room gates reopen after three finite waves")
	check(room.clear_reward.get_child_count()==0,"regular room preserves current boss-only chest policy")
	var rewards=stage.get_node("ArcanaRewards")
	rewards.scan_rooms()
	check(rewards.pending.count(room.clear_flag)==1,"one native Arcana reward for evolved main-room encounter")
	manager.save_game()
	manager.change_stage(path,"f2_start",false)
	stage=await loaded(path)
	room=stage.get_node("B2/Room1")
	check(room.is_cleared and room.enemies.get_child_count()==0,"reload retains completion without respawning wizard variants")
	print("N207_ROOM_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures==0 else 1)
