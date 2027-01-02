@tool
extends EditorPlugin

var packer: EditorExportPlugin


func _enter_tree() -> void:
	packer = WebPack.new()
	add_export_plugin(packer)


func _exit_tree() -> void:
	remove_export_plugin(packer)


class WebPack extends EditorExportPlugin:
	const VILLAGE := "res://assets/vendor/Medieval Village MegaKit[Standard]/Medieval Village MegaKit[Standard]/glTF/"
	const PVFX := "res://assets/vendor/pvfx-foundry-thirteen-spritesheets/effects/"
	const OPENING := "res://dialog/vn/opening.ogv"
	const MOVIE_CACHE := "res://exported/opening.ogv"
	const ART_FOLDERS := [
		"res://dialog/vn/",
		"res://levels/level_1/finale/",
		"res://levels/level_1/orbit_art/",
		"res://levels/level_1/space_castle/",
		"res://assets/ui/divine_powers/",
		"res://assets/ui/inscriptions/",
		"res://assets/ui/hud_symbols/",
	]
	const ART_FILES := [
		"res://levels/level_1/basement_expansion/void_combat.png",
		"res://assets/ui/main_menu/day-night-tower.png",
		"res://assets/ui/arcana/source/background.png",
		"res://assets/map/arcana_25d/horizons.png",
	]
	const LIBRARIES := [
		"res://assets/meshes/KKD_library.tres",
		"res://assets/meshes/MVP_library.tres",
	]

	func _get_name() -> String:
		return "ArcanaWebPack"

	func _export_file(path: String, _type: String, features: PackedStringArray) -> void:
		if not features.has("web") and not features.has("windows"):
			return
		# BattleVFX loads lit/grid dynamically. Both venom-zone resources also use rune-trap.
		if path.begins_with(PVFX) and "/strict/packed/" in path and "/arcane/rune-trap/" not in path:
			skip()
		elif path in LIBRARIES:
			# Re-serialize existing mesh data losslessly, without changing the authored library.
			_pack_resource(path, ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE))
		elif path.begins_with(VILLAGE) and path.get_file().get_extension() == "png":
			var kind := path.get_file().get_basename().get_slice("_", 2)
			if kind not in ["BaseColor", "Normal", "Roughness", "ORM"]:
				return
			_pack_texture(path, 0.94)
		elif path == OPENING:
			_pack_movie()
		elif path.get_extension() == "png" and (path.get_base_dir() + "/" in ART_FOLDERS or path in ART_FILES):
			_pack_texture(path, 0.88, true)

	func _pack_movie() -> void:
		# Optional cache from tools/prepare_export_movie.py. A fresh checkout or
		# a revised source always retains the complete original movie.
		if not FileAccess.file_exists(MOVIE_CACHE) or not FileAccess.file_exists("res://exported/opening.sha256"):
			return
		if FileAccess.get_sha256(OPENING) != "3b03190106f2e1b90d31048472ae05a1b65b0285e6e8380a4ed3171e53769e38":
			return
		if FileAccess.get_sha256(MOVIE_CACHE) != FileAccess.get_file_as_string("res://exported/opening.sha256").strip_edges():
			return
		var data := FileAccess.get_file_as_bytes(MOVIE_CACHE)
		if data.size() > 0 and data.size() < FileAccess.get_size(OPENING):
			add_file(OPENING, data, false)
			skip()

	func _pack_texture(path: String, quality: float, illustration := false) -> void:
		if illustration and FileAccess.get_size(path) < 200000:
			return
		var image := Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
			push_warning("Export kept original texture " + path)
			return
		# Only these 2K material maps use normalized mesh UVs. Keep pixel atlases intact.
		if path.begins_with(VILLAGE) and image.get_size() == Vector2i(2048, 2048):
			image.shrink_x2()
		if illustration:
			# Preserve imported atlas dimensions, edge treatment and mip levels.
			var imported := ResourceLoader.load(path) as Texture2D
			var settings := ConfigFile.new()
			if imported == null or imported.get_width() <= 0 or imported.get_height() <= 0 or settings.load(path + ".import") != OK:
				return
			# Standalone button/divine-power symbols draw at UI size. Never rescale an atlas here.
			var size := Vector2i(imported.get_width(), imported.get_height())
			var dir := path.get_base_dir()
			var file := path.get_file()
			var is_standalone_icon := (dir == "res://assets/ui/hud_symbols" and file in [
				"back-v1.png", "check-v1.png", "close-v1.png", "reset-v1.png", "warning-v1.png"
			]) or (dir == "res://assets/ui/divine_powers" and file in [
				"core_of_cronos.png", "portal_of_astral.png", "core_of_orbit.png"
			])
			if is_standalone_icon and maxi(size.x, size.y) > 384:
				size = Vector2i((Vector2(size) * (384.0 / maxi(size.x, size.y))).round())
			if size != image.get_size():
				image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
			if settings.get_value("params", "process/fix_alpha_border", false):
				image.fix_alpha_edges()
			if settings.get_value("params", "mipmaps/generate", false):
				image.generate_mipmaps()
		var texture := PortableCompressedTexture2D.new()
		texture.keep_compressed_buffer = true
		texture.create_from_image(image, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY, false, quality)
		if texture.get_size() != Vector2(image.get_size()):
			push_warning("Export kept original texture " + path)
			return
		_pack_resource(path, texture)

	func _pack_resource(path: String, resource: Resource) -> void:
		# The exporter writes a .remap for the original res:// path only after a successful save.
		var temp := EditorInterface.get_editor_paths().get_cache_dir().path_join(
			"arcana_web_%d_%d.res" % [OS.get_process_id(), Time.get_ticks_usec()])
		if not resource or ResourceSaver.save(resource, temp, ResourceSaver.FLAG_COMPRESS) != OK:
			push_warning("Web export kept original resource " + path)
			return
		var data := FileAccess.get_file_as_bytes(temp)
		DirAccess.remove_absolute(temp)
		if data.is_empty():
			push_warning("Web export kept original resource " + path)
			return
		add_file(path + ".web.res", data, true)
		skip()

