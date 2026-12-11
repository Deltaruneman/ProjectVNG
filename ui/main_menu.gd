extends Control

const ART := preload("res://ui/arcana_theme.gd")
const VISUALS := preload("res://ui/the_unknow_visuals.gd")
const FORM_SECONDS := 3.6
const SYMBOLS := preload("res://ui/bitmap_symbols.gd")

var continue_button: Button
var new_button: Button
var settings_button: Button
var status: Label
var save_details: Label
var confirmation_shade: ColorRect
var confirmation_panel: PanelContainer
var confirmation_back: Button
var confirmation_start: Button
var _confirmation_title: Label
var _confirmation_icon: TextureRect
var _confirmation_message: Label
var _confirmation_scroll: ScrollContainer
var _achievement_scroll_frame: Control
var _achievement_fade: ColorRect
var _achievement_list: VBoxContainer
var _achievement_progress_label: Label
var _achievement_progress_bar: ProgressBar
var _achievement_percentage_label: Label
var _confirmation_checkpoint: Label
var _modal_tall := false
var _starting := false
var _form_caption: Label
var _form_flash: ColorRect
var _showcase_index := -1
var _portrait: TextureRect
var _content_root: Control
var _title_panel: PanelContainer
var _elapsed := 0.0
var _element_icons: Array[TextureRect] = []
var _element_positions: Array[Vector2] = []
var _element_phases: Array[float] = []
var _pointer_parallax := Vector2.ZERO
var _transition: ColorRect
var _language_vi: Button
var _language_en: Button
var _return_focus: Control
var _logo_title: Label



