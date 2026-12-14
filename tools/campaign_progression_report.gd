extends Node
## Read authored resources in a disposable project; never starts encounters or saves.
const MAPS := ["basement_1", "basement_2", "basement_3", "garden", "castle", "castle_b2", "castle_summit"]

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Arcana"):
		push_error("Use an isolated Arcana trial project and user directory.")
		get_tree().quit(2)
		return
	var report: Array = []
	for map in MAPS:
		var scene: Node = load("res://levels/level_1/%s.tscn" % map).instantiate()
		var data := {"map": map, "rooms": [], "other": []}
		for node in scene.find_children("*", "", true, false):
			var path := str(scene.get_path_to(node))
			if node is BasementRoom:
				var room := {"path": path, "flag": node.clear_flag, "waves": [], "static_enemies": [], "points": []}
				if node.wave_spawner != null and node.wave_spawner.config != null:
					room.config = node.wave_spawner.config.resource_path
					for wave in node.wave_spawner.config.waves:
						var entries: Array = []
						for entry in wave.entries:
							var enemy := entry.enemy_scene.instantiate() as EnemyCharacter
							entries.append({"scene": entry.enemy_scene.resource_path, "count": entry.count, "drop": enemy.exp_point_drop, "script": enemy.get_script().resource_path, "speed": enemy.movement_speed})
							enemy.free()
						room.waves.append(entries)
				if node.enemies != null:
					for enemy in node.enemies.get_children():
						if enemy is EnemyCharacter:
							room.static_enemies.append({"scene": enemy.scene_file_path, "drop": enemy.exp_point_drop, "script": enemy.get_script().resource_path, "speed": enemy.movement_speed})
				if node.has_node("SpawnPoints"):
					for point in node.get_node("SpawnPoints").get_children():
						room.points.append({"path": str(node.get_path_to(point)), "position": [point.position.x, point.position.y, point.position.z]})
				data.rooms.append(room)
			if node is EnemyCharacter or node is ExpPointPickup or (node.get_script() != null and ("zone" in path.to_lower() or "spawner" in path.to_lower() or "reward_experience" in node)):
				var info := {"path": path, "scene": node.scene_file_path, "script": node.get_script().resource_path if node.get_script() != null else ""}
				for key in ["exp_point_drop", "points", "pickup_id", "reward_experience", "max_alive", "spawn_count", "enemy_scene"]:
					if key in node:
						var value: Variant = node.get(key)
						info[key] = value.resource_path if value is Resource else value
				data.other.append(info)
		report.append(data)
		scene.free()
	var file := FileAccess.open("user://campaign-census.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	print("CAMPAIGN_CENSUS=", OS.get_user_data_dir().path_join("campaign-census.json"))
	_write_progression(report)
	get_tree().quit()

func _write_progression(census: Array) -> void:
	var maps: Dictionary = {}
	for map in census: maps[map.map] = map
	var full_route := [
		["basement_1", "B1/Room2"], ["basement_1", "B1/Room3"],
		["basement_2", "B2/Room1"], ["basement_2", "B2/Room2"], ["basement_2", "B2/Room3"],
		["basement_3", "B3/BossRoom"],
		["basement_2", "B2/Expansion/SealedArchive"], ["basement_2", "B2/Expansion/RitualStudy"], ["basement_2", "B2/Expansion/SealedArena/Warden"],
		["basement_1", "B1/Expansion/Ossuary"], ["basement_1", "B1/Expansion/WardenStores"], ["basement_1", "B1/Expansion/SlimeArena/DemonSlime"],
		["castle", "@bringer_of_death.tscn"], ["castle", "@nightborne.tscn"],
		["castle", "F2/Rooms/RoomA"], ["castle", "F2/Rooms/RoomB"], ["castle", "F2/Rooms/RoomC"],
		["castle_b2", "Rooms/Hall"], ["castle_b2", "Rooms/Armory"], ["castle_b2", "Rooms/Archives"], ["castle_b2", "Rooms/Observatory"], ["castle_b2", "Rooms/Sanctum"],
		["castle_summit", "@chronos.tscn"],
	]
	var text := "# Skill Points từ Tutorial đến hết game\n\nNgày đối chiếu: 14/12/2026. Sinh từ resource của bản hiện tại bằng `tools/campaign_progression_report.tscn`. Đây là phép tính theo dữ liệu, không phải kết quả chơi liên tục toàn game.\n\n"
	text += "## Quy tắc\n\n- New Game: level 1, 0 EXP, **3 SP khởi đầu**. Mỗi lần lên level: **+3 SP**. Mỗi đơn vị EXP pickup hiện cho **10 EXP**.\n- EXP lên level kế: `120 + (level − 1) × 60`. EXP dư được giữ. Tổng EXP để đạt level L: `30 × (L − 1) × (L + 2)`.\n- Tổng SP đã cấp = `3 + 3 × (level − 1)`. SP còn dùng = tổng đã cấp trừ SP đã phân bổ. Bảng không tự quyết định cách build.\n- Tutorial ở **B1/Room1**: dummy và 1 Warrior của Wave mẫu **0 EXP**, không lên level. Học 1 hệ (1 SP) + skill Z (1 SP) thường còn 1 SP; nếu chi thêm thì số còn lại khác. Skip không tự cho thêm EXP.\n- Bảng giả định New Game, nhặt đủ EXP, dọn mỗi encounter đúng một lần, không chết/rollback, không cheat. Quái triệu hồi của Executioner/Necromancer, bản sao Ninja: **0 EXP**, nên không farm thêm SP từ chúng.\n- Dark Fairy có drop thường 0 nhưng thưởng defeat **5 đơn vị = 50 EXP**; Demon Slime thưởng defeat **10 đơn vị = 100 EXP**. Chỉ tính một lần, không cộng thêm drop 0. Chronos cho **0 EXP** hiện tại.\n- Rương loot, puzzle, NPC, Garden shop/trồng cây, đi cầu thang và chuyển màn không tự cấp EXP trong tuyến này. Reward API cũ không phải bằng chứng được gọi trong gameplay.\n\n"
	text += "## Lộ trình quét sạch dùng để tính\n\nB1 chính → B2 chính → Dark Fairy B3 → quay lại nhánh B2 (SealedArchive, RitualStudy, Warden) → nhánh B1 (Ossuary, WardenStores, Demon Slime) → trở về B3 → Garden → Castle (Bringer rồi Nightborne, F2 A/B/C) → Castle B2 (Hall, Armory, Archives, Observatory, Sanctum) → Summit/Chronos. Khu phụ có thể đi ở thời điểm khác sau khi mở khóa; đổi thứ tự sẽ đổi phòng lên level. Thứ tự hạ quái trong cùng wave không cố định, vì vậy chỉ xác định **wave và lượng EXP cần nhặt trong wave**, không gán cứng con quái thứ mấy.\n\n"
	text += "## Toàn bộ mốc theo từng Wave — có dọn nhánh phụ\n\n| Màn / phòng | Wave / nguồn EXP | EXP nhận | EXP tích lũy | Level sau mốc | EXP dư / cần tiếp | SP mới | Tổng SP đã cấp |\n|---|---|---:|---:|---:|---:|---:|---:|\n| B1 / Room1 Tutorial | Dummy + 1 Warrior tập | 0 | 0 | 1 | 0/120 | 3 ban đầu | 3 |\n"
	var state := {"level": 1, "exp": 0, "total": 0, "milestones": [], "rows": ""}
	for stop in full_route: _append_stop(maps, stop, state)
	text += str(state.rows)
	text += "\n**Kết thúc quét sạch: %d EXP, level %d, %d/%d EXP tới level kế; %d SP đã kiếm từ lên level + 3 SP ban đầu = %d SP tổng cộng.**\n\n" % [state.total, state.level, state.exp, preload("res://scripts/skill_progression.gd").exp_to_next_level(state.level), (state.level - 1) * 3, state.level * 3]
	text += "## Danh sách lần nhận thêm Skill Point\n\n| Level đạt | Màn / phòng / wave | Ngưỡng EXP toàn game | EXP cần thu trong wave đó | SP nhận | Tổng SP đã cấp |\n|---:|---|---:|---:|---:|---:|\n"
	for milestone in state.milestones: text += milestone
	text += "\n## Tuyến chính nếu bỏ toàn bộ nhánh Expansion\n\nCùng thứ tự ở trên, bỏ SealedArchive/RitualStudy/Warden/Ossuary/WardenStores/Demon Slime. Bảng sau ghi mọi lần lên level, giúp so sánh chênh lệch khi bỏ khu phụ.\n\n| Level đạt | Màn / phòng / wave | Ngưỡng EXP toàn game | EXP cần thu trong wave đó | SP nhận | Tổng SP đã cấp |\n|---:|---|---:|---:|---:|---:|\n"
	var main_state := {"level": 1, "exp": 0, "total": 0, "milestones": [], "rows": ""}
	for stop in full_route:
		if not str(stop[1]).contains("Expansion"): _append_stop(maps, stop, main_state)
	for milestone in main_state.milestones: text += milestone
	text += "\nTuyến chính kết thúc: **%d EXP, level %d, %d/%d EXP, tổng %d SP**.\n\n" % [main_state.total, main_state.level, main_state.exp, preload("res://scripts/skill_progression.gd").exp_to_next_level(main_state.level), main_state.level * 3]
	text += "## Giá Skill Point và ảnh hưởng cân bằng\n\n- Mỗi rank nhánh nhân vật: 1 SP. Tấn Công có 3 rank, mới cộng +5/+10/+15 sát thương thường so với rank 0.\n- Mỗi hệ: mở hệ 1 SP, Z 1 SP, X 1 SP, tuyệt kỹ 4 SP; đủ một hệ cần 7 SP.\n- Thương mọi bậc: reach 1,9 → 1,71 (−10%); width và bonus sát thương giữ nguyên.\n- Có thể xem SP khả dụng thực tế trong Book; tổng trong bảng bao gồm điểm đã tiêu.\n\n## Nguồn và giới hạn\n\n`scripts/skill_progression.gd`, `scripts/autoload/game_manager.gd::award_experience`, `levels/level_1/basement_onboarding.gd::_on_sample_enemy`, `scripts/enemy.gd`, `scenes/enemies/darkfairy/darkfairy.gd::_finish_defeat`, `scenes/enemies/demon_slime/demon_slime.gd`, và các scene/resource wave liệt kê trong census JSON. Bản B3 đang chơi là `basement_3.tscn`; không tính scene thử cũ `basement_b3.tscn`, `basement_full.tscn` hoặc resource wave không còn gắn vào tuyến.\n\nCác mốc là phép tính theo resource và thứ tự giả định. Chưa xác nhận bằng một lượt chơi tự nhiên toàn tuyến, chưa có reviewer/teammate sign-off. Nếu đổi roster, reward hoặc đường đi, cần sinh lại báo cáo.\n"
	var output := FileAccess.open("user://skill-points-tutorial-den-het-game.md", FileAccess.WRITE)
	output.store_string(text)
	print("PROGRESSION_REPORT=", OS.get_user_data_dir().path_join("skill-points-tutorial-den-het-game.md"), " TOTAL_EXP=", state.total, " LEVEL=", state.level)

func _append_stop(maps: Dictionary, stop: Array, state: Dictionary) -> void:
	var map: Dictionary = maps[stop[0]]
	var wanted := str(stop[1])
	if wanted.begins_with("@"):
		for enemy in map.other:
			if str(enemy.scene).get_file() == wanted.substr(1):
				_append_event(str(stop[0]) + " / " + str(enemy.path), "Boss ngoài Wave", int(enemy.exp_point_drop) * 10, state)
		return
	for room in map.rooms:
		if room.path != wanted: continue
		if room.waves.is_empty():
			_append_event(str(stop[0]) + " / " + wanted, "Puzzle / loot, không có Wave", 0, state)
		for index in room.waves.size():
			var amount := 0
			var labels: Array[String] = []
			for entry in room.waves[index]:
				var drop := int(entry.drop)
				# These two bosses mint their sole reward in a scripted defeat callback.
				if str(entry.scene).get_file() in ["darkfairy.tscn", "demon_slime.tscn"]:
					var reward := RegEx.new()
					reward.compile('_drop_exp_points\\((\\d+), "mini_boss:')
					var found := reward.search(FileAccess.get_file_as_string(str(entry.script)))
					assert(found != null, "Boss defeat reward must be audited")
					drop = int(found.get_string(1))
				amount += int(entry.count) * drop * 10
				labels.append("%d %s" % [entry.count, str(entry.scene).get_file().get_basename()])
			_append_event(str(stop[0]) + " / " + wanted, "Wave %d: %s" % [index + 1, ", ".join(labels)], amount, state)

func _append_event(location: String, event: String, amount: int, state: Dictionary) -> void:
	var old_level := int(state.level)
	var consumed := 0
	for unit in amount / 10:
		state.exp += 10
		state.total += 10
		consumed += 10
		var required := preload("res://scripts/skill_progression.gd").exp_to_next_level(state.level)
		if state.exp >= required:
			state.exp -= required
			state.level += 1
			state.milestones.append("| %d | %s — %s | %d | %d/%d | +3 | %d |\n" % [state.level, location, event, state.total - state.exp, consumed, amount, state.level * 3])
	state.rows += "| %s | %s | %d | %d | %d | %d/%d | %s | %d |\n" % [location, event, amount, state.total, state.level, state.exp, preload("res://scripts/skill_progression.gd").exp_to_next_level(state.level), "+%d" % ((state.level - old_level) * 3) if state.level > old_level else "—", state.level * 3]
