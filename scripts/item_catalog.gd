extends RefCounted
## Item definitions and tuning live here.
const ROOT := "res://assets/sprites/item/"
const RAVEN := ROOT + "RavenmoreIconPack2023/RavenmoreIconPack2023/128/"
const SHEET := ROOT + "weapons/fantasy_weapons_pack1_noglow.png"
const GLOW_SHEET := ROOT + "weapons/fantasy_epicweapons_pack1_nobg.png"
const EVOLVED_ART := "res://assets/items/equipment_evolution_v1/"
const EVOLUTION_NAMES := {
	"sword": ["Kiếm Lôi Văn", "Kiếm Thiên Lôi"],
	"axe": ["Rìu Sương Lam", "Rìu Băng Vương"],
	"spear": ["Thương Hồng Diệm", "Thương Nhật Viêm"],
	"dagger": ["Dao Phong Vũ", "Dao Thiên Phong"],
}
const ENCHANTS := {
	"sharpness": {"name": "Sắc bén", "text": "+10 sát thương mỗi cấp", "max": 3},
	"critical": {"name": "Chí mạng", "text": "+10% tỉ lệ chí mạng mỗi cấp", "max": 3},
	"vampirism": {"name": "Hút máu", "text": "20% mỗi cấp hồi 10 HP khi trúng địch", "max": 3},
	"haste": {"name": "Nhanh nhẹn", "text": "Giảm 1 giây hồi chiêu skill mỗi cấp", "max": 3},
	"reach": {"name": "Vươn xa", "text": "+10% tầm đánh/bắn mỗi cấp", "max": 3},
	"impact": {"name": "Chấn động", "text": "Đòn vũ khí làm khựng 0.1 giây mỗi cấp", "max": 3},
	"resonance": {"name": "Cường hóa cộng hưởng", "text": "+10 sát thương skill cùng hệ mỗi cấp", "max": 3, "elemental": true},
	"affliction": {"name": "Dư âm nguyên tố", "text": "+1 giây hiệu ứng nguyên tố mỗi cấp", "max": 3, "elemental": true},
}
const SLOTS := {"main": "Vũ khí", "consumable": "Tiêu hao", "armor": "Giáp", "charm": "Bùa", "material": "Nguyên liệu", "quest": "Nhiệm vụ"}
const WEAPON_ELEMENTS := {"sword": "lightning", "axe": "ice", "spear": "fire", "dagger": "wind"}
const ELEMENTS := {"wind": "Phong", "fire": "Hỏa", "ice": "Băng", "lightning": "Lôi"}

static var _definitions: Dictionary = {}