const ELEMENT_PATHS := [
	"res://assets/sprites/Pixel_Skill_Spell_Icons_v1.0/PNG/32x32/fire/fire_orb.png",
	"res://assets/sprites/Pixel_Skill_Spell_Icons_v1.0/PNG/32x32/ice/ice_orb.png",
	"res://assets/sprites/Pixel_Skill_Spell_Icons_v1.0/PNG/32x32/lightning/lightning_orb.png",
	"res://assets/sprites/Pixel_Skill_Spell_Icons_v1.0/PNG/32x32/wind/wind_orb.png",
]
const ELEMENT_BASES := [Vector2(120, 320), Vector2(350, 320), Vector2(165, 420), Vector2(305, 420)]
const ELEMENT_PHASES := [0.0, PI * 0.5, PI, PI * 1.5]

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = InventoryMenu._panel.theme
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ART.add_background(self)
	_ensure_menu_navigation()
	_content_root = Control.new()
	_content_root.size = Vector2(960, 540)
	add_child(_content_root)
	var vignette := ColorRect.new()
	vignette.name = "Vignette"
	vignette.size = _content_root.size
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vignette_shader := Shader.new()
	vignette_shader.code = "shader_type canvas_item; void fragment() { float r = length((UV - vec2(0.5)) * vec2(1.0, 0.72)); float shade = smoothstep(0.32, 0.82, r); COLOR = vec4(0.025, 0.02, 0.06, shade * 0.48); }"
	var vignette_material := ShaderMaterial.new()
	vignette_material.shader = vignette_shader
	vignette.material = vignette_material
	add_child(vignette)
	move_child(vignette, 0)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_language_vi = _button("VI", func(): _select_language("VI"))
	_language_en = _button("EN", func(): _select_language("EN"))
	_language_vi.position = Vector2(18, 10)
	_language_en.position = Vector2(66, 10)
	for language in [_language_vi, _language_en]:
		language.toggle_mode = true
		language.size = Vector2(44, 32)
		language.custom_minimum_size = Vector2(44, 32)
		language.add_theme_font_size_override("font_size", 12)
		_content_root.add_child(language)
	_select_language("VI")

	var eyebrow := _label("T O W E R   O F", 28, InventoryMenu.GOLD)
	eyebrow.add_theme_font_override("font", preload("res://ui/ui_fonts.gd").TITLE)
	eyebrow.position = Vector2(0, 58)
	eyebrow.size.x = 470
	_content_root.add_child(eyebrow)
	_logo_title = _label("ARCANA", 66, Color("fff0c9"))
	_logo_title.add_theme_font_override("font", preload("res://ui/ui_fonts.gd").TITLE)
	_logo_title.position = Vector2(0, 92)
	_logo_title.size.x = 470
	var logo_shader := Shader.new()
	logo_shader.code = "shader_type canvas_item; void fragment() { vec4 c = texture(TEXTURE, UV); float band = 1.0 - smoothstep(0.0, 0.09, abs(UV.x - fract(TIME * 0.14) * 1.25)); c.rgb += vec3(0.95, 0.58, 0.20) * band * c.a * 0.42; COLOR = c; }"
	var logo_material := ShaderMaterial.new()
	logo_material.shader = logo_shader
	_logo_title.material = logo_material
	_content_root.add_child(_logo_title)
	var subtitle := _label("D A Y   &   N I G H T", 16, Color("bfabd9"))
	subtitle.position = Vector2(0, 178)
	subtitle.size.x = 470
	_content_root.add_child(subtitle)

	_portrait = TextureRect.new()
	_portrait.position = Vector2(125, 222)
	_portrait.size = Vector2(240, 240)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var atlas := AtlasTexture.new()
	atlas.atlas = VISUALS.DEFAULT
	atlas.region = VISUALS.idle_region(0.0)
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.texture = atlas
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_root.add_child(_portrait)
	_form_flash = ColorRect.new()
	_form_flash.name = "ElementalTransition"
	_form_flash.position = _portrait.position
	_form_flash.size = _portrait.size
	_form_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var flash_shader := Shader.new()
	flash_shader.code = "shader_type canvas_item; uniform vec4 tint:source_color = vec4(1.0); uniform float pulse = 0.0; void fragment() { float r = length(UV - vec2(0.5)); float ring = 1.0 - smoothstep(0.018, 0.045, abs(r - (0.12 + (1.0 - pulse) * 0.35))); float glow = 1.0 - smoothstep(0.0, 0.48, r); COLOR = vec4(tint.rgb, (ring * 0.5 + glow * 0.24) * pulse); }"
	var flash_material := ShaderMaterial.new()
	flash_material.shader = flash_shader
	_form_flash.material = flash_material
	_content_root.add_child(_form_flash)
	var character_name := _label(VISUALS.DISPLAY_NAME, 22, Color("fff0c9"))
	character_name.position = Vector2(70, 448)
	character_name.size = Vector2(350, 30)
	_content_root.add_child(character_name)
	_form_caption = _label("", 13, InventoryMenu.GOLD)
	_form_caption.position = Vector2(70, 480)
	_form_caption.size = Vector2(350, 24)
	_content_root.add_child(_form_caption)
	_update_showcase()

	for i in ELEMENT_PATHS.size():
		var icon := TextureRect.new()
		icon.texture = load(str(ELEMENT_PATHS[i]))
		icon.size = Vector2(36, 36)
		icon.pivot_offset = icon.size * 0.5
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = ELEMENT_BASES[i]
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content_root.add_child(icon)
		_element_icons.append(icon)
		_element_positions.append(ELEMENT_BASES[i])
		_element_phases.append(float(ELEMENT_PHASES[i]))

	var panel := PanelContainer.new()
	panel.name = "TitlePanel"
	_title_panel = panel
	panel.position = Vector2(555, 64)
	panel.size = Vector2(360, 410)
	panel.pivot_offset = panel.size * 0.5
	var panel_shadow := Panel.new()
	panel_shadow.name = "TitlePanelShadow"
	panel_shadow.position = panel.position
	panel_shadow.size = panel.size
	panel_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shadow_skin := StyleBoxFlat.new()
	shadow_skin.bg_color = Color(0.01, 0.02, 0.04, 0.0)
	shadow_skin.shadow_color = Color(0.01, 0.02, 0.04, 0.7)
	shadow_skin.shadow_size = 10
	shadow_skin.shadow_offset = Vector2(0, 6)
	shadow_skin.set_corner_radius_all(0)
	panel_shadow.add_theme_stylebox_override("panel", shadow_skin)
	_content_root.add_child(panel_shadow)
	panel.add_theme_stylebox_override("panel", ART.skin("panel-body", 24))
	_content_root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(ART.heading(_label("HÀNH TRÌNH CỦA THE UNKNOWN", 18, InventoryMenu.GOLD)))
	continue_button = _button("Tiếp tục", _continue_game)
	continue_button.name = "Continue"
	continue_button.custom_minimum_size.y = 48
	ART.style_button(continue_button)
	box.add_child(continue_button)
	new_button = _button("Chơi mới", _ask_new_game)
	new_button.name = "NewGame"
	new_button.custom_minimum_size.y = 44
	box.add_child(new_button)
	settings_button = _button("Cài đặt", _settings)
	settings_button.name = "Settings"
	settings_button.custom_minimum_size.y = 44
	box.add_child(settings_button)
	var achievements := _button("Thành tựu", _show_achievements)
	achievements.custom_minimum_size.y = 40
	box.add_child(achievements)
	if not OS.has_feature("web"):
		var divider := DashedDivider.new()
		divider.custom_minimum_size.y = 10
		box.add_child(divider)
		var quit := _button("Thoát", _ask_quit)
		quit.custom_minimum_size.y = 38
		ART.style_button(quit)
		box.add_child(quit)

	var footer_space := Control.new()
	footer_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	footer_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(footer_space)
	save_details = _label("", 11, Color("c5c6d1"))
	save_details.name = "SaveDetails"
	save_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(save_details)
	status = _label("", 11, Color("e3d8c2"))
	status.name = "MenuStatus"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(status)
	var version := _label("v0.1.0", 11, Color("9d9ab0"))
	version.position = Vector2(20, 508)
	version.size = Vector2(90, 20)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_content_root.add_child(version)
	var controls_hint := _label("LÊN / XUỐNG / WASD / D-pad  ·  Enter chọn  ·  Esc quay lại", 11, Color("c5c6d1"))
	controls_hint.position = Vector2(180, 514)
	controls_hint.size = Vector2(620, 18)
	_content_root.add_child(controls_hint)

	_build_confirmation()
	_transition = ColorRect.new()
	_transition.name = "SceneTransition"
	_transition.color = Color(0.035, 0.04, 0.08, 0.0)
	_transition.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_transition.mouse_filter = Control.MOUSE_FILTER_STOP
	_transition.hide()
	add_child(_transition)
	GameManager.scene_change_failed.connect(_start_failed)
	_refresh_continue()
	(continue_button if not continue_button.disabled else new_button).grab_focus()
	get_viewport().size_changed.connect(_layout)
	_layout()
	_animate_panel_in()

