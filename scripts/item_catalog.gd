extends RefCounted
## Item definitions and tuning live here.
const ROOT := "res://assets/sprites/item/"
const RAVEN := ROOT + "RavenmoreIconPack2023/RavenmoreIconPack2023/128/"
const SHEET := ROOT + "weapons/fantasy_weapons_pack1_noglow.png"
const GLOW_SHEET := ROOT + "weapons/fantasy_epicweapons_pack1_nobg.png"
const EVOLVED_ART := "res://assets/items/equipment_evolution_v1/"
const ARCANE_ART := "res://assets/items/arcane_weapons_v1/"
const EVOLUTION_NAMES := {
	"lightning_scepter": ["Quyền Trượng Lôi Văn", "Thiên Lôi Kiếm Trượng"],
	"lightning_lantern": ["Đèn Lồng Lôi Hồn", "Thiên Lôi Linh Đăng"],
	"fire_staff": ["Trượng Hồng Diệm", "Nhật Viêm Đại Trượng"],
	"fire_grimoire": ["Hỏa Ngục Mật Điển", "Thiên Hỏa Pháp Điển"],
	"ice_prism": ["Lăng Kính Sương Lam", "Băng Vương Quang Trượng"],
	"ice_orb": ["Hàn Nguyệt Tinh Cầu", "Thiên Văn Băng Cầu"],
	"wind_wand": ["Ma Trượng Phong Vũ", "Thiên Phong Nguyệt Trượng"],
	"wind_harp": ["Phong Vũ Linh Cầm", "Thiên Âm Phong Cầm"],
}
const SHORT_BASES := {
	"lightning_scepter": "Lôi Trượng",
	"lightning_lantern": "Linh Đăng",
	"fire_staff": "Hỏa Trượng",
	"fire_grimoire": "Pháp Điển",
	"ice_prism": "Lăng Kính",
	"ice_orb": "Tinh Cầu",
	"wind_wand": "Nguyệt Luân",
	"wind_harp": "Huyền Cầm",
}
const LEGACY_WEAPON_ALIASES := {
	"sword": "lightning_scepter",
	"axe": "ice_prism",
	"spear": "fire_staff",
	"dagger": "wind_wand",
}
const SLOTS := {"main": "Pháp khí", "consumable": "Tiêu hao", "armor": "Giáp", "charm": "Bùa", "material": "Nguyên liệu", "quest": "Nhiệm vụ"}
const WEAPON_ELEMENTS := {
	"lightning_scepter": "lightning",
	"lightning_lantern": "lightning",
	"fire_staff": "fire",
	"fire_grimoire": "fire",
	"ice_prism": "ice",
	"ice_orb": "ice",
	"wind_wand": "wind",
	"wind_harp": "wind",
}
const EVOLUTION_BONUS := 0.4
const RESONANCE_BONUS := 0.6
const STATS := preload("res://scripts/combat_stats.gd")
const ELEMENTS := {"wind": "Phong", "fire": "Hỏa", "ice": "Băng", "lightning": "Lôi"}

static var _definitions: Dictionary = {}
static var _texture_cache: Dictionary = {}

static func _load_texture(path: String) -> Texture2D:
	if _texture_cache.has(path):
		return _texture_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = ResourceLoader.load(path) as Texture2D
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	if tex != null:
		_texture_cache[path] = tex
	return tex

