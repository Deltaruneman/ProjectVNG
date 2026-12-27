class_name UIFeedback
extends RefCounted
## Shared micro-interaction animations, sheen glints, pixel sparks, and fantasy UI audio.

const SAMPLE_RATE := 22050
const HOVER_DEBOUNCE_MSEC := 40
const EXP_STREAK_WINDOW_MSEC := 950
const GAMEPLAY_SOUNDS := [
	"coin_pickup", "pickup", "level_up", "heal", "cooldown_ready", "upgrade",
	"checkpoint_save", "footstep_stone", "footstep_dirt", "equip", "error",
]
const VOICE_COUNT := 12 # Eight coins, an EXP orb and simultaneous HUD cues.
static var _voices: Array[AudioStreamPlayer] = []

const SHEEN_SHADER_CODE := """
shader_type canvas_item;
uniform float progress = -0.6;
uniform vec4 tint : source_color = vec4(1.0, 0.93, 0.72, 0.28);

void fragment() {
	float diag = UV.x * 0.82 + UV.y * 0.18;
	float band = 1.0 - smoothstep(0.0, 0.14, abs(diag - progress));
	float core = 1.0 - smoothstep(0.0, 0.045, abs(diag - progress));
	float alpha = (band * 0.65 + core * 0.55) * tint.a;
	COLOR = vec4(tint.rgb, alpha);
}
"""

static var _streams: Dictionary = {}
static var _sheen_shader: Shader
static var _last_hover_msec := 0
static var _last_exp_msec := 0
static var _exp_streak := 0
static var _last_gold_msec := 0
static var _gold_streak := 0
static var _rng := RandomNumberGenerator.new()
static var _rng_ready := false


static func _ensure_rng() -> void:
	if not _rng_ready:
		_rng.randomize()
		_rng_ready = true


static func _get_sheen_shader() -> Shader:
	if _sheen_shader == null:
		_sheen_shader = Shader.new()
		_sheen_shader.code = SHEEN_SHADER_CODE
	return _sheen_shader


static func prepare_voices(owner: Node) -> void:
	# The persistent loading layer owns the nodes across stage changes.
	if not _voices.is_empty() and is_instance_valid(_voices[0]):
		return
	_voices.clear()
	for i in VOICE_COUNT:
		var audio := AudioStreamPlayer.new()
		audio.name = "FeedbackVoice%d" % i
		audio.process_mode = Node.PROCESS_MODE_ALWAYS
		owner.add_child(audio)
		_voices.append(audio)


static func play(host: Node, kind: String, pitch_scale := 1.0, volume_db := -5.0, bus := "UI") -> void:
	if not is_instance_valid(host) or not host.is_inside_tree():
		return
	var now := Time.get_ticks_msec()
	if kind == "hover":
		if now - _last_hover_msec < HOVER_DEBOUNCE_MSEC:
			return
		_last_hover_msec = now
	var stream := _sound_stream(kind)
	if stream == null:
		return
	_ensure_rng()
	var jitter := 0.035 if kind in ["hover", "tab", "pickup", "cooldown_ready"] else 0.025
	var pitch := clampf(pitch_scale * _rng.randf_range(1.0 - jitter, 1.0 + jitter), 0.5, 2.2)
	var output := bus if AudioServer.get_bus_index(bus) >= 0 else "Master"
	# A burst of coins can start on the same audio block. Leave the first cue
	# and any already playing voices untouched. Also trim overflow one-shots.
	if OS.has_feature("web") and kind in ["coin_pickup", "pickup"]:
		var overlapping := 0
		for active in _voices:
			if is_instance_valid(active) and active.playing and active.stream == stream and active.bus == output:
				overlapping += 1
		if overlapping > 0:
			volume_db += linear_to_db(1.0 / sqrt(float(overlapping + 1)))
	for voice in _voices:
		if is_instance_valid(voice) and voice.is_inside_tree() and not voice.playing:
			voice.stream = stream
			voice.volume_db = volume_db
			voice.pitch_scale = pitch
			voice.bus = output
			voice.play()
			return
	# Menu before first load and overflow keep the original one-shot path.
	var audio := AudioStreamPlayer.new()
	audio.name = "UIFeedbackAudio"
	audio.process_mode = Node.PROCESS_MODE_ALWAYS
	audio.stream = stream
	audio.volume_db = volume_db
	audio.pitch_scale = pitch
	audio.bus = output
	audio.ready.connect(audio.play, CONNECT_ONE_SHOT)
	audio.finished.connect(audio.queue_free, CONNECT_ONE_SHOT)
	host.get_tree().root.add_child.call_deferred(audio)


