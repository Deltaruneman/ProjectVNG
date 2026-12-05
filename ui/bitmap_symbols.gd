extends RefCounted
## Shared graphical UI symbols. Inline prose uses the explicitly bundled font fallbacks.
const ART := preload("res://ui/arcana_theme.gd")
const CONTROLS := {
	"warning": preload("res://assets/ui/hud_symbols/warning-v1.png"),
	"check": preload("res://assets/ui/hud_symbols/check-v1.png"),
	"back": preload("res://assets/ui/hud_symbols/back-v1.png"),
	"reset": preload("res://assets/ui/hud_symbols/reset-v1.png"),
	"close": preload("res://assets/ui/hud_symbols/close-v1.png"),
}

static func texture(name: String) -> Texture2D:
	return CONTROLS[name] as Texture2D if CONTROLS.has(name) else ART.icon(name)

static func view(name: String, extent: Vector2 = Vector2(28, 28)) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture(name)
	icon.custom_minimum_size = extent
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon

static func button(button_node: Button, name: String, extent: int = 22) -> void:
	button_node.icon = texture(name)
	button_node.expand_icon = true
	button_node.add_theme_constant_override("icon_max_width", extent)

static func heading(label: Label, name: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(view(name))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return row
