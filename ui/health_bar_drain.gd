extends Control
## Unified gradual HP depletion + damage lag trail matching PlayerHUD & ArcanaMeter.

const TWEEN_TIME := 0.2
const TRAIL_HOLD := 0.18
const TRAIL_LERP_SPEED := 5.2
const FLASH_DECAY := 3.2
const TRAIL_COLOR := Color("ffe8b8", 0.88)
const FLASH_COLOR := Color("fff2db")

var _bar: Range
var _tween: Tween
var _initialized := false
var _last_health := -1.0
var _last_max := -1.0
var _trail_ratio := 1.0
var _trail_hold := 0.0
var _flash_alpha := 0.0


static func attach(bar: Range):
	var existing := bar.get_node_or_null("HealthBarDrain")
	if existing != null:
		return existing
	var drain = load("res://ui/health_bar_drain.gd").new()
	drain.name = "HealthBarDrain"
	bar.add_child(drain)
	return drain


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_bar = get_parent() as Range
	if _bar != null:
		_bar.value_changed.connect(_on_bar_value_changed)
		_bar.changed.connect(queue_redraw)
		_bar.resized.connect(queue_redraw)
		_trail_ratio = _bar.ratio


func sync(current: float, maximum: float, animate: bool = true) -> void:
	if _bar == null:
		_bar = get_parent() as Range
	if _bar == null:
		return
	var clamped_max := maxf(maximum, 0.01)
	var clamped_current := clampf(current, 0.0, clamped_max)
	if not _initialized or not animate or not is_equal_approx(_last_max, clamped_max):
		_initialized = true
		_last_max = clamped_max
		_last_health = clamped_current
		if is_instance_valid(_tween):
			_tween.kill()
		_bar.max_value = clamped_max
		_bar.value = clamped_current
		_trail_ratio = _bar.ratio
		_trail_hold = 0.0
		_flash_alpha = 0.0
		queue_redraw()
		return
	if is_equal_approx(_last_health, clamped_current):
		return
	var previous := _last_health
	_last_health = clamped_current
	_bar.max_value = clamped_max
	if clamped_current < previous - 0.001:
		_trail_ratio = maxf(_trail_ratio, _bar.ratio)
		_trail_hold = TRAIL_HOLD
		_flash_alpha = maxf(_flash_alpha, 0.85)
	else:
		_trail_ratio = maxf(_trail_ratio, clamped_current / clamped_max)
		_trail_hold = 0.0
	if is_instance_valid(_tween):
		_tween.kill()
	if is_inside_tree():
		_tween = create_tween()
		_tween.tween_property(_bar, "value", clamped_current, TWEEN_TIME)
	else:
		_bar.value = clamped_current
	queue_redraw()


func _on_bar_value_changed(_value: float) -> void:
	if _bar == null:
		return
	var current := _bar.ratio
	if current >= _trail_ratio:
		_trail_ratio = current
		_trail_hold = 0.0
	else:
		_trail_hold = TRAIL_HOLD
	queue_redraw()


func _process(delta: float) -> void:
	if _bar == null:
		return
	var dirty := false
	var current_ratio := _bar.ratio
	if _trail_ratio > current_ratio + 0.001:
		if _trail_hold > 0.0:
			_trail_hold = maxf(0.0, _trail_hold - delta)
		else:
			_trail_ratio = lerpf(_trail_ratio, current_ratio, minf(1.0, delta * TRAIL_LERP_SPEED))
			if _trail_ratio - current_ratio < 0.002:
				_trail_ratio = current_ratio
		dirty = true
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * FLASH_DECAY)
		dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	if _bar == null or size.x <= 4.0 or size.y <= 4.0:
		return
	var pad_x := 2.0
	var pad_y := 2.0
	var inner_h := maxf(1.0, size.y - pad_y * 2.0)
	var current_ratio := clampf(_bar.ratio, 0.0, 1.0)
	var fill_end := clampf(size.x * current_ratio, pad_x, size.x - pad_x)
	if _trail_ratio > current_ratio + 0.002:
		var trail_end := clampf(size.x * clampf(_trail_ratio, 0.0, 1.0), pad_x, size.x - pad_x)
		if trail_end > fill_end + 0.25:
			draw_rect(Rect2(fill_end, pad_y, trail_end - fill_end, inner_h), TRAIL_COLOR)
	if _flash_alpha > 0.01 and fill_end > pad_x + 0.25:
		draw_rect(Rect2(pad_x, pad_y, fill_end - pad_x, inner_h), Color(FLASH_COLOR, _flash_alpha * 0.45))