func _build_confirmation() -> void:
	confirmation_shade = ColorRect.new()
	confirmation_shade.name = "ConfirmationShade"
	confirmation_shade.color = Color(0.015, 0.01, 0.025, 0.78)
	confirmation_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirmation_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	confirmation_shade.z_index = 100
	confirmation_shade.hide()
	add_child(confirmation_shade)

	confirmation_panel = PanelContainer.new()
	confirmation_panel.name = "NewGameConfirmation"
	confirmation_panel.z_index = 101
	confirmation_panel.add_theme_stylebox_override("panel", ART.skin("panel-body", 22))
	confirmation_panel.hide()
	add_child(confirmation_panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	confirmation_panel.add_child(body)
	_confirmation_title = _label("Bắt đầu hành trình mới?", 20, Color("f6bf55"))
	_confirmation_title.name = "DialogTitle"
	_confirmation_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirmation_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var heading := SYMBOLS.heading(_confirmation_title, "warning")
	_confirmation_icon = heading.get_child(0)
	body.add_child(heading)
	body.add_child(HSeparator.new())
	var achievement_progress_margin := MarginContainer.new()
	achievement_progress_margin.add_theme_constant_override("margin_left", 4)
	achievement_progress_margin.add_theme_constant_override("margin_right", 44)
	achievement_progress_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(achievement_progress_margin)
	var achievement_progress_row := HBoxContainer.new()
	achievement_progress_row.name = "AchievementProgressRow"
	achievement_progress_row.add_theme_constant_override("separation", 8)
	achievement_progress_margin.add_child(achievement_progress_row)
	_achievement_progress_label = _label("0 / 12 đã mở", 14, Color("e4c487"))
	_achievement_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_achievement_progress_label.custom_minimum_size.x = 98
	_achievement_progress_label.hide()
	achievement_progress_row.add_child(_achievement_progress_label)
	_achievement_progress_bar = ProgressBar.new()
	_achievement_progress_bar.show_percentage = false
	_achievement_progress_bar.custom_minimum_size.y = 14
	_achievement_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var progress_track := StyleBoxFlat.new()
	progress_track.bg_color = Color("262b39")
	progress_track.border_color = Color("737b89")
	progress_track.set_border_width_all(1)
	progress_track.set_corner_radius_all(0)
	_achievement_progress_bar.add_theme_stylebox_override("background", progress_track)
	var progress_fill := StyleBoxFlat.new()
	progress_fill.bg_color = Color("d9a253")
	progress_fill.set_corner_radius_all(0)
	_achievement_progress_bar.add_theme_stylebox_override("fill", progress_fill)
	_achievement_progress_bar.hide()
	achievement_progress_row.add_child(_achievement_progress_bar)
	_achievement_percentage_label = _label("0%", 12, Color("e4c487"))
	_achievement_percentage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_achievement_percentage_label.custom_minimum_size.x = 34
	_achievement_percentage_label.hide()
	achievement_progress_row.add_child(_achievement_percentage_label)
	_achievement_scroll_frame = Control.new()
	_achievement_scroll_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_achievement_scroll_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_achievement_scroll_frame)
	_confirmation_scroll = ScrollContainer.new()
	_confirmation_scroll.name = "ConfirmationScroll"
	_confirmation_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirmation_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_confirmation_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_confirmation_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirmation_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_confirmation_scroll.follow_focus = true
	_confirmation_scroll.get_v_scroll_bar().custom_minimum_size.x = 18
	var scroll_track := StyleBoxEmpty.new()
	_confirmation_scroll.get_v_scroll_bar().add_theme_stylebox_override("scroll", scroll_track)
	var scroll_thumb := StyleBoxFlat.new()
	scroll_thumb.bg_color = Color("bd8c4e")
	scroll_thumb.border_color = Color("e4bb75")
	scroll_thumb.set_border_width_all(1)
	scroll_thumb.set_corner_radius_all(0)
	_confirmation_scroll.get_v_scroll_bar().add_theme_stylebox_override("grabber", scroll_thumb)
	var scroll_thumb_hover := StyleBoxFlat.new()
	scroll_thumb_hover.bg_color = Color("e1ae61")
	scroll_thumb_hover.border_color = Color("ffe0a0")
	scroll_thumb_hover.set_border_width_all(1)
	scroll_thumb_hover.set_corner_radius_all(0)
	_confirmation_scroll.get_v_scroll_bar().add_theme_stylebox_override("grabber_highlight", scroll_thumb_hover)
	_achievement_scroll_frame.add_child(_confirmation_scroll)
	var scroll_margin := MarginContainer.new()
	scroll_margin.add_theme_constant_override("margin_left", 4)
	scroll_margin.add_theme_constant_override("margin_right", 26)
	scroll_margin.add_theme_constant_override("margin_top", 0)
	scroll_margin.add_theme_constant_override("margin_bottom", 10)
	scroll_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_confirmation_scroll.add_child(scroll_margin)
	var scroll_content := VBoxContainer.new()
	scroll_content.add_theme_constant_override("separation", 6)
	scroll_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_content.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	scroll_margin.add_child(scroll_content)
	_confirmation_message = _label("Tiến trình hiện tại của The Unknown sẽ bị xóa vĩnh viễn và không thể khôi phục.", 16, Color("f5e6c4"))
	_confirmation_message.name = "DialogMessage"
	_confirmation_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirmation_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirmation_message.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_confirmation_message.custom_minimum_size.y = 44
	scroll_content.add_child(_confirmation_message)
	_achievement_list = VBoxContainer.new()
	_achievement_list.add_theme_constant_override("separation", 4)
	_achievement_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_achievement_list.hide()
	scroll_content.add_child(_achievement_list)
	_achievement_fade = ColorRect.new()
	_achievement_fade.name = "AchievementScrollFade"
	_achievement_fade.anchor_left = 0.0
	_achievement_fade.anchor_right = 1.0
	_achievement_fade.anchor_top = 0.82
	_achievement_fade.anchor_bottom = 1.0
	_achievement_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_achievement_fade.z_index = 2
	var fade_shader := Shader.new()
	fade_shader.code = "shader_type canvas_item; void fragment() { float fade = smoothstep(0.0, 1.0, UV.y) * 0.46; COLOR = vec4(0.035, 0.045, 0.075, fade); }"
	var fade_material := ShaderMaterial.new()
	fade_material.shader = fade_shader
	_achievement_fade.material = fade_material
	_achievement_fade.hide()
	_achievement_scroll_frame.add_child(_achievement_fade)
	_confirmation_checkpoint = _label(_checkpoint_description(), 12, Color("bcc3d4"))
	_confirmation_checkpoint.name = "CheckpointDescription"
	_confirmation_checkpoint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_confirmation_checkpoint)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	body.add_child(actions)
	confirmation_back = _button("Quay lại", _close_confirmation)
	confirmation_back.custom_minimum_size = Vector2(0, 44)
	confirmation_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirmation_start = _button("Chơi mới", _confirm_new_game)
	confirmation_start.name = "ConfirmAction"
	confirmation_start.custom_minimum_size = Vector2(0, 44)
	confirmation_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ART.style_button(confirmation_back)
	ART.style_button(confirmation_start)
	_center_confirmation_caption(confirmation_back)
	_center_confirmation_caption(confirmation_start)
	actions.add_child(confirmation_back)
	actions.add_child(confirmation_start)

