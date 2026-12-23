extends RefCounted
## Solid bases in world metres for campaign cutouts. Width follows the ink at
## ground level. A tall drawing must not reserve its full height on the floor.
const SIZES := {
	"barrel_large": Vector3(0.88, 1.13, 0.8),
	"barrel_small_stack": Vector3(1.18, 1.6, 0.9),
	"keg_decorated": Vector3(0.96, 1.2, 0.82),
	"crates_stacked": Vector3(1.6, 1.53, 1.05),
	"box_stacked": Vector3(1.45, 1.4, 0.95),
	"bed_frame": Vector3(1.8, 1.05, 1.23),
	"table_medium": Vector3(1.68, 1.08, 0.98),
	"table_medium_tablecloth_decorated_B": Vector3(1.72, 1.1, 0.98),
	"table_long_decorated_A": Vector3(2.62, 1.2, 1.2),
	"table_long_tablecloth_decorated_A": Vector3(2.62, 1.2, 1.2),
	"table_long_decorated_C": Vector3(2.62, 1.2, 1.2),
	"table_long_broken": Vector3(2.15, 0.68, 1.0),
	"pillar_decorated": Vector3(1.32, 2.4, 1.14),
	"pillar": Vector3(1.25, 2.3, 1.08),
	"shelves": Vector3(1.78, 2.15, 0.83),
	"chair": Vector3(0.64, 0.98, 0.6),
	"stool": Vector3(0.6, 0.55, 0.55),
}


static func local_size(item: String, basis: Basis) -> Vector3:
	var size: Vector3 = SIZES[item]
	# The art always faces the camera. Compensate for the original model's
	# quarter-turn and any scale inherited from the authored room.
	if absf(basis.x.z) > absf(basis.x.x):
		size = Vector3(size.z, size.y, size.x)
	return size / basis.get_scale().abs()
