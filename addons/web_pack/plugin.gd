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
	const LIBRARIES := [
		"res://assets/meshes/KKD_library.tres",
		"res://assets/meshes/MVP_library.tres",
	]

	func _get_name() -> String:
		return "ArcanaWebPack"

	func _export_file(path: String, _type: String, features: PackedStringArray) -> void:
		if not features.has("web"):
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
			_pack_material(path)

	func _pack_material(path: String) -> void:
		# Only the environment maps use lossy encoding. Keep source resolution and alpha.
		var image := Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
			push_warning("Web export kept original texture " + path)
			return
		var texture := PortableCompressedTexture2D.new()
		texture.keep_compressed_buffer = true
		texture.create_from_image(image, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY, false, 0.94)
		if texture.get_size() != Vector2(image.get_size()):
			push_warning("Web export kept original texture " + path)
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