func _checkpoint_description() -> String:
	if not SaveSystem.has_save():
		return "Checkpoint: chưa có tiến trình đã lưu."
	var checkpoint_id := str(GameManager.checkpoint_id)
	if checkpoint_id.is_empty():
		return "Checkpoint: điểm bắt đầu hành trình."
	var checkpoint_name := checkpoint_id.replace("_", " ")
	if checkpoint_id == "b1_start":
		checkpoint_name = "B1 · Lối vào tầng hầm"
	elif checkpoint_id == "b2_start":
		checkpoint_name = "B2 · Tầng hầm sâu"
	return "Checkpoint gần nhất: %s" % checkpoint_name

func _layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	_layout_for_viewport(viewport_size)
	# PanelContainer/ScrollContainer relayout can change the modal's minimum size
	# after it is shown. Reapply the viewport clamp after those container passes.
	if is_instance_valid(confirmation_panel) and confirmation_panel.visible:
		call_deferred("_layout_for_viewport", viewport_size)

func _layout_for_viewport(viewport: Vector2) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirmation_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirmation_shade.position = Vector2.ZERO
	var factor := minf(viewport.x / 1000.0, viewport.y / 580.0)
	_content_root.scale = Vector2.ONE * factor
	_content_root.position = (viewport - Vector2(960, 540) * factor) * 0.5
	var modal_height := 520.0 if _modal_tall else 238.0
	var modal_size := Vector2(minf(470.0, viewport.x - 28.0), minf(modal_height, viewport.y - 28.0))
	confirmation_panel.size = modal_size
	confirmation_panel.position = (viewport - modal_size) * 0.5
	queue_redraw()

func _process(delta: float) -> void:
	_elapsed += delta
	if is_instance_valid(_logo_title):
		_logo_title.modulate = Color(1.0, 0.96 + sin(_elapsed * 0.8) * 0.035, 0.88 + sin(_elapsed * 0.8) * 0.06)
	var atlas := _portrait.texture as AtlasTexture
	_update_showcase()
	atlas.region = VISUALS.idle_region(_elapsed)
	_portrait.position.y = 222.0 + sin(_elapsed * 1.6) * 3.0
	for i in _element_icons.size():
		var phase := float(ELEMENT_PHASES[i])
		var angle := phase + _elapsed * 0.36
		var center := _portrait.position + _portrait.size * 0.5
		var orbit := Vector2(cos(angle) * 122.0, sin(angle) * 82.0)
		_element_icons[i].position = center + orbit - _element_icons[i].size * 0.5
		_element_icons[i].rotation = sin(angle) * 0.12
		var selected := _showcase_index > 0 and i == (_showcase_index - 1) / 2
		_element_icons[i].modulate = Color.WHITE if selected else Color(0.65, 0.65, 0.75, 0.65)
		_element_icons[i].scale = Vector2.ONE * (1.18 if selected else 0.85)
	if is_instance_valid(_achievement_fade) and is_instance_valid(_confirmation_scroll) and is_instance_valid(_achievement_list):
		var can_scroll := _modal_tall and is_instance_valid(confirmation_panel) and confirmation_panel.visible
		var vertical_bar := _confirmation_scroll.get_v_scroll_bar()
		var remaining_scroll := maxf(0.0, vertical_bar.max_value - vertical_bar.page - _confirmation_scroll.scroll_vertical)
		_achievement_fade.visible = can_scroll and _achievement_list.visible and remaining_scroll > 1.0
	queue_redraw()