static func play_exp_pickup(host: Node) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_exp_msec <= EXP_STREAK_WINDOW_MSEC:
		_exp_streak = mini(_exp_streak + 1, 8)
	else:
		_exp_streak = 0
	_last_exp_msec = now
	var pitch := 1.0 + float(_exp_streak) * 0.06
	play(host, "pickup", pitch, -6.5, "SFX")


static func play_gold_pickup(host: Node) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_gold_msec <= EXP_STREAK_WINDOW_MSEC:
		_gold_streak = mini(_gold_streak + 1, 8)
	else:
		_gold_streak = 0
	_last_gold_msec = now
	var pitch := 1.0 + float(_gold_streak) * 0.055
	play(host, "coin_pickup", pitch, -5.5, "SFX")


static func attach_button(button: BaseButton, options: Dictionary = {}) -> void:
	if not is_instance_valid(button):
		return
	var click_sound := str(options.get("click_sound", button.get_meta(&"ui_click_sound", "confirm")))
	var hover_scale := float(options.get("hover_scale", button.get_meta(&"ui_hover_scale", 1.03)))
	var press_scale := float(options.get("press_scale", button.get_meta(&"ui_press_scale", 0.965)))
	var enable_sheen := bool(options.get("sheen", button.get_meta(&"ui_enable_sheen", true)))
	var spark_on_click := bool(options.get("spark", button.get_meta(&"ui_spark_on_click", false)))
	var silent_hover := bool(options.get("silent_hover", button.get_meta(&"ui_silent_hover", false)))
	button.set_meta(&"ui_click_sound", click_sound)
	button.set_meta(&"ui_hover_scale", hover_scale)
	button.set_meta(&"ui_press_scale", press_scale)
	button.set_meta(&"ui_enable_sheen", enable_sheen)
	button.set_meta(&"ui_spark_on_click", spark_on_click)
	button.set_meta(&"ui_silent_hover", silent_hover)
	if enable_sheen:
		_ensure_sheen(button)
	if button.has_meta(&"ui_feedback_attached"):
		return
	button.set_meta(&"ui_feedback_attached", true)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pivot_offset = button.size * 0.5
	button.resized.connect(func() -> void:
		if is_instance_valid(button):
			button.pivot_offset = button.size * 0.5)
	button.mouse_entered.connect(_on_button_highlight.bind(button, true))
	button.mouse_exited.connect(_on_button_highlight.bind(button, false))
	button.focus_entered.connect(_on_button_highlight.bind(button, true))
	button.focus_exited.connect(_on_button_highlight.bind(button, false))
	button.button_down.connect(_on_button_press.bind(button, true))
	button.button_up.connect(_on_button_press.bind(button, false))
	button.pressed.connect(_on_button_clicked.bind(button))


static func _ensure_sheen(control: Control) -> ColorRect:
	var existing := control.get_node_or_null("UISheen") as ColorRect
	if existing != null:
		return existing
	var sheen := ColorRect.new()
	sheen.name = "UISheen"
	sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = _get_sheen_shader()
	material.set_shader_parameter("progress", -0.6)
	sheen.material = material
	control.add_child(sheen)
	return sheen


