extends Node
## Thử nhân vật mới trong map thật: thay texture của Player bằng sheet tạm (khung tĩnh nhún nhẹ khi đi).
## Phím: [  và  ]  = đổi nhân vật,  \ = về Foxy gốc. Xóa thư mục scenes/dev_preview khi không cần nữa.

const SHEETS := [
	["Băng · mốc 2 · REF v1 (38 hàng, không kiếm, chết đóng băng rồi vỡ)", "res://scenes/dev_preview/sheets/ice_t2_ref_v1_sheet.png", 38],
	["Băng · mốc 2 · REF v3 (38 hàng, vệt chém trắng-xanh hàng 11–14, không kiếm)", "res://scenes/dev_preview/sheets/ice_t2_ref_v3_sheet.png", 38],
	["Băng mốc 3 REF v1 (38 hàng, mũ + cột băng chóp mũ, tinh thể xoay quanh, chết đóng băng rồi vỡ)", "res://scenes/dev_preview/sheets/ice_t3_ref_v1_sheet.png", 38],
	["Băng mốc 3 REF v2 (38 hàng, 3 thanh băng sau lưng, tinh thể xoay quanh nhiều hơn, chết đóng băng rồi vỡ)", "res://scenes/dev_preview/sheets/ice_t3_ref_v2_sheet.png", 38],
	["Lôi · mốc 2 · REF v2 (38 hàng, hướng sau mới, hạt điện, chết điện, vệt chém điện hàng 11–14, không kiếm)", "res://scenes/dev_preview/sheets/lightning_t2_ref_v2_sheet.png", 38],
	["Lôi mốc 3 REF v4 (38 hàng, vòng 8 thanh sét sau lưng đứng yên, tia sét trên mũ, vệt chém điện hàng 11–14, không kiếm)", "res://scenes/dev_preview/sheets/lightning_t3_ref_v4_sheet.png", 38],
	["Phong · mốc 2 · REF v1 (38 hàng, quét ngang một chiều, hạt gió, vệt chém cong, chết bị thổi tan thành lá, không kiếm)", "res://scenes/dev_preview/sheets/wind_t2_ref_v1_sheet.png", 38],
	["Phong · mốc 3 · REF v5 (38 hàng, hai cánh đã bỏ, hạt gió lốc, quét ngang một chiều, vệt chém, chết cuồng phong rồi tan)", "res://scenes/dev_preview/sheets/wind_t3_ref_v5_sheet.png", 38],
	["Hỏa · mốc 3 · REF v1 (38 hàng, tóc dài, áo choàng chạm đất, lửa rực)", "res://scenes/dev_preview/sheets/fire_t3_ref_v1_sheet.png", 38],
	["Hỏa · mốc 2 · REF v4 (lưng có khối, nhún đồng bộ)", "res://scenes/dev_preview/sheets/fire_t2_ref_v4_sheet.png", 38],
	["Phong · mốc 2", "res://scenes/dev_preview/sheets/wind_t2_sheet.png"],
	["Phong · mốc 3", "res://scenes/dev_preview/sheets/wind_t3_sheet.png"],
	["Lôi · mốc 2", "res://scenes/dev_preview/sheets/lightning_t2_sheet.png"],
	["Lôi · mốc 3", "res://scenes/dev_preview/sheets/lightning_t3_sheet.png"],
	["Băng · mốc 2", "res://scenes/dev_preview/sheets/ice_t2_sheet.png"],
	["Băng · mốc 3", "res://scenes/dev_preview/sheets/ice_t3_sheet.png"],
]

var _player: Player
var _original: Texture2D
var _original_vframes := 24
var _orig_anims := {}
var _index := -1
var _label: Label

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(8, 8)
	_label.add_theme_font_size_override("font_size", 10)
	layer.add_child(_label)
	_setup.call_deferred()

func _setup() -> void:
	_player = get_parent().get_node_or_null("Player") as Player
	if _player == null:
		_label.text = "Không tìm thấy Player"
		return
	_original = _player.sprite.texture
	_original_vframes = _player.sprite.vframes
	_select(0)

func _select(i: int) -> void:
	if _player == null:
		return
	if i < 0:
		_index = -1
		_player.sprite.vframes = _original_vframes
		_player.sprite.texture = _original
		_patch_anims(false)
		_label.text = "Foxy gốc    ([ ] đổi nhân vật, \\ về Foxy)"
		return
	_index = posmod(i, SHEETS.size())
	var tex := load(SHEETS[_index][1]) as Texture2D
	if tex == null:
		_label.text = "Chưa import được " + SHEETS[_index][1]
		return
	var vf: int = int(SHEETS[_index][2]) if SHEETS[_index].size() > 2 else _original_vframes
	_player.sprite.vframes = vf
	_player.sprite.texture = tex
	_patch_anims(vf >= 27, vf >= 31, vf >= 35, vf >= 38)
	_label.text = "%s    ([ ] đổi nhân vật, \\ về Foxy)" % SHEETS[_index][0]

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_BRACKETRIGHT: _select(_index + 1)
		KEY_BRACKETLEFT: _select(_index - 1 if _index > 0 else SHEETS.size() - 1)
		KEY_BACKSLASH: _select(-1)


