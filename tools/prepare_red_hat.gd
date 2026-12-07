extends SceneTree

const ROOT := "D:/VNG/ProjectVNG/"
const INPUT := ROOT + "docs/art/red-hat-combat-2026-12-05/user-original.jpg"
const OUTPUT := ROOT + "assets/player/red_hat/red_hat_original.png"

func _initialize() -> void:
	var source := Image.load_from_file(INPUT)
	print("ACTUAL_SIZE ", source.get_size() if source != null else Vector2i.ZERO)
	if source == null or source.get_size() != Vector2i(256, 2432):
		push_error("Expected original 256x2432 sheet")
		quit(1)
		return
	source.convert(Image.FORMAT_RGBA8)
	var cleaned := Image.create(256, 2432, false, Image.FORMAT_RGBA8)
	var contact := Image.create(896, 640, false, Image.FORMAT_RGBA8)
	contact.fill(Color("878990"))
	var retained := 0
	var altered_rgb := 0
	for row in 38:
		contact.blit_rect(source, Rect2i(0, row * 64, 192, 64), Vector2i((row / 10) * 224 + 32, (row % 10) * 64))
		for col in 3:
			var origin := Vector2i(col * 64, row * 64)
			var candidates: Dictionary = {}
			for y in 64:
				for x in 64:
					var p := Vector2i(x, y)
					var c := source.get_pixelv(origin + p)
					if minf(c.r, minf(c.g, c.b)) < 0.78 or maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b)) > 0.2:
						candidates[p] = true
			var main: Array[Vector2i] = []
			while not candidates.is_empty():
				var component: Array[Vector2i] = [candidates.keys()[0]]
				candidates.erase(component[0])
				var cursor := 0
				while cursor < component.size():
					var p := component[cursor]
					cursor += 1
					for dy in range(-1, 2):
						for dx in range(-1, 2):
							var neighbor := p + Vector2i(dx, dy)
							if candidates.has(neighbor):
								candidates.erase(neighbor)
								component.append(neighbor)
				if component.size() > main.size():
					main = component
			var mask: Dictionary = {}
			for p in main:
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var neighbor := p + Vector2i(dx, dy)
						if neighbor.x < 0 or neighbor.x >= 64 or neighbor.y < 0 or neighbor.y >= 64:
							continue
						var c := source.get_pixelv(origin + neighbor)
						if minf(c.r, minf(c.g, c.b)) < 0.92:
							mask[neighbor] = true
			for p: Vector2i in mask:
				var color := source.get_pixelv(origin + p)
				cleaned.set_pixelv(origin + p, color)
				retained += 1
				if cleaned.get_pixelv(origin + p) != color:
					altered_rgb += 1
	cleaned.save_png(OUTPUT)
	contact.resize(1792, 1280, Image.INTERPOLATE_NEAREST)
	contact.save_png(ROOT + "docs/art/red-hat-combat-2026-12-05/numbered-source.png")
	var clean_contact := Image.create(896, 640, false, Image.FORMAT_RGBA8)
	clean_contact.fill(Color("777982"))
	for row in 38:
		clean_contact.blend_rect(cleaned, Rect2i(0, row * 64, 192, 64), Vector2i((row / 10) * 224 + 32, (row % 10) * 64))
	clean_contact.resize(1792, 1280, Image.INTERPOLATE_NEAREST)
	clean_contact.save_png(ROOT + "docs/art/red-hat-combat-2026-12-05/cleaned-source.png")
	var audit := {"source": INPUT, "output": OUTPUT, "size": [256, 2432], "frames": 114, "retained_pixels": retained, "altered_retained_rgb": altered_rgb, "operation": "Original pixel copy; alpha-only background/separate-speck removal. No recoloring, redrawing, generated body or resampling."}
	FileAccess.open(ROOT + "docs/art/red-hat-combat-2026-12-05/pixel-audit.json", FileAccess.WRITE).store_string(JSON.stringify(audit, "\t"))
	print(JSON.stringify(audit))
	quit(0)