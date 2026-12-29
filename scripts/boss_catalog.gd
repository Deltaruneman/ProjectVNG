extends RefCounted
## Existing encounter identities shared by presentation and combat reward policy.
const PROFILES := {
	"res://levels/level_1/finale/author.tscn": ["CỔ THƯ", "attack", 1.8, 10.0],
	"res://levels/level_1/basement_expansion/the_void.tscn": ["THE VOID", "attack", 1.65, 10.0],
	"res://scenes/enemies/chronos/chronos.tscn": ["CHRONOS THIÊN ĐỒNG", "attack", 1.6, 11.0],
	"res://levels/level_1/orbit_art/orbit_boss.tscn": ["ORBIT", "attack", 1.7, 11.5],
	"res://scenes/enemies/castle/bringer_of_death.tscn": ["BRINGER OF DEATH", "attack", 1.8, 9.0],
	"res://scenes/enemies/castle/nightborne.tscn": ["NIGHTBORNE", "attack", 1.6, 8.0],
	"res://scenes/enemies/demon_slime/demon_slime.tscn": ["DEMON SLIME", "attack", 1.4, 10.0],
	"res://scenes/enemies/darkfairy/darkfairy.tscn": ["DARK FAIRY", "phase1_closeattack", 2.3, 10.0],
	"res://scenes/enemies/arcane/undead_executioner.tscn": ["UNDEAD EXECUTIONER", "attack", 1.6, 9.0],
	"res://scenes/enemies/arcane/necromancer.tscn": ["NECROMANCER", "attack", 1.7, 9.0],
}
static func is_boss(actor: Node) -> bool:
	return actor != null and (PROFILES.has(actor.scene_file_path) or actor.is_in_group("bosses"))
static func profile(actor: Node) -> Array:
	return PROFILES.get(actor.scene_file_path, [str(actor.name).to_upper(), "attack", 1.5, 9.0])
static func room_has_boss(room: Node) -> bool:
	if "boss" in room and is_boss(room.get("boss")): return true
	var provider = room.get("wave_spawner")
	if provider != null and provider.config != null:
		for wave in provider.config.waves:
			if wave == null: continue
			for entry in wave.entries:
				if entry != null and entry.enemy_scene != null and entry.count > 0 and PROFILES.has(entry.enemy_scene.resource_path): return true
	var container = room.get("enemies")
	if container != null:
		for child in container.get_children():
			if is_boss(child): return true
	return false

static func accent(actor: Node) -> Color:
	match actor.scene_file_path.get_file():
		"chronos.tscn": return Color("e8b466")
		"orbit_boss.tscn": return Color("b96bff")
		"bringer_of_death.tscn": return Color("b795df")
		"nightborne.tscn": return Color("7e9de5")
		"demon_slime.tscn": return Color("f5a05d")
		"undead_executioner.tscn": return Color("e76c78")
		"necromancer.tscn": return Color("79c99b")
	return Color(0.78,0.69,1.0) # Original Dark Fairy lavender.
