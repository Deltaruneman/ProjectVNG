extends RefCounted
## Only the campaign calls this controller. Film replays remain read-only.
const RULES := preload("ending_rules.gd")
const TEXT := preload("ending_script.gd")
const ART := preload("ending_art.gd")
const FILM := preload("chapter_film.gd")
const CHOICE := preload("story_choice.gd")
var stage: Stage
var route: Dictionary


func _init(host: Stage) -> void:
	stage = host
	route = GameManager.flags.get(RULES.ROUTE, {}).duplicate(true)


func _active() -> bool:
	return is_instance_valid(stage) and stage.is_inside_tree() and stage == GameManager.current_stage and not GameManager.is_changing()


func _save() -> void:
	GameManager.flags[RULES.ROUTE] = route.duplicate(true)
	GameManager.save_game()


func _play(key: String, lines: Array) -> void:
	# Leave the existing Garden shots with their original painter, even
	# when the bread decision divides the reel into two parts.
	var painter: ART = null if key in ["garden_arrival", "bread"] else ART.new()
	await FILM.new().play(stage, key, null, lines, painter)


func _ask(event: String) -> String:
	var prompt: Array = TEXT.PROMPTS[event]
	var choices := RULES.choices(event, GameManager.flags)
	while _active():
		var answer := await CHOICE.new().ask(stage, prompt[0], prompt[1], choices)
		if not _active():
			break
		if event not in ["book_betrayal", "judgment", "name"]:
			return answer
		var confirm := await CHOICE.new().ask(stage, choices[answer], "Quyết định này sẽ được lưu cho lượt chơi hiện tại.",
			{"back":"Nghĩ lại", "confirm":"Xác nhận"}, "back")
		if confirm == "confirm":
			return answer
	return ""


func run(event: String) -> void:
	match event:
		"garden_arrival":
			var arrival: Array = FILM.SCRIPT.SCENES.garden_arrival
			var start := arrival.find_custom(func(row): return row[0] == "bread")
			var intro := arrival.slice(0, start)
			if GameManager.flags.get(RULES.PLUS, false):
				intro.append(["garden", TEXT.GIRL, "Tôi nhớ chiếc bàn này. Lần trước… có ai gõ lên mặt bàn.", 3])
				if "true" in RULES.history(GameManager.flags):
					intro.append(["garden", FILM.SCRIPT.KEEPER, "Chia bánh với bạn đi. Nhớ mang đồ tiếp tế cho người dưới B3 nhé.", 3])
			await _play(event, intro)
			var bread := await _ask(event)
			if not _active(): return
			await _play("bread", arrival.slice(start) if bread == "share" else TEXT.response(event, bread, GameManager.flags))
			if not _active(): return
			route.bread = bread
			GameManager.flags["story_garden_first_arrival_seen"] = true
			_save()
		"time", "space", "gravity", "void":
			var answer := await _ask(event)
			if not _active(): return
			var lines := TEXT.response(event, answer, GameManager.flags)
			if event == "void" and RULES.rescued(GameManager.flags):
				lines = lines.duplicate()
				lines.append(["blank_tag", "Tù nhân", "Cậu cứu tôi ở B3. Tôi giữ được trang này cho cậu.", 3])
				lines.append(["reverse", "", "Mực chìm hiện lên. Một linh hồn trong sách có thể trở về nếu có người nhớ tên.", 3])
			await _play(event, lines)
			if not _active(): return
			route[event] = answer
			_save()
		"book_betrayal":
			var confession: Array = FILM.SCRIPT.SCENES.book_betrayal
			var split := confession.find_custom(func(row): return row[0] == "vow" and row[1] == TEXT.GIRL)
			var intro := confession.slice(0, split)
			if route.get("bread", "share") == "share":
				intro.append(["vow", TEXT.BOOK, "Tôi vẫn giữ nửa ổ bánh. Lẽ ra hôm ấy tôi phải nói thật với cậu.", 3])
			await _play(event, intro)
			var answer := await _ask(event)
			if not _active(): return
			if answer == "fight":
				await _play("fight", confession.slice(split))
				if not _active(): return
				GameManager.flags["story_book_betrayal"] = true
				_save()
			else:
				await _end(answer)
		"judgment":
			var answer := await _ask(event)
			if not _active(): return
			if answer == "forgive":
				answer = RULES.forgive(GameManager.flags)
				if answer == "name":
					var name_choice := await _ask("name")
					if not _active(): return
					answer = "secret" if name_choice == "name" else "true"
			await _end(answer)
		"epilogue":
			await _credits()
		_:
			await FILM.new().play(stage, event)
			if _active():
				GameManager.unlock_door("story_" + event)


func _end(key: String) -> void:
	# Resume the chosen reel after an interruption without awarding a boss kill.
	route.ending = key
	_save()
	await _credits()


func _credits() -> void:
	var key: String = route.ending
	await _play(key, TEXT.epilogue(key))
	if not _active(): return
	var seen := RULES.history(GameManager.flags)
	if not seen.has(key):
		seen.append(key)
	GameManager.flags[RULES.HISTORY] = seen
	route.read = true
	_save()
	var message := "Đã mở %d / 7 kết thúc." % seen.size()
	if key == "loop":
		message += " Chọn Chơi mới rồi New Game+ để thử lại với ký ức cũ."
	elif key == "true":
		message += " New Game+ hé lộ tên người thứ năm. Hãy nhớ ổ bánh và người ở B3."
	else:
		message += " Bạn có thể tiếp tục khám phá Garden sau đoạn kết."
	var action := await CHOICE.new().ask(stage, RULES.TITLES[key], message, {"garden":"Khám phá Garden", "menu":"Về menu chính"})
	if action == "menu" and _active():
		GameManager.return_to_main_menu()