static func definitions() -> Dictionary:
	if not _definitions.is_empty():
		return _definitions
	var items := {
		"dark_fairy_cell_key": {"name": "Chìa khóa phòng giam", "slot": "quest", "sellable": false,
			"texture_path": "res://assets/npc/expansion_v1/escaped_prisoner/props/prison_key.png", "description": "Mở lồng tù nhân ở phòng spawn Basement 3."},
		"moon_herb": {"name": "Nguyệt thảo", "slot": "material", "night_only": true, "texture_path": "res://assets/vendor/free_pixel_farm_crops/crops/x1/spinach/spinach_stage4_harvest.png", "description": "Nguyên liệu trong rương của phòng vào lần đầu ban đêm. Kết hợp 1 Dứa tại bàn chế thuốc để nhận 2 Bình hồi phục; có thể bán cho thương nhân."},
		"starter_blade": {
			"name": "Gậy Phép Khởi Nguyên",
			"short_name": "Gậy Khởi Nguyên",
			"slot": "main",
			"kind": "starter_wand",
			"attack_pattern": "arcane_bolt",
			"floating_implement": false,
			"legacy": false,
			"starter": true,
			"sellable": false,
			"bonus": 0.0,
			"tempo": 0.92,
			"reach": 1.0,
			"range": 8.0,
			"move_scale": 0.72,
			"stamina_cost": 5.0,
			"crit": 0.05,
			"texture_path": ARCANE_ART + "starter_wand.png",
			"description": "Pháp khí khởi đầu bắn đạn Ma Năng 3 nhịp tầm xa (nhịp 3 nổ cầu sao nhẹ). Tiêu hao 5/5/8 Mana. Không có hệ riêng.",
		},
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
	var archetypes := {
		"lightning_scepter": {
			"name": "Quyền Trượng Lôi Kiếm", "attack_pattern": "summon_swords", "floating_implement": false,
			"bonus": 0.2, "tempo": 0.92, "reach": 1.2, "range": 9.0, "move_scale": 0.65, "stamina_cost": 6.0, "crit": 0.15,
			"effect": "Triệu hồi 1 → 2 → 3 Lôi Kiếm lơ lửng sau vai rồi phóng lao vào mục tiêu (+15% chí mạng). Tiêu hao 6/8/11 Mana.",
		},
		"lightning_lantern": {
			"name": "Đèn Lồng Tĩnh Điện", "attack_pattern": "chain_arc", "floating_implement": true,
			"bonus": 0.1, "tempo": 0.96, "reach": 1.0, "range": 7.5, "move_scale": 0.72, "stamina_cost": 7.0, "crit": 0.12,
			"effect": "Phóng hồ quang điện nảy liên hoàn tối đa 3–4 mục tiêu gần nhau (+12% chí mạng). Tiêu hao 7 Mana/nhịp.",
		},
		"fire_staff": {
			"name": "Hỏa Diệm Đại Trượng", "attack_pattern": "charge_orb", "floating_implement": false,
			"bonus": 0.5, "tempo": 0.78, "reach": 1.15, "range": 8.5, "move_scale": 0.45, "stamina_cost": 6.0, "crit": 0.05,
			"effect": "Nhấn nhanh bắn cầu lửa nhỏ (6 Mana). Giữ tụ lực 3 tầng ném Quả Cầu Dung Nham nổ AoE lớn + cháy đất (13/20 Mana).",
		},
		"fire_grimoire": {
			"name": "Pháp Điển Tro Tàn", "attack_pattern": "meteor_rune", "floating_implement": true,
			"bonus": 0.4, "tempo": 0.84, "reach": 1.3, "range": 9.5, "move_scale": 0.62, "stamina_cost": 8.0, "crit": 0.05,
			"effect": "Lật trang khắc ấn lửa tại chỗ địch, gọi thiên thạch rơi xuyên hàng chắn (nhịp 3 gọi mưa mảnh lửa ở Bậc II). Tiêu hao 8/8/13 Mana.",
		},
		"ice_prism": {
			"name": "Hàn Tinh Trượng", "attack_pattern": "laser_beam", "floating_implement": false,
			"bonus": 0.4, "tempo": 0.86, "reach": 1.4, "range": 10.5, "move_scale": 0.35, "stamina_cost": 7.0, "crit": 0.0,
			"effect": "Nhấn bắn tia băng tức thì (7 Mana). Giữ sấy Beam Laser xuyên thấu tăng công suất 1→3, làm chậm + nổ xung Vỡ Băng (14 Mana/s).",
		},
		"ice_orb": {
			"name": "Tinh Cầu Sương Lạnh", "attack_pattern": "frost_fan", "floating_implement": true,
			"bonus": 0.3, "tempo": 0.88, "reach": 1.05, "range": 7.8, "move_scale": 0.70, "stamina_cost": 7.0, "crit": 0.05,
			"effect": "Nhịp 1–2 bắn quạt 3–5 gai băng và tích tinh thể quay quanh người; nhịp 3 phóng loạt tinh thể hội tụ. Tiêu hao 7/7/11 Mana.",
		},
		"wind_wand": {
			"name": "Đũa Phong Luân", "attack_pattern": "boomerang_chakram", "floating_implement": false,
			"bonus": 0.1, "tempo": 0.98, "reach": 1.0, "range": 7.6, "move_scale": 0.82, "stamina_cost": 6.0, "crit": 0.20,
			"effect": "Ném Nguyệt Luân Gió Boomerang cắt xuyên 2 chiều (nhịp 3 ném 2 vòng chữ X); đón luân về hồi 2–3 Mana. Tiêu hao 6/6/10 Mana.",
		},
		"wind_harp": {
			"name": "Huyền Cầm Gió Nhẹ", "attack_pattern": "homing_wave", "floating_implement": true,
			"bonus": 0.0, "tempo": 1.0, "reach": 1.2, "range": 9.0, "move_scale": 0.85, "stamina_cost": 5.0, "crit": 0.15,
			"effect": "Gảy dây phóng sóng âm tự bám nhẹ xuyên địch; nhịp 3 phát vòng sóng đẩy lùi + tăng tốc chạy. Tiêu hao 5/5/9 Mana.",
		},
	}
	for kind: String in archetypes:
		var data: Dictionary = archetypes[kind].duplicate()
		var element := str(WEAPON_ELEMENTS[kind])
		data.slot = "main"
		data.kind = kind
		data.resonance = element
		data.texture_path = ARCANE_ART + kind + "_t0.png"
		data.name += " · " + str(ELEMENTS[element])
		data.description = str(data.effect) + " Kỹ năng nhận 50% sức đánh cộng từ pháp khí. Hệ " + str(ELEMENTS[element]) + ". +%s sát thương kỹ năng cùng nguyên tố." % STATS.text(RESONANCE_BONUS)
		items[kind] = data
	_definitions = items
	return _definitions

static func canonical_id(id: String) -> String:
	if definitions().has(id):
		return id
	if LEGACY_WEAPON_ALIASES.has(id):
		return str(LEGACY_WEAPON_ALIASES[id])
	for kind: String in ["sword", "axe", "spear", "dagger", "bow", "throwing_knife"]:
		for element: String in ELEMENTS:
			if id == kind + "_" + element:
				return str(LEGACY_WEAPON_ALIASES.get(kind, kind))
	return ""

static func item(id: String, evolution_tier: int = 0) -> Dictionary:
	var canonical := canonical_id(id)
	var base: Dictionary = definitions().get(canonical, {})
	var tier := clampi(evolution_tier, 0, 2)
	if tier == 0 or not EVOLUTION_NAMES.has(canonical):
		return base
	var data: Dictionary = base.duplicate(true)
	data.name = EVOLUTION_NAMES[canonical][tier - 1]
	data.short_name = "%s %s" % [str(SHORT_BASES.get(canonical, canonical)), "I" if tier == 1 else "II"]
	data.bonus = float(base.get("bonus", 0.0)) + tier * EVOLUTION_BONUS
	data.evolution_tier = tier
	data.texture_path = ARCANE_ART + canonical + "_t%d.png" % tier
	data.description = str(base.description) + "\nTiến hóa %d/2 theo hệ và tuyệt kỹ đang mở: +%s sát thương so với dạng gốc. Hoàn SP đưa về bậc tương ứng." % [tier, STATS.text(tier * EVOLUTION_BONUS)]
	return data

static func texture(id: String, glow: bool = false, evolution_tier: int = 0) -> Texture2D:
	var data := item(id, evolution_tier)
	if data.is_empty():
		return null
	if data.has("texture_path"):
		return _load_texture(str(data.texture_path))
	if data.has("cell"):
		var atlas := AtlasTexture.new()
		atlas.atlas = _load_texture(GLOW_SHEET if glow or str(data.get("resonance", "")) != "" else SHEET)
		atlas.region = Rect2(Vector2(data.cell) * 32.0, Vector2(32, 32))
		return atlas
	return _load_texture(RAVEN + str(data.icon) + ".png")

static func weapon_pixel_size(id: String, evolution_tier: int) -> float:
	var canonical := canonical_id(id)
	var image := texture(canonical, false, evolution_tier)
	if image != null and image.get_width() > 0:
		var world_size := 1.05 if canonical == "starter_blade" else (1.28 if evolution_tier > 0 else 1.15)
		return world_size / float(image.get_width())
	return 0.02
