extends Node3D
## The actual door owns travel, prompt, spawn point and solid base.
const Art := preload("space_art.gd")
const ARROWS := ["→","↘","↓","↙","←","↖","↑","↗"]
@export var gravity_gate := false
var _guide: Label3D
var _player: Player
var _arch: Sprite3D
var _beacon: Label3D
var _inlay: Sprite3D
var _pulse := 0.0
var _open := false


func _ready() -> void:
	_player = get_node("../../../Player")
	_open = not get_parent().is_locked()
	# This child runs before Door._ready() decides whether to keep the interaction.
	if gravity_gate:
		get_parent().transition_enabled = _open
	_arch = Art.prop(self, "arch", Vector3.ZERO, 3.65)
	_arch.global_basis = Basis.IDENTITY
	_arch.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_beacon = _label()
	if gravity_gate:
		_beacon.text = "Tower of Gravity" if _open else "Hạ Astral Regent để mở"
	else:
		_beacon.text = "Tower of Space" if _open else "Hạ Chronos để mở"
	_beacon.position.y = 4.5
	if _open:
		_inlay = Art.prop(self,"blue",Vector3(0,0.04,-0.12),1.76)
		if not gravity_gate and not GameManager.flags.get("space_visited", false):
			_guide = _label()
			_guide.no_depth_test = true
	else:
		_arch.modulate = Color("64577a") if gravity_gate else Color("728491")
		_inlay = Art.prop(self,"seal",Vector3(0,0.56,-0.12),1.53)
		_inlay.modulate = Color("bf9dba") if gravity_gate else Color("ffd483")
		_beacon.modulate = _inlay.modulate
	_inlay.global_basis = Basis.IDENTITY
	_inlay.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_inlay.render_priority = 1


func _label() -> Label3D:
	var text := Label3D.new()
	text.font_size = 36
	text.pixel_size = 0.011
	text.outline_size = 12
	text.modulate = Color("a1faff")
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(text)
	return text


func _process(delta: float) -> void:
	var offset := global_position - _player.global_position
	offset.y = 0
	var gap := offset.length()
	# The camera looks north. Fade the foreground only where it covers the hero.
	var overlap := absf(offset.x) < 2.1 and offset.z > 0 and offset.z < 4.4
	_arch.modulate.a = move_toward(_arch.modulate.a, 0.22 if overlap else 1.0, delta * 6.0)
	_pulse += delta * 4
	_inlay.modulate.a = _arch.modulate.a * (0.82 + 0.18 * sin(_pulse))
	if not _open:
		_beacon.position.y = 6.2 if overlap else 4.5
		return
	_beacon.visible = not get_parent().get_node("InteractiveArea3D/Prompt").visible
	if not _guide:
		return
	_guide.visible = gap > 7.5 and not _player.is_talking
	if not _guide.visible:
		return
	# Go around the orchard first. The aisle east of the beds leads to the gate.
	var waypoint := global_position
	if _player.global_position.x < 47 and _player.global_position.z < 18:
		waypoint = Vector3(maxf(18, _player.global_position.x),1,17.5) if _player.global_position.z < 16 else Vector3(48,1,17)
	var heading := (waypoint - _player.global_position).slide(Vector3.UP).normalized()
	var sector := posmod(roundi(atan2(heading.z,heading.x) * 4.0 / PI), 8)
	_guide.text = "%s  Tower of Space · %d m" % [ARROWS[sector], ceili(gap)]
	_guide.global_position = _player.global_position + Vector3.UP * 1.45 + heading * (3.6 + 0.2*sin(_pulse))