func _update_showcase() -> void:
	var index := int(_elapsed / FORM_SECONDS) % 9
	var element := "" if index == 0 else str(VISUALS.ELEMENTS[(index - 1) / 2])
	var tier := 0 if index == 0 else 1 + (index - 1) % 2
	var tint: Color = VISUALS.APPEARANCE.COLORS.get(element, InventoryMenu.GOLD)
	if index != _showcase_index:
		_showcase_index = index
		(_portrait.texture as AtlasTexture).atlas = VISUALS.sheet(element, tier)
		_form_caption.text = str(VISUALS.NAMES[element]) + (" · Bậc %d" % (tier + 1) if tier > 0 else "")
		_form_caption.modulate = tint
	var pulse := maxf(0.0, 1.0 - fmod(_elapsed, FORM_SECONDS) / 0.65)
	(_form_flash.material as ShaderMaterial).set_shader_parameter("tint", tint)
	(_form_flash.material as ShaderMaterial).set_shader_parameter("pulse", pulse)

func _ensure_menu_navigation() -> void:
	var keys := {"ui_up": KEY_W, "ui_left": KEY_A, "ui_down": KEY_S, "ui_right": KEY_D}
	var axes := {"ui_up": [JOY_AXIS_LEFT_Y, -1.0], "ui_left": [JOY_AXIS_LEFT_X, -1.0], "ui_down": [JOY_AXIS_LEFT_Y, 1.0], "ui_right": [JOY_AXIS_LEFT_X, 1.0]}
	var dpad := {"ui_up": JOY_BUTTON_DPAD_UP, "ui_left": JOY_BUTTON_DPAD_LEFT, "ui_down": JOY_BUTTON_DPAD_DOWN, "ui_right": JOY_BUTTON_DPAD_RIGHT}
	for action: String in keys.keys():
		var key_event := InputEventKey.new()
		key_event.physical_keycode = int(keys[action])
		if not InputMap.action_has_event(action, key_event): InputMap.action_add_event(action, key_event)
		var axis_event := InputEventJoypadMotion.new()
		axis_event.axis = int(axes[action][0])
		axis_event.axis_value = float(axes[action][1])
		if not InputMap.action_has_event(action, axis_event): InputMap.action_add_event(action, axis_event)
		var dpad_event := InputEventJoypadButton.new()
		dpad_event.button_index = int(dpad[action])
		if not InputMap.action_has_event(action, dpad_event): InputMap.action_add_event(action, dpad_event)

func _input(event: InputEvent) -> void:
	if _modal_tall and is_instance_valid(confirmation_panel) and confirmation_panel.visible and is_instance_valid(_confirmation_scroll) and _confirmation_scroll.get_v_scroll_bar().max_value > 0.0:
		if event.is_action_pressed("ui_down"):
			_confirmation_scroll.scroll_vertical += 42
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ui_up"):
			_confirmation_scroll.scroll_vertical -= 42
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseMotion:
		var view_size := get_viewport().get_visible_rect().size
		_pointer_parallax = (event.position / view_size - Vector2(0.5, 0.5)) * Vector2(2.0, 2.0)
func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if confirmation_panel.visible:
		_close_confirmation()
		get_viewport().set_input_as_handled()
	elif not _starting:
		_ask_quit()
		get_viewport().set_input_as_handled()

func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.025, 0.02, 0.06, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label

func _button(value: String, action: Callable) -> Button:
	var button := Button.new()
	ART.style_button(button)
	ART.infer_icon(button,value)
	button.set_meta("base_text", value)
	button.text = value
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	button.custom_minimum_size.y = 42
	button.pressed.connect(func():
		_play_ui_tone(880.0, 0.08)
		action.call())
	button.mouse_entered.connect(func(): _play_ui_tone(620.0, 0.035))
	return button


func _center_confirmation_caption(button: Button) -> void:
	var decoration := TextureRect.new()
	decoration.texture = button.icon
	decoration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	decoration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	decoration.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.icon = null
	button.add_child(decoration)
	decoration.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	decoration.offset_left = 20
	decoration.offset_right = 40
	decoration.offset_top = -10
	decoration.offset_bottom = 10

func _play_ui_tone(frequency: float, duration: float) -> void:
	var audio := AudioStreamPlayer.new()
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	var frame_count := roundi(22050.0 * duration)
	var data := PackedByteArray()
	data.resize(frame_count * 2)
	for i in frame_count:
		var envelope := 1.0 - float(i) / frame_count
		var sample := int(sin(TAU * frequency * float(i) / 22050.0) * envelope * 2600.0)
		data.encode_s16(i * 2, sample)
	wave.data = data
	audio.stream = wave
	audio.bus = "UI"
	add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()

