extends RefCounted
## Dark-gothic Time Castle and Space Castle light-source fixtures (4x2 atlas).
const SHEET_PATH := "res://assets/map/arcana_25d/castle_lights.png"
const PARTS := {
	"clock_brazier":      Rect2(60, 30, 138, 216),
	"hourglass_torch":    Rect2(338, 6, 94, 240),
	"sundial_candelabra": Rect2(556, 6, 170, 240),
	"lunar_censer":       Rect2(818, 8, 146, 238),
	"astral_brazier":     Rect2(60, 278, 138, 224),
	"void_obelisk_lamp":  Rect2(332, 276, 106, 226),
	"star_candelabra":    Rect2(572, 268, 138, 234),
	"eclipse_brazier":    Rect2(826, 284, 142, 218),
}
# key: [color, omni_energy, omni_range, flame_y_ratio, flame_x_ratio, halo_size, pool_size, flicker_amp, default_width]
const CONFIG := {
	"clock_brazier":      [Color(1.0, 0.56, 0.22), 5.8, 11.2, 0.71, 0.0,  1.95, 4.8, 0.19, 1.05],
	"hourglass_torch":    [Color(1.0, 0.64, 0.26), 5.4, 10.6, 0.68, 0.0,  1.75, 4.4, 0.15, 0.80],
	"sundial_candelabra": [Color(1.0, 0.70, 0.34), 5.2, 10.4, 0.82, 0.0,  1.85, 4.4, 0.14, 1.18],
	"lunar_censer":       [Color(0.36, 0.84, 0.98), 5.0, 10.6, 0.55, 0.28, 1.75, 4.3, 0.12, 1.14],
	"astral_brazier":     [Color(0.36, 0.82, 0.98), 5.0, 10.8, 0.68, 0.0,  1.88, 4.6, 0.16, 1.04],
	"void_obelisk_lamp":  [Color(0.42, 0.78, 0.96), 4.6, 10.4, 0.79, 0.0,  1.78, 4.3, 0.11, 0.88],
	"star_candelabra":    [Color(0.56, 0.88, 1.0),  4.8, 10.6, 0.70, 0.0,  1.82, 4.5, 0.10, 1.02],
	"eclipse_brazier":    [Color(0.92, 0.36, 0.58), 5.2, 10.8, 0.72, 0.0,  1.92, 4.7, 0.17, 1.06],
}
static var _sheet: Texture2D


static func _imported_ready(path: String) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path + ".import") != OK:
		return false
	var dest: String = str(cfg.get_value("remap", "path", ""))
	return not dest.is_empty() and FileAccess.file_exists(dest)


static func sheet() -> Texture2D:
	if _sheet != null:
		return _sheet
	if _imported_ready(SHEET_PATH) or OS.has_feature("standalone") or OS.has_feature("web"):
		var loaded := ResourceLoader.load(SHEET_PATH) as Texture2D
		if loaded != null:
			_sheet = loaded
			return _sheet
	var abs_path := ProjectSettings.globalize_path(SHEET_PATH)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			_sheet = ImageTexture.create_from_image(img)
			return _sheet
	_sheet = ResourceLoader.load(SHEET_PATH) as Texture2D
	return _sheet


static func has(key: String) -> bool:
	return PARTS.has(key)


static func texture(key: String) -> AtlasTexture:
	var result := AtlasTexture.new()
	result.atlas = sheet()
	result.region = PARTS[key]
	result.filter_clip = true
	return result
