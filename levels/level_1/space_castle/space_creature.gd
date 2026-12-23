extends "manta.gd"
## The Warden commits to a fixed lane. The Eye detonates a fixed target ring.
@export_enum("Comet Warden","Nebula Eye") var creature := 0
const WARDEN := preload("comet_warden.png")
const EYE := preload("nebula_eye.png")
var _axis := Vector3.FORWARD
var _lane_center := Vector3.ZERO

func _ready() -> void:
	var sheet: Texture2D = WARDEN if creature==0 else EYE
	var cuts: Array = []
	var width := sheet.get_width()/4.0
	var height := sheet.get_height()/3.0
	for row in 3:
		for col in 4:
			cuts.append(Rect2(col*width,row*height,width,height))
	_frames = Art.frames(sheet,cuts)
	super._ready()
	sprite.pixel_size = 0.0069 if creature==0 else 0.0064
	sprite.texture = _frames[0]

func _make_mark() -> MeshInstance3D:
	if creature==1: return super._make_mark()
	_axis = (_target-global_position).slide(Vector3.UP).normalized()
	if _axis.is_zero_approx(): _axis=Vector3.FORWARD
	_lane_center = _target
	# Keep the strike inside this room and away from arrival pads.
	return Art.mark(get_parent(),_lane_center,Vector2(5.4,2.0),false,atan2(-_axis.z,_axis.x))

func _strike_contains(p: Vector3) -> bool:
	if creature==1: return super._strike_contains(p)
	var offset := (p-_lane_center).slide(Vector3.UP)
	return absf(offset.dot(_axis))<=2.7 and absf(offset.dot(_axis.cross(Vector3.UP)))<=1.0

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	# Preserve full-frame sprite scale after the base hover animation selects a cel.
	if is_instance_valid(sprite):
		sprite.pixel_size = 0.0069 if creature==0 else 0.0064