func _refresh_continue() -> void:
	continue_button.disabled = not SaveSystem.has_save() or GameManager.has_checkpoint_conflict()
	status.text = "Chọn Chơi mới để bắt đầu." if not SaveSystem.has_save() else "Sẵn sàng tiếp tục từ checkpoint."
	continue_button.tooltip_text = "Chưa có tiến trình đã lưu." if not SaveSystem.has_save() else "Tiếp tục tại checkpoint gần nhất."
	save_details.text = _save_summary() if SaveSystem.has_save() else "Chưa có dữ liệu lưu"
	if SaveSystem.has_save() and GameManager.has_checkpoint_conflict():
		status.text = "Checkpoint chưa tương thích. Hãy chọn Chơi mới."

func _save_summary() -> String:
	var floor_name := "Checkpoint: " + _checkpoint_short_name()
	var absolute_path := ProjectSettings.globalize_path(SaveSystem.save_path)
	var modified := FileAccess.get_modified_time(absolute_path)
	if modified > 0:
		var date := Time.get_datetime_dict_from_unix_time(modified)
		return "%s\nĐã lưu %02d/%02d/%04d" % [floor_name, date.day, date.month, date.year]
	return floor_name

func _checkpoint_short_name() -> String:
	if GameManager.checkpoint_id in ["b1_start", "f1_start"]: return "B1 · Lối vào tầng hầm"
	if GameManager.checkpoint_id in ["b2_start", "f2_start"]: return "B2 · Tầng hầm sâu"
	if GameManager.checkpoint_id in ["b3_start", "f3_start"]: return "B3 · Phòng kẻ canh giữ"
	return "điểm bắt đầu" if GameManager.checkpoint_id.is_empty() else GameManager.checkpoint_id.replace("_", " ")

func _continue_game() -> void:
	if _starting or continue_button.disabled: return
	_begin_transition(GameManager.continue_game)

func _ask_new_game() -> void:
	if _starting: return
	_return_focus = get_viewport().gui_get_focus_owner()
	if SaveSystem.has_save():
		_set_confirmation_copy("Bắt đầu hành trình mới?", "Tiến trình hiện tại của The Unknown sẽ bị xóa vĩnh viễn và không thể khôi phục.", "Chơi mới", false)
		confirmation_shade.show()
		confirmation_panel.show()
		(confirmation_back as Button).grab_focus()
		_layout()
	else:
		_begin_transition(_new_game)

func _close_confirmation() -> void:
	confirmation_panel.hide()
	confirmation_shade.hide()
	if is_instance_valid(_return_focus):
		_return_focus.grab_focus()
	else:
		new_button.grab_focus()

func _confirm_new_game() -> void:
	var action := str(confirmation_panel.get_meta("action", "new_game"))
	_close_confirmation()
	match action:
		"quit": get_tree().quit()
		"new_game": _begin_transition(_new_game)

func _set_confirmation_copy(title: String, message: String, action_text: String, show_checkpoint: bool, tall: bool = false) -> void:
	if not is_instance_valid(confirmation_panel) or not is_instance_valid(_confirmation_title) or not is_instance_valid(_confirmation_message) or not is_instance_valid(_confirmation_checkpoint) or not is_instance_valid(_confirmation_scroll) or not is_instance_valid(_achievement_list) or not is_instance_valid(_achievement_fade) or not is_instance_valid(_achievement_scroll_frame) or not is_instance_valid(_achievement_progress_label) or not is_instance_valid(_achievement_progress_bar) or not is_instance_valid(_achievement_percentage_label) or not is_instance_valid(confirmation_back) or not is_instance_valid(confirmation_start):
		push_error("Title menu confirmation controls were not initialized.")
		return
	_modal_tall = tall
	# A short confirmation gets a fixed message viewport so its action row stays
	# inside the dialog. Long achievement content expands into the available area.
	_achievement_scroll_frame.custom_minimum_size.y = 0.0 if tall else 54.0
	_achievement_scroll_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL if tall else Control.SIZE_SHRINK_BEGIN
	_confirmation_message.show()
	_achievement_list.hide()
	_achievement_progress_label.hide()
	_achievement_progress_bar.hide()
	_achievement_percentage_label.hide()
	_achievement_fade.hide()
	_confirmation_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if tall else ScrollContainer.SCROLL_MODE_DISABLED
	_confirmation_scroll.scroll_vertical = 0
	_confirmation_title.text = title
	_confirmation_icon.texture = SYMBOLS.texture("trophy" if tall else "warning")
	_confirmation_message.text = message
	_confirmation_message.custom_minimum_size.y = 44.0
	_confirmation_message.add_theme_font_size_override("font_size", 16)
	_confirmation_checkpoint.visible = show_checkpoint
	confirmation_back.show()
	confirmation_back.set_meta("base_text", "Quay lại")
	confirmation_back.text = "Quay lại"
	confirmation_start.set_meta("base_text", action_text)
	confirmation_start.text = action_text
	confirmation_panel.set_meta("action", "new_game")