static func definitions() -> Dictionary:
	if not _definitions.is_empty():
		return _definitions
	var items := {
		"dark_fairy_cell_key": {"name": "Chìa khóa phòng giam", "slot": "quest", "sellable": false,
			"texture_path": "res://assets/npc/expansion_v1/escaped_prisoner/props/prison_key.png", "description": "Mở lồng tù nhân ở phòng spawn Basement 3."},
		"moon_herb": {"name": "Nguyệt thảo", "slot": "material", "night_only": true, "texture_path": "res://assets/vendor/free_pixel_farm_crops/crops/x1/spinach/spinach_stage4_harvest.png", "description": "Nguyên liệu trong rương của phòng vào lần đầu ban đêm. Kết hợp 1 Dứa tại bàn chế thuốc để nhận 2 Bình hồi phục; có thể bán cho thương nhân."},
		"starter_blade": {"name": "Kiếm cũ", "slot": "main", "legacy": true, "unlimited_enchants": true, "texture_path": "res://assets/models/objects/item4.png", "description": "Kiếm khởi đầu với hình gốc. Không có hệ riêng. Không giới hạn số dòng hay cấp enchant; vẫn tiêu SP theo cấp."},
		"bow": {"name": "Cung săn", "slot": "offhand", "icon": "BowT1", "projectile_icon": "SpearT1", "description": "Bắn một mũi tên theo tâm ngắm. Không có hệ riêng; nâng cấp skill 1 truyền nguyên tố đang dùng."},
		"throwing_knife": {"name": "Dao ném", "slot": "offhand", "icon": "DaggerT1", "projectile_icon": "DaggerT1", "description": "Ném dao theo tâm ngắm. Không có hệ riêng; nâng cấp skill 1 truyền nguyên tố đang dùng."},
		"armor": {"name": "Giáp Hộ Vệ", "short_name": "Hộ Vệ", "slot": "armor", "health": 2, "cooldown_reduction": 0.25, "short_stats": "+20 HP · Hồi chiêu -0,25s", "texture_path": EVOLVED_ART + "armor_guard.png", "description": "+20 HP tối đa, giảm 0,25 giây hồi kỹ năng. Trang bị không hồi HP."},
		"armor_light": {"name": "Giáp Lữ Hành", "short_name": "Lữ Hành", "slot": "armor", "health": 1, "movement_speed_bonus": 0.5, "short_stats": "+10 HP · +0,5 m/s", "texture_path": EVOLVED_ART + "armor_light.png", "description": "+10 HP tối đa, +0,5 m/s tốc độ di chuyển. Trang bị không hồi HP."},
		"armor_heavy": {"name": "Giáp Thành Đồng", "short_name": "Thành Đồng", "slot": "armor", "health": 3, "short_stats": "+30 HP", "texture_path": EVOLVED_ART + "armor_heavy.png", "description": "+30 HP tối đa. Trang bị không hồi HP."},
		"charm": {"name": "Bùa ma pháp", "slot": "charm", "texture_path": "res://assets/vendor/32x32_rpg_animated_free_pack_v2/static/runes/arcane_rune.png", "description": "+10 sát thương kỹ năng nguyên tố.", "skill_damage_bonus": 1},
		"amber_rune": {"name": "Bùa hỏa ngục", "slot": "charm", "texture_path": "res://assets/vendor/32x32_rpg_animated_free_pack_v2/static/runes/amber_rune.png", "description": "Thiêu đốt gây 5 sát thương mỗi giây trong 1 giây; không cộng dồn sát thương cháy.", "burn_damage_bonus": 1},
		"binding_rune": {"name": "Bùa trói buộc", "slot": "charm", "texture_path": "res://assets/vendor/32x32_rpg_animated_free_pack_v2/static/runes/binding_rune.png", "description": "+1 giây làm chậm, đóng băng và choáng.", "control_duration_bonus": 1.0},
		"blood_rune": {"name": "Bùa xích huyết", "slot": "charm", "texture_path": "res://assets/vendor/32x32_rpg_animated_free_pack_v2/static/runes/blood_rune.png", "description": "Mỗi đòn có 10% cơ hội hồi 10 HP.", "heal_on_hit_chance": 0.1},
		"brimstone_rune": {"name": "Bùa Brimstone", "slot": "charm", "texture_path": "res://assets/vendor/32x32_rpg_animated_free_pack_v2/static/runes/brimstone_rune.png", "description": "Khi chết, hồi sinh ngay tại chỗ với 20 HP và được bảo vệ 1,5 giây. Bùa bị phá hủy sau khi dùng.", "respawn_health": 2, "consume_on_death": true},
		"sky_rune": {"name": "Bùa trời cao", "slot": "charm", "texture_path": "res://assets/vendor/32x32_rpg_animated_free_pack_v2/static/runes/sky_rune.png", "description": "+0,5 m/s tốc độ di chuyển.", "movement_speed_bonus": 0.5},
		"time_rune": {"name": "Bùa thời gian", "slot": "charm", "texture_path": "res://assets/vendor/32x32_rpg_animated_free_pack_v2/static/runes/time_rune.png", "description": "Giảm 1 giây hồi chiêu skill.", "cooldown_reduction": 1.0},
		"healing_potion": {"name": "Bình hồi phục", "slot": "consumable", "description": "Hồi đầy HP. Điều chế tại NPC Garden.",
			"texture_path": "res://assets/vendor/32x32_rpg_animated_free_pack_v2/spritesheet/potions/great_health_potion_icon.tres"},
		"protection_potion": {"name": "Bình hộ mệnh", "slot": "consumable", "description": "Tạo khiên bằng 50% HP hiện tại, làm tròn lên. Khiên tồn tại 8 giây hoặc đến khi vỡ.",
			"texture_path": "res://assets/vendor/32x32_rpg_animated_free_pack_v2/spritesheet/potions/oasis_elixir_icon.tres"},
		"strength_potion": {"name": "Bình cường lực", "slot": "consumable", "description": "Nhân đôi sát thương đòn đánh thường trong 8 giây.",
			"texture_path": "res://assets/vendor/32x32_rpg_animated_free_pack_v2/spritesheet/potions/dragonfire_potion_icon.tres"},
		"venom_potion": {"name": "Bình độc lan", "slot": "consumable", "description": "Gán vào ô Q để ném. Khi vỡ, bình tạo vùng độc trong 8 giây, ảnh hưởng cả The Unknown.",
			"texture_path": "res://assets/vendor/32x32_rpg_animated_free_pack_v2/spritesheet/potions/venom_potion_icon.tres"},
	}
	# Prototype catalog only: no drop rates or final balance implied.
	var archetypes := {
		"sword": {"name": "Kiếm", "cell": Vector2i(0, 3), "bonus": 0, "tempo": 1.0, "reach": 1.0, "width": 1.0, "crit": 0.15, "effect": "Cân bằng; 15% chí mạng."},
		"axe": {"name": "Rìu", "cell": Vector2i(1, 1), "bonus": 2, "tempo": 0.7, "reach": 1.2, "width": 1.5, "crit": 0.0, "effect": "+20 sát thương; vung chậm, vùng đánh rộng, đẩy lùi mạnh."},
		"spear": {"name": "Thương", "cell": Vector2i(5, 0), "bonus": 1, "tempo": 0.9, "reach": 1.9, "width": 0.7, "crit": 0.0, "effect": "+10 sát thương; đâm xa, vùng đánh hẹp."},
		"dagger": {"name": "Dao găm", "cell": Vector2i(3, 2), "bonus": 0, "tempo": 1.6, "reach": 0.8, "width": 0.8, "crit": 0.25, "effect": "Đánh nhanh; 25% chí mạng, tầm ngắn."},
	}
	for kind: String in archetypes:
		var data: Dictionary = archetypes[kind].duplicate()
		var element := str(WEAPON_ELEMENTS[kind])
		data.slot = "main"
		data.kind = kind
		data.resonance = element
		data.name += " · " + str(ELEMENTS[element])
		data.description = str(data.effect) + " Cộng hưởng cố định: " + str(ELEMENTS[element]) + ". +20 sát thương kỹ năng cùng nguyên tố."
		items[kind] = data
	_definitions = items
	return _definitions