static func play_sheen(control: Control, tint := Color(1.0, 0.93, 0.72, 0.3), duration := 0.34) -> void:
	if not is_instance_valid(control) or not control.is_inside_tree():
		return
	var sheen := _ensure_sheen(control)
	var material := sheen.material as ShaderMaterial
	if material == null:
		return
	material.set_shader_parameter("tint", tint)
	if sheen.has_meta(&"sheen_tween"):
		var old_tween: Variant = sheen.get_meta(&"sheen_tween")
		if old_tween is Tween and is_instance_valid(old_tween):
			old_tween.kill()
	material.set_shader_parameter("progress", -0.35)
	var tween := sheen.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_method(func(val: float) -> void:
		if is_instance_valid(material):
			material.set_shader_parameter("progress", val),
		-0.35, 1.35, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	sheen.set_meta(&"sheen_tween", tween)


static func _on_button_highlight(button: BaseButton, entered: bool) -> void:
	if not is_instance_valid(button) or not button.is_inside_tree():
		return
	if button.disabled:
		if not entered:
			_tween_button_scale(button, Vector2.ONE, 0.1, Tween.TRANS_QUAD)
		return
	var active := entered or button.is_hovered() or button.has_focus()
	if entered:
		if not bool(button.get_meta(&"ui_silent_hover", false)):
			play(button, "hover", 1.0, -9.5)
		if bool(button.get_meta(&"ui_enable_sheen", true)):
			play_sheen(button)
	var target := Vector2.ONE * float(button.get_meta(&"ui_hover_scale", 1.03)) if active else Vector2.ONE
	_tween_button_scale(button, target, 0.09 if active else 0.12, Tween.TRANS_BACK if active else Tween.TRANS_QUAD)


static func _on_button_press(button: BaseButton, down: bool) -> void:
	if not is_instance_valid(button) or not button.is_inside_tree() or button.disabled:
		return
	if down:
		var press_scale := float(button.get_meta(&"ui_press_scale", 0.965))
		_tween_button_scale(button, Vector2.ONE * press_scale, 0.045, Tween.TRANS_QUAD)
	else:
		var active := button.is_hovered() or button.has_focus()
		var target := Vector2.ONE * float(button.get_meta(&"ui_hover_scale", 1.03)) if active else Vector2.ONE
		_tween_button_scale(button, target, 0.14, Tween.TRANS_BACK)


static func _on_button_clicked(button: BaseButton) -> void:
	if not is_instance_valid(button) or not button.is_inside_tree():
		return
	var click_sound := str(button.get_meta(&"ui_click_sound", "confirm"))
	if not click_sound.is_empty():
		play(button, click_sound, 1.0, -5.5)
	if bool(button.get_meta(&"ui_spark_on_click", false)):
		spawn_ui_spark(button)


static func _tween_button_scale(button: Control, target: Vector2, duration: float, trans: Tween.TransitionType) -> void:
	button.pivot_offset = button.size * 0.5
	if button.has_meta(&"ui_scale_tween"):
		var old_tween: Variant = button.get_meta(&"ui_scale_tween")
		if old_tween is Tween and is_instance_valid(old_tween):
			old_tween.kill()
	var tween := button.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(button, "scale", target, duration).set_trans(trans).set_ease(Tween.EASE_OUT)
	button.set_meta(&"ui_scale_tween", tween)


static func animate_panel_in(panel: Control, duration := 0.22, start_scale_ratio := 0.94) -> Tween:
	if not is_instance_valid(panel) or not panel.is_inside_tree():
		return null
	if panel.has_meta(&"ui_panel_tween"):
		var old_tween: Variant = panel.get_meta(&"ui_panel_tween")
		if old_tween is Tween and is_instance_valid(old_tween):
			old_tween.kill()
	var target_scale: Vector2 = panel.get_meta(&"ui_target_scale", panel.scale)
	if target_scale.length_squared() < 0.0001:
		target_scale = Vector2.ONE
	var target_pos: Vector2 = panel.get_meta(&"ui_target_pos", panel.position)
	panel.set_meta(&"ui_target_scale", target_scale)
	panel.set_meta(&"ui_target_pos", target_pos)
	panel.modulate.a = 0.0
	var use_zero_pivot := panel.pivot_offset.is_zero_approx()
	var apply_zoom := func(ratio: float) -> void:
		if not is_instance_valid(panel):
			return
		panel.scale = target_scale * ratio
		if use_zero_pivot:
			panel.position = target_pos + panel.size * target_scale * (1.0 - ratio) * 0.5
	apply_zoom.call(start_scale_ratio)
	var tween := panel.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	tween.tween_method(apply_zoom, start_scale_ratio, 1.0, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "modulate:a", 1.0, duration * 0.78).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	panel.set_meta(&"ui_panel_tween", tween)
	return tween


static func sync_panel_target_scale(panel: Control) -> void:
	if is_instance_valid(panel):
		if panel.has_meta(&"ui_panel_tween"):
			var old_tween: Variant = panel.get_meta(&"ui_panel_tween")
			if old_tween is Tween and is_instance_valid(old_tween):
				old_tween.kill()
		panel.modulate.a = 1.0
		panel.set_meta(&"ui_target_scale", panel.scale)
		panel.set_meta(&"ui_target_pos", panel.position)


static func reset_modal_animation(shade: ColorRect, panel: Control) -> void:
	if is_instance_valid(shade):
		if shade.has_meta(&"ui_shade_tween"):
			var old_shade_tween: Variant = shade.get_meta(&"ui_shade_tween")
			if old_shade_tween is Tween and is_instance_valid(old_shade_tween):
				old_shade_tween.kill()
		if shade.has_meta(&"ui_shade_alpha"):
			shade.color.a = float(shade.get_meta(&"ui_shade_alpha"))
	if is_instance_valid(panel):
		if panel.has_meta(&"ui_panel_tween"):
			var old_tween: Variant = panel.get_meta(&"ui_panel_tween")
			if old_tween is Tween and is_instance_valid(old_tween):
				old_tween.kill()
		panel.modulate.a = 1.0
		if panel.has_meta(&"ui_target_scale"):
			panel.scale = panel.get_meta(&"ui_target_scale")
		if panel.has_meta(&"ui_target_pos"):
			panel.position = panel.get_meta(&"ui_target_pos")


static func animate_modal_in(shade: ColorRect, panel: Control, duration := 0.22) -> void:
	if is_instance_valid(shade) and shade.is_inside_tree():
		if shade.has_meta(&"ui_shade_tween"):
			var old_shade_tween: Variant = shade.get_meta(&"ui_shade_tween")
			if old_shade_tween is Tween and is_instance_valid(old_shade_tween):
				old_shade_tween.kill()
		var target_alpha := float(shade.get_meta(&"ui_shade_alpha", shade.color.a))
		shade.set_meta(&"ui_shade_alpha", target_alpha)
		shade.color.a = 0.0
		var shade_tween := shade.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		shade_tween.tween_property(shade, "color:a", target_alpha, duration * 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		shade.set_meta(&"ui_shade_tween", shade_tween)
	if is_instance_valid(panel) and panel.is_inside_tree():
		sync_panel_target_scale(panel)
		animate_panel_in(panel, duration, 0.92)


static func animate_content_fade(container: Control, duration := 0.16) -> void:
	if not is_instance_valid(container) or not container.is_inside_tree():
		return
	if container.has_meta(&"ui_fade_tween"):
		var old_tween: Variant = container.get_meta(&"ui_fade_tween")
		if old_tween is Tween and is_instance_valid(old_tween):
			old_tween.kill()
	container.modulate.a = 0.0
	var tween := container.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(container, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	container.set_meta(&"ui_fade_tween", tween)


static func spawn_ui_spark(target: Control, color := Color("ffe5a1"), upgraded := false) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return
	var id := "ui/skill-upgrade" if upgraded else "ui/skill-select"
	var frames := preload("res://scenes/player/battle_vfx.gd")._load_pixelfx_frames(id)
	if frames == null:
		return
	var overlay := CanvasLayer.new()
	overlay.name = "UISparkOverlay"
	overlay.layer = 190
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	var sprite := AnimatedSprite2D.new()
	sprite.process_mode = Node.PROCESS_MODE_ALWAYS
	sprite.sprite_frames = frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.modulate = color
	sprite.speed_scale = 2.2 if upgraded else 3.2
	var rect := target.get_global_rect()
	var tex := frames.get_frame_texture("default", 0)
	var span := clampf(minf(rect.size.x, rect.size.y) * (2.2 if upgraded else 1.5), 42.0, 140.0)
	sprite.scale = Vector2.ONE * span / maxf(tex.get_width() if tex != null else 64.0, 1.0)
	sprite.position = rect.get_center()
	overlay.add_child(sprite)
	sprite.animation_finished.connect(overlay.queue_free, CONNECT_ONE_SHOT)
	sprite.ready.connect(sprite.play.bind("default"), CONNECT_ONE_SHOT)
	target.get_tree().root.add_child.call_deferred(overlay)


static func _sound_stream(kind: String) -> AudioStreamWAV:
	if _streams.has(kind):
		return _streams[kind] as AudioStreamWAV
	var stream: AudioStreamWAV = null
	match kind:
		"hover":
			stream = _synth_notes([[540.0, 0.0, 0.045, 0.24], [1080.0, 0.0, 0.032, 0.09]], 0.05)
		"confirm":
			stream = _synth_notes([
				[587.33, 0.0, 0.075, 0.34], [1174.66, 0.0, 0.05, 0.12],
				[880.0, 0.038, 0.11, 0.36], [1760.0, 0.038, 0.075, 0.11],
			], 0.16)
		"cancel":
			stream = _synth_notes([
				[466.16, 0.0, 0.06, 0.28],
				[329.63, 0.032, 0.085, 0.30], [659.25, 0.032, 0.05, 0.08],
			], 0.13)
		"tab":
			stream = _synth_notes([
				[659.25, 0.0, 0.05, 0.26],
				[987.77, 0.022, 0.065, 0.20],
			], 0.095)
		"equip":
			stream = _synth_notes([
				[523.25, 0.0, 0.055, 0.30],
				[783.99, 0.028, 0.07, 0.32],
				[1046.5, 0.055, 0.09, 0.22],
			], 0.16)
		"upgrade":
			stream = _synth_notes([
				[523.25, 0.0, 0.12, 0.28],
				[659.25, 0.05, 0.14, 0.28],
				[783.99, 0.10, 0.16, 0.30],
				[1046.5, 0.15, 0.22, 0.34], [2093.0, 0.15, 0.14, 0.10],
			], 0.39)
		"error":
			stream = _synth_notes([
				[210.0, 0.0, 0.055, 0.34], [315.0, 0.0, 0.04, 0.14],
				[165.0, 0.065, 0.085, 0.34], [247.5, 0.065, 0.055, 0.12],
			], 0.16)
		"pickup":
			stream = _synth_notes([
				[783.99, 0.0, 0.09, 0.30],
				[1567.98, 0.0, 0.07, 0.14],
				[1174.66, 0.025, 0.10, 0.24],
			], 0.135)
		"coin_pickup":
			stream = _synth_notes([
				[987.77, 0.0, 0.065, 0.30],
				[1975.53, 0.0, 0.045, 0.14],
				[1318.51, 0.032, 0.11, 0.34],
				[2637.02, 0.032, 0.085, 0.15],
			], 0.16)
		"cooldown_ready":
			stream = _synth_notes([
				[987.77, 0.0, 0.075, 0.20],
				[1479.98, 0.024, 0.095, 0.18],
			], 0.13)
		"heal":
			stream = _synth_notes([
				[440.0, 0.0, 0.12, 0.24],
				[554.37, 0.045, 0.14, 0.24],
				[659.25, 0.09, 0.17, 0.28], [1318.5, 0.09, 0.11, 0.09],
			], 0.28)
		"level_up":
			stream = _synth_notes([
				[392.0, 0.0, 0.15, 0.28],
				[523.25, 0.06, 0.18, 0.30],
				[659.25, 0.12, 0.20, 0.32],
				[783.99, 0.18, 0.24, 0.32],
				[1046.5, 0.24, 0.34, 0.36], [1567.98, 0.24, 0.26, 0.14],
			], 0.60)
		"checkpoint_save":
			# Ethereal Ori Spirit-Well inspired harmonic bloom: warm fifth bed + ascending crystalline arpeggio.
			stream = _synth_notes([
				[261.63, 0.0, 0.82, 0.16],
				[392.00, 0.0, 0.78, 0.18],
				[523.25, 0.0, 0.68, 0.26], [1046.50, 0.0, 0.42, 0.10],
				[783.99, 0.075, 0.65, 0.24], [1567.98, 0.075, 0.38, 0.09],
				[987.77, 0.155, 0.62, 0.22],
				[1174.66, 0.235, 0.64, 0.24], [2349.32, 0.235, 0.32, 0.07],
				[1567.98, 0.32, 0.72, 0.26], [3135.96, 0.32, 0.34, 0.06],
			], 1.08)
		"footstep_stone":
			stream = _synth_footstep(145.0, 0.38, 0.055, 7001)
		"footstep_dirt":
			stream = _synth_footstep(105.0, 0.55, 0.065, 7009)
		_:
			return null
	_streams[kind] = stream
	return stream


static func _synth_footstep(base_freq: float, grit: float, duration: float, seed_val: int) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = SAMPLE_RATE
	var total_frames := maxi(1, roundi(SAMPLE_RATE * duration))
	var data := PackedByteArray()
	data.resize(total_frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lp := 0.0
	for i in total_frames:
		var t := float(i) / float(SAMPLE_RATE)
		var progress := float(i) / float(total_frames)
		var env := pow(maxf(0.0, 1.0 - progress), 2.4)
		var thump := sin(TAU * base_freq * (1.0 - progress * 0.45) * t) * 0.52
		var noise := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, noise, 0.22)
		var sample := clampf((thump + lp * grit) * env, -0.95, 0.95)
		data.encode_s16(i * 2, roundi(sample * 11000.0))
	wave.data = data
	return wave


static func _synth_notes(notes: Array, total_duration: float) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = SAMPLE_RATE
	var total_frames := maxi(1, roundi(SAMPLE_RATE * total_duration))
	var buffer := PackedFloat32Array()
	buffer.resize(total_frames)
	for note: Array in notes:
		var freq := float(note[0])
		var start_sec := float(note[1])
		var dur_sec := float(note[2])
		var amp := float(note[3])
		var start_idx := clampi(roundi(start_sec * SAMPLE_RATE), 0, total_frames - 1)
		var note_frames := maxi(1, roundi(dur_sec * SAMPLE_RATE))
		var end_idx := mini(total_frames, start_idx + note_frames)
		var attack_frames := maxi(1, roundi(0.004 * SAMPLE_RATE))
		for i in range(start_idx, end_idx):
			var local_i := i - start_idx
			var t := float(local_i) / float(SAMPLE_RATE)
			var progress := float(local_i) / float(note_frames)
			var attack := minf(1.0, float(local_i) / float(attack_frames))
			var decay := pow(maxf(0.0, 1.0 - progress), 1.85)
			var sample := sin(TAU * freq * t) + 0.18 * sin(TAU * freq * 2.0 * t)
			buffer[i] += sample * attack * decay * amp
	var data := PackedByteArray()
	data.resize(total_frames * 2)
	for i in total_frames:
		var clamped := clampf(buffer[i], -0.95, 0.95)
		data.encode_s16(i * 2, roundi(clamped * 14500.0))
	wave.data = data
	return wave