func _ask_quit() -> void:
	if _starting or OS.has_feature("web"): return
	_return_focus = get_viewport().gui_get_focus_owner()
	_set_confirmation_copy("Thoát trò chơi?", "Bạn có thể quay lại hành trình bất cứ lúc nào.", "Thoát", false)
	confirmation_panel.set_meta("action", "quit")
	confirmation_shade.show()
	confirmation_panel.show()
	confirmation_back.grab_focus()
	_layout()

func _achievement_entries() -> Array[Dictionary]:
	var checkpoint_id := str(GameManager.checkpoint_id)
	var flags: Dictionary = GameManager.flags
	var reached_b1 := checkpoint_id in ["b1_start", "b2_start", "b3_start", "f1_start", "f2_start", "f3_start"]
	var cleared_b1 := bool(flags.get("story_b1_clear", false))
	var reached_b2 := checkpoint_id in ["b2_start", "b3_start", "f2_start", "f3_start"] or bool(flags.get("b2_cleared", false))
	var cleared_b2 := bool(flags.get("b2_cleared", false)) or bool(flags.get("bsm2_room3", false))
	var reached_b3 := checkpoint_id in ["b3_start", "f3_start"]
	var skill_count := GameManager.unlocked_skills.size()
	var spent_ranks := 0
	for raw_rank: Variant in GameManager.skill_allocations.values():
		spent_ranks += int(raw_rank)
	var level := int(GameManager.player_level)
	var exp_count := GameManager.collected_exp_points.size()
	var chose_form := not str(GameManager.weapon_form).is_empty()
	var entries: Array[Dictionary] = [
		{"icon": "⌖", "name": "Dấu chân đầu tiên", "unlocked": reached_b1, "done": "Đã kích hoạt checkpoint Tầng 1.", "hint": "Gợi ý: Kích hoạt checkpoint ở Tầng 1."},
		{"icon": "✦", "name": "Hoàn thành Tầng 1", "unlocked": cleared_b1, "done": "Đã hoàn thành mục tiêu chính ở Tầng 1.", "hint": "Gợi ý: Hoàn thành mục tiêu chính tại Tầng 1."},
		{"icon": "⇣", "name": "Tầng hầm sâu", "unlocked": reached_b2, "done": "Đã tới checkpoint Tầng 2.", "hint": "Gợi ý: Tìm và kích hoạt checkpoint ở Tầng 2."},
		{"icon": "✧", "name": "Kẻ canh cổng", "unlocked": cleared_b2, "done": "Đã mở lối đi tiếp từ Tầng 2.", "hint": "Gợi ý: Hoàn thành mục tiêu chính tại Tầng 2."},
		{"icon": "⇧", "name": "Đường tới Tầng 3", "unlocked": reached_b3, "done": "Đã kích hoạt checkpoint Tầng 3.", "hint": "Gợi ý: Mở lối từ Tầng 2 rồi kích hoạt checkpoint Tầng 3."},
		{"icon": "❖", "name": "Chọn nguyên tố", "unlocked": chose_form, "done": "Đã chọn một nguyên tố cho vũ khí.", "hint": "Gợi ý: Mở Cây kỹ năng và chọn nguyên tố cho vũ khí."},
		{"icon": "✶", "name": "Thức tỉnh Arcana", "unlocked": skill_count >= 1, "done": "Đã mở khóa kỹ năng đầu tiên.", "hint": "Gợi ý: Dùng điểm kỹ năng để mở khóa một kỹ năng."},
		{"icon": "✚", "name": "Đầu tư nghiêm túc", "unlocked": spent_ranks >= 5, "done": "Đã phân bổ 5 điểm vào kỹ năng.", "hint": "Gợi ý: Phân bổ tổng cộng 5 điểm trong Cây kỹ năng."},
		{"icon": "Ⅲ", "name": "Vươn lên", "unlocked": level >= 3, "done": "Đã đạt Cấp 3.", "hint": "Gợi ý: Tích lũy kinh nghiệm để đạt Cấp 3."},
		{"icon": "Ⅴ", "name": "Chạm mốc mới", "unlocked": level >= 5, "done": "Đã đạt Cấp 5.", "hint": "Gợi ý: Tiếp tục tích lũy kinh nghiệm đến Cấp 5."},
		{"icon": "✷", "name": "Nhặt ký ức", "unlocked": exp_count >= 3, "done": "Đã ghi nhận 3 mốc kinh nghiệm.", "hint": "Gợi ý: Thu thập 3 mốc kinh nghiệm trong hành trình."},
		{"icon": "✹", "name": "Sưu tầm ký ức", "unlocked": exp_count >= 10, "done": "Đã ghi nhận 10 mốc kinh nghiệm.", "hint": "Gợi ý: Tiếp tục tìm các mốc kinh nghiệm ẩn."}
	]
	return entries

func _clear_achievement_cards() -> void:
	while _achievement_list.get_child_count() > 0:
		var child := _achievement_list.get_child(0)
		_achievement_list.remove_child(child)
		child.queue_free()