static func canonical_id(id: String) -> String:
	if definitions().has(id):
		return id
	# Exact former prototype IDs only; do not accept arbitrary suffixes.
	for kind: String in ["sword", "axe", "spear", "dagger", "bow", "throwing_knife"]:
		for element: String in ELEMENTS:
			if id == kind + "_" + element:
				return kind
	return ""

static func item(id: String, evolution_tier: int = 0) -> Dictionary:
	var canonical := canonical_id(id)
	var base: Dictionary = definitions().get(canonical, {})
	var tier := clampi(evolution_tier, 0, 2)
	if tier == 0 or not EVOLUTION_NAMES.has(canonical):
		return base
	var data: Dictionary = base.duplicate(true)
	data.name = EVOLUTION_NAMES[canonical][tier - 1]
	data.short_name = "%s %s" % [{"sword": "Kiếm", "axe": "Rìu", "spear": "Thương", "dagger": "Dao"}[canonical], "I" if tier == 1 else "II"]
	data.bonus = int(base.get("bonus", 0)) + tier
	data.evolution_tier = tier
	data.texture_path = EVOLVED_ART + canonical + "_evolution_%d.png" % tier
	data.description = str(base.description) + "\nTiến hóa %d/2 theo số tuyệt kỹ đã học: +%d sát thương so với dạng gốc. Hoàn SP đưa về bậc tương ứng; giữ nguyên enchant." % [tier, tier * 10]
	return data

static func texture(id: String, glow: bool = false, evolution_tier: int = 0) -> Texture2D:
	var data := item(id, evolution_tier)
	if data.is_empty():
		return null
	if data.has("texture_path"):
		return load(str(data.texture_path)) as Texture2D
	if data.has("cell"):
		var atlas := AtlasTexture.new()
		atlas.atlas = load(GLOW_SHEET if glow or str(data.get("resonance", "")) != "" else SHEET)
		atlas.region = Rect2(Vector2(data.cell) * 32.0, Vector2(32, 32))
		return atlas
	return load(RAVEN + str(data.icon) + ".png") as Texture2D

static func weapon_pixel_size(id: String, evolution_tier: int) -> float:
	if EVOLUTION_NAMES.has(canonical_id(id)) and evolution_tier > 0:
		var image := texture(id, false, evolution_tier)
		if image != null:
			return (1.12 * 1.25) / float(image.get_width())
	return 0.035