## Sheet 27 hàng: hàng 24–26 là chuỗi chết (đổ xuống → khuỵu → nằm), nên dead_* phải đọc ba hàng đó.
## parry_* cũ trộn lẫn các cột hướng khác nhau (44,45,46 là ba hướng của cùng một hàng),
## nên ở đây ép mỗi hướng chỉ đọc đúng cột của nó trên hàng 11→14. Chỉ sửa trong bộ nhớ, không ghi ra file.
const DIR_COLUMN := {"down": 0, "left": 1, "right": 1, "up": 2}
const DEAD_ROWS := [24, 25, 26]
const DEAD_TIMES := [0.0, 0.12, 0.3]
## Sheet 38 hàng: chết 6 frame (bén lửa → cháy nửa người → bùng → lửa rút, mũ rơi → mũ nảy → tro).
const DEAD_ROWS_LONG := [24, 25, 26, 35, 36, 37]
const DEAD_TIMES_LONG := [0.0, 0.12, 0.26, 0.46, 0.62, 0.76]

func _patch_anims(on: bool, air_loop: bool = false, idle_loop: bool = false, long_dead: bool = false) -> void:
	if _player == null or _player.anim_player == null:
		return
	var lib := _player.anim_player.get_animation_library("")
	if lib == null:
		return
	if on and _orig_anims.is_empty():
		for d in DIR_COLUMN:
			for prefix in ["dead_", "parry_", "jump_", "fall_", "idle_"]:
				var n: String = prefix + d
				if lib.has_animation(n):
					_orig_anims[n] = lib.get_animation(n).duplicate(true)
	# Luôn khôi phục bản gốc trước, rồi mới sửa theo sheet đang chọn.
	if not _orig_anims.is_empty():
		for n in _orig_anims:
			lib.remove_animation(n)
			lib.add_animation(n, (_orig_anims[n] as Animation).duplicate(true))
	if not on:
		return
	for d in DIR_COLUMN:
		var col: int = DIR_COLUMN[d]
		var dead: Animation = lib.get_animation("dead_" + d) if lib.has_animation("dead_" + d) else null
		if dead != null:
			var t := dead.find_track(NodePath("Sprite3D:frame"), Animation.TYPE_VALUE)
			if t >= 0:
				for k in range(dead.track_get_key_count(t) - 1, -1, -1):
					dead.track_remove_key(t, k)
				var rows: Array = DEAD_ROWS_LONG if long_dead else DEAD_ROWS
				var times: Array = DEAD_TIMES_LONG if long_dead else DEAD_TIMES
				for i in rows.size():
					dead.track_insert_key(t, times[i], int(rows[i]) * 4 + col)
				dead.length = 0.9 if long_dead else 0.4
				dead.loop_mode = Animation.LOOP_NONE
		var parry: Animation = lib.get_animation("parry_" + d) if lib.has_animation("parry_" + d) else null
		if parry != null:
			var pt := parry.find_track(NodePath("Sprite3D:frame"), Animation.TYPE_VALUE)
			if pt >= 0:
				var n := parry.track_get_key_count(pt)
				for k in n:
					var row := 11 + (roundi(k * 3.0 / float(n - 1)) if n > 1 else 0)
					parry.track_set_key_value(pt, k, row * 4 + col)

		if air_loop:
			_set_frames(lib, "jump_" + d, col, AIR_JUMP_ROWS, AIR_STEP, false)
			_set_frames(lib, "fall_" + d, col, AIR_LOOP_ROWS, AIR_STEP, true)
		if idle_loop:
			_set_frames(lib, "idle_" + d, col, IDLE_ROWS, IDLE_STEP, true)


## Sheet 31 hàng: hàng 27–30 là vòng lơ lửng. jump = nhún (9) → bật (10) → lặp 27–30 nhiều vòng
## (để hạt lửa không đứng yên khi đang bay lên); fall = lặp 27–30 mãi.
const AIR_LOOP_ROWS := [27, 28, 29, 30]
const AIR_JUMP_ROWS := [9, 10, 27, 28, 29, 30, 27, 28, 29, 30, 27, 28, 29, 30, 27, 28, 29, 30, 27, 28, 29, 30]
const AIR_STEP := 0.15
## v7: idle lặp 6 frame (4 → 31 → 32 → 5 → 33 → 34) để hạt lửa chuyển động liên tục.
const IDLE_ROWS := [4, 31, 32, 5, 33, 34]
const IDLE_STEP := 0.1

func _set_frames(lib: AnimationLibrary, anim_name: String, col: int, rows: Array, step: float, loop: bool) -> void:
	if not lib.has_animation(anim_name):
		return
	var anim: Animation = lib.get_animation(anim_name)
	var t := anim.find_track(NodePath("Sprite3D:frame"), Animation.TYPE_VALUE)
	if t < 0:
		return
	for k in range(anim.track_get_key_count(t) - 1, -1, -1):
		anim.track_remove_key(t, k)
	for i in rows.size():
		var time := 0.0 if i == 0 else (0.12 if i == 1 else 0.12 + 0.13 + (i - 2) * step)
		if loop:
			time = i * step
		anim.track_insert_key(t, time, int(rows[i]) * 4 + col)
	anim.length = (rows.size() * step) if loop else (0.25 + (rows.size() - 2) * step)
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