func _add_achievement_card(achievement: Dictionary) -> void:
	var unlocked := bool(achievement.get("unlocked", false))
	var card := PanelContainer.new()
	card.custom_minimum_size.y = 60
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("222333") if unlocked else Color("151823")
	card_style.border_color = Color("b88749") if unlocked else Color("303440")
	card_style.set_border_width_all(1)
	card_style.set_corner_radius_all(0)
	card.add_theme_stylebox_override("panel", card_style)
	_achievement_list.add_child(card)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 2)
	margin.add_theme_constant_override("margin_bottom", 2)
	card.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	margin.add_child(row)
	var icon := SYMBOLS.view(str(achievement.get("icon", "trophy")), Vector2(30, 30))
	icon.name = "AchievementIcon"
	icon.modulate = Color.WHITE if unlocked else Color(0.52, 0.55, 0.64, 0.8)
	row.add_child(icon)
	var detail := RichTextLabel.new()
	detail.bbcode_enabled = true
	detail.fit_content = true
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.scroll_active = false
	detail.selection_enabled = false
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.custom_minimum_size.y = 44
	detail.add_theme_font_size_override("normal_font_size", 14)
	var title_color := "#f4d28f" if unlocked else "#a0a5b0"
	var hint_color := "#cbc4b7" if unlocked else "#858b98"
	var description := str(achievement.get("done", "")) if unlocked else str(achievement.get("hint", ""))
	detail.text = "[b][color=%s]%s[/color][/b]\n[color=%s]%s[/color]" % [title_color, str(achievement.get("name", "")), hint_color, description]
	row.add_child(detail)
	if unlocked:
		var badge := PanelContainer.new()
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var badge_style := StyleBoxFlat.new()
		badge_style.bg_color = Color("59432a")
		badge_style.border_color = Color("c38c48")
		badge_style.set_border_width_all(1)
		badge_style.set_corner_radius_all(0)
		badge_style.content_margin_left = 4
		badge_style.content_margin_right = 4
		badge_style.content_margin_top = 2
		badge_style.content_margin_bottom = 2
		badge.add_theme_stylebox_override("panel", badge_style)
		row.add_child(badge)
		var badge_label := Label.new()
		badge_label.text = "ĐÃ MỞ"
		badge_label.add_theme_font_size_override("font_size", 9)
		badge_label.add_theme_color_override("font_color", Color("f2d28e"))
		var badge_row := HBoxContainer.new()
		badge_row.add_child(SYMBOLS.view("check", Vector2(14, 14)))
		badge_row.add_child(badge_label)
		badge.add_child(badge_row)

func _show_achievements() -> void:
	_return_focus = get_viewport().gui_get_focus_owner()
	_set_confirmation_copy("Thành tựu", "", "Đóng", false, true)
	confirmation_panel.set_meta("action", "info")
	var achievements := _achievement_entries()
	_clear_achievement_cards()
	var unlocked_count := 0
	for achievement: Dictionary in achievements:
		if bool(achievement.get("unlocked", false)):
			unlocked_count += 1
		_add_achievement_card(achievement)
	_achievement_progress_label.text = "%d / %d đã mở" % [unlocked_count, achievements.size()]
	_achievement_progress_bar.max_value = achievements.size()
	_achievement_progress_bar.value = unlocked_count
	_achievement_percentage_label.text = "%d%%" % roundi(float(unlocked_count) / float(achievements.size()) * 100.0)
	_achievement_progress_label.show()
	_achievement_progress_bar.show()
	_achievement_percentage_label.show()
	_confirmation_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	_achievement_list.show()
	_confirmation_message.hide()
	_confirmation_scroll.scroll_vertical = 0
	confirmation_shade.show()
	confirmation_panel.show()
	confirmation_back.hide()
	confirmation_start.grab_focus()
	_layout()
func _begin_transition(action: Callable) -> void:
	if _starting: return
	_starting = true
	_transition.show()
	_transition.color.a = 0.0
	var tween := create_tween()
	tween.tween_property(_transition, "color:a", 1.0, 0.42)
	await tween.finished
	action.call()
	if not GameManager.is_changing():
		_starting = false
		_transition.hide()
		_transition.color.a = 0.0

func _select_language(language: String) -> void:
	if not is_instance_valid(_language_vi): return
	_language_vi.set_pressed_no_signal(language == "VI")
	_language_en.set_pressed_no_signal(language == "EN")
	_language_vi.tooltip_text = "Tiếng Việt đang được chọn" if language == "VI" else "Chọn Tiếng Việt"
	_language_en.tooltip_text = "English · bản dịch chưa có" if language == "EN" else "Chọn English · bản dịch chưa có"
	for pair in [[_language_vi, language == "VI"], [_language_en, language == "EN"]]:
		ART.style_tab(pair[0] as Button, bool(pair[1]), 4)

func _animate_panel_in() -> void:
	if not is_instance_valid(_title_panel): return
	_title_panel.pivot_offset = _title_panel.size * 0.5
	_title_panel.scale = Vector2(0.96, 0.96)
	_title_panel.modulate.a = 0.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_title_panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_title_panel, "modulate:a", 1.0, 0.24)

func _new_game() -> void:
	GameManager.new_game()

func _settings() -> void:
	if not _starting:
		PauseMenu.open_title_settings()

func _start_failed() -> void:
	_starting = false
	_refresh_continue()

class DashedDivider extends Control:
	func _draw() -> void:
		var y := size.y * 0.5
		var x := 0.0
		while x < size.x:
			draw_line(Vector2(x, y), Vector2(minf(x + 5.0, size.x), y), Color("a86b5b"), 1.0)
			x += 9.0
