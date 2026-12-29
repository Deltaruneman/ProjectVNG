extends Node3D

const REWARD_ID := "floor_clear:basement_b1" # Preserve old opened chests.
const MAP_ART := preload("res://assets/map/arcana_25d/atlas.gd")
const B1_SECRET_CHEST := "basement_b1_secret"
const B1_PRACTICE_CHEST := "basement_b1_practice"
# Weights follow ITEM_SLOTS. Gold is the total value, not the number of coins.
const ITEM_SLOTS := ["main", "armor", "charm", "consumable"]
const LOOT_PROFILES := {
	"practice": {"weights": [0, 0, 0, 100], "gold": 0, "exp": 0},
	"early_boss": {"weights": [15, 10, 0, 75], "gold": 0, "exp": 0},
	"early_secret": {"weights": [20, 20, 0, 60], "gold": 0, "exp": 0},
	"early_mechanism": {"weights": [15, 20, 25, 40], "gold": 5, "exp": 60},
	"cache": {"weights": [15, 20, 25, 40], "gold": 10, "exp": 60},
	"wave": {"weights": [5, 5, 10, 80], "gold": 2, "exp": 70},
	"late_puzzle": {"weights": [15, 20, 25, 40], "gold": 4, "exp": 60},
	"annex_boss": {"weights": [35, 30, 25, 10], "gold": 15, "exp": 120},
	"boss": {"weights": [35, 30, 25, 10], "gold": 20, "exp": 120},
	"treasury_guard": {"weights": [35, 30, 25, 10], "gold": 5, "exp": 120},
	"tower_boss": {"weights": [35, 30, 25, 10], "gold": 35, "exp": 120},
}
const AUTHORED_PROFILES := {
	"basement_b1_practice": "practice",
	"basement_1_clear": "early_boss", "basement_2_clear": "early_boss",
	"basement_b1_secret": "early_secret",
	"b1_annex_2_reward": "early_mechanism", "b2_annex_2_reward": "early_mechanism",
	"b1_annex_secret_1": "cache", "b1_annex_secret_2": "cache",
	"b2_annex_secret_1": "cache", "b2_annex_secret_2": "cache",
	"b1_void_reward": "annex_boss", "b2_secret_warden_reward": "annex_boss",
	"basement_3_clear": "boss", "basement_b3_dark_fairy": "boss",
	"castle_undead_executioner": "boss", "castle_necromancer": "boss",
	"castle_b2_secret_reliquary": "cache", "castle_b2_secret_scribe": "cache",
	"castle_b2_secret_alchemy": "cache", "castle_b2_secret_treasury": "cache",
	"space_treasury": "treasury_guard",
	"space_regent": "tower_boss", "orbit_boss_defeated": "tower_boss",
}
const PRACTICE_POTIONS: Array[String] = [
	"healing_potion", "protection_potion", "strength_potion", "venom_potion",
]
const CATALOG := preload("res://scripts/item_catalog.gd")
const DROP := preload("res://levels/objects/experience_point/chest_pickup.tscn")
const OFFSCREEN_INDICATOR := preload("res://ui/chest_offscreen_indicator.gd")
const KAYKIT_CHEST := preload("res://assets/vendor/KayKit_Dungeon/Assets/gltf/chest_gold.gltf")
const REWARD_FINISH := preload("res://levels/objects/experience_point/reward_chest.gdshader")
const OPEN_LID_ANGLE := -76.0
const OPEN_FRAME_SECONDS := 0.09
const GOLD_PER_COIN := 5
## Space between the top of the chest art and the centre of the "F" hint, in meters.
const PROMPT_GAP := 0.42
const OPEN_TEXTURE := preload("res://assets/sprites/object/chest/chest_gold_open_05.png")
const OPEN_FRAMES := [
	preload("res://assets/sprites/object/chest/chest_gold_open_01.png"),
	preload("res://assets/sprites/object/chest/chest_gold_open_02.png"),
	preload("res://assets/sprites/object/chest/chest_gold_open_03.png"),
	preload("res://assets/sprites/object/chest/chest_gold_open_04.png"),
	OPEN_TEXTURE,
]
@export var chest_id := "basement_b1_clear"
@export var solid_body := false
@export var guaranteed_weapon := true
@export var offscreen_indicator_enabled := true
## Stages with custom scenery can still use the common closed and open sprites.
var use_map_art := false
var loot_profile := ""
var _opening := false
@onready var _interaction: InteractiveArea3D = $InteractiveArea3D
var _indicator_layer: CanvasLayer
var _indicator: Control
var _kaykit_lid: Node3D
var _map_sprite: Sprite3D

func _ready() -> void:
	_setup_visual()
	if _is_open():
		_show_open()
		_remove_open_chest.call_deferred()
	else:
		if solid_body:
			var reach := SphereShape3D.new()
			reach.radius = 2.25
			_interaction.get_node("CollisionShape3D").shape = reach
			var body := StaticBody3D.new()
			body.name = "ChestBody"
			var collider := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(1.65, 1.25, 1.35)
			collider.shape = box
			collider.position.y = 0.625
			body.rotation_degrees.y = -25.0
			body.add_child(collider)
			add_child(body)
		_create_offscreen_indicator()
		_interaction.interacted.connect(_open)

func _setup_visual() -> void:
	var stage := get_parent()
	while stage != null and not stage is Stage:
		stage = stage.get_parent()
	if use_map_art or (stage != null and MAP_ART.ZONES.has(stage.scene_file_path.get_file())):
		$Visual/Model.hide()
		_map_sprite = $Sprite3D
		_map_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_map_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		_map_sprite.position.y = 0.02
		_paint_chest("chest")
		place_prompt_above(_map_sprite)
		_map_sprite.show()
		return
	if stage == null or not stage.get_meta(&"kaykit_reward_chest", false):
		_apply_gold_finish($Visual/Model)
		return
	var model := KAYKIT_CHEST.instantiate() as Node3D
	_kaykit_lid = model.find_child("chest_gold_lid", true, false) as Node3D
	if _kaykit_lid == null:
		model.free()
		_apply_gold_finish($Visual/Model)
		return
	model.name = "KayKitChest"
	model.rotation_degrees.y = -25.0
	add_child(model)
	_apply_gold_finish(model)
	$Sprite3D.hide()
	$Visual.hide()

func _apply_gold_finish(model: Node3D) -> void:
	for mesh_node in model.find_children("*", "MeshInstance3D", true, false):
		var part := mesh_node as MeshInstance3D
		for surface in part.mesh.get_surface_count():
			var original := part.get_active_material(surface) as StandardMaterial3D
			if original == null or original.albedo_texture == null:
				continue
			var finish := ShaderMaterial.new()
			finish.shader = REWARD_FINISH
			finish.set_shader_parameter("chest_texture", original.albedo_texture)
			part.set_surface_override_material(surface, finish)

func _key() -> String:
	return "chest_loot:" + chest_id

func _create_offscreen_indicator() -> void:
	if not offscreen_indicator_enabled:
		return
	_indicator_layer = CanvasLayer.new()
	_indicator_layer.layer = 25
	add_child(_indicator_layer)
	_indicator = OFFSCREEN_INDICATOR.new() as Control
	_indicator.set("target", self)
	_indicator_layer.add_child(_indicator)

func _has_unclaimed_rewards() -> bool:
	if not GameManager.flags.has(_key()):
		return not _is_open()
	var state: Variant = GameManager.flags[_key()]
	if not state is Dictionary:
		return false
	var items: Variant = state.get("items", [])
	var claimed: Variant = state.get("claimed", [])
	if not items is Array or not claimed is Array:
		return false
	var gold_coins := _gold_pickup_count(state)
	var exp_drops := _exp_pickup_count(state, _key())
	for index in items.size() + exp_drops + gold_coins:
		if not claimed.has(str(index)):
			return true
	return false

func _process(_delta: float) -> void:
	if _indicator != null:
		_indicator.set("active", _has_unclaimed_rewards())

func _remove_open_chest() -> void:
	restore_pending(get_tree().current_scene)
	queue_free()

func _is_open() -> bool:
	return GameManager.flags.has(_key()) or (chest_id == "basement_b1_clear" and GameManager.collected_exp_points.has(REWARD_ID))

func _open() -> void:
	if _opening or _is_open() or GameManager.is_changing():
		return
	_opening = true
	# Roll and save before animation: a transition during opening cannot reroll loot.
	GameManager.flags[_key()] = _roll_reward()
	GameManager.save_game()
	_interaction.set_process_unhandled_input(false)
	_interaction.get_node("Prompt").hide()
	await _animate_open()
	_show_open()
	restore_pending(get_tree().current_scene, global_position + Vector3.UP * 0.8, _key())
	queue_free()

func _roll_reward() -> Dictionary:
	var profile: Dictionary = LOOT_PROFILES.get(loot_profile if not loot_profile.is_empty()
		else AUTHORED_PROFILES.get(chest_id, ""), {})
	if profile.is_empty():
		# Unclassified scenes keep their legacy loot table.
		return {"items": _roll_legacy_items(randi_range(1, 2)), "gold_coins": _roll_legacy_gold_coins(),
			"exp_drops": 10, "claimed": []}
	var items: Array[String] = []
	if chest_id == B1_PRACTICE_CHEST:
		items.append(PRACTICE_POTIONS.pick_random())
	else:
		var roll := randi_range(1, 100)
		for index in ITEM_SLOTS.size():
			roll -= int(profile.weights[index])
			if roll > 0:
				continue
			var pool := _item_pool(ITEM_SLOTS[index])
			if not pool.is_empty():
				items.append(pool.pick_random())
			break
		if chest_id != B1_SECRET_CHEST and GameManager.chest_has_night_herb(chest_id):
			items.append("moon_herb")
	return {"items": items, "gold_coins": 0, "gold_amount": int(profile.gold),
		"exp_drops": int(profile.exp) / GameManager.PROGRESSION.EXP_PER_POINT, "claimed": []}


func _item_pool(slot: String = "") -> Array[String]:
	var pool: Array[String] = []
	for id: String in CATALOG.definitions():
		var definition := CATALOG.item(id)
		var item_slot := str(definition.get("slot", ""))
		if id in ["starter_blade", "blood_rune"] or definition.get("night_only", false) or definition.get("quest_only", false):
			continue
		if item_slot in ITEM_SLOTS and (slot.is_empty() or slot == item_slot):
			pool.append(id)
	return pool


func _roll_legacy_items(count: int) -> Array[String]:
	var pool := _item_pool()
	var weapons := _item_pool("main")
	var items: Array[String] = []
	for index in count:
		var choices := weapons if guaranteed_weapon and index == 0 else pool
		if choices.is_empty():
			break
		var item: String = choices.pick_random()
		items.append(item)
	if GameManager.chest_has_night_herb(chest_id):
		items.append("moon_herb")
	return items

func _roll_legacy_gold_coins() -> int:
	if "clear" in chest_id or "boss" in chest_id or "slime" in chest_id or "warden" in chest_id:
		return randi_range(10, 14)
	return randi_range(6, 10)

func _paint_chest(key: String) -> void:
	_map_sprite.texture = MAP_ART.prop(key)
	_map_sprite.pixel_size = 1.65 / _map_sprite.texture.get_width()
	_map_sprite.offset.y = _map_sprite.texture.get_height() * 0.5

## The chest art is a billboard, so lift the hint along the screen, not along world Y:
## the tilted camera would otherwise draw it over the chest.
func place_prompt_above(art: Sprite3D) -> void:
	var prompt := get_node_or_null("InteractiveArea3D/Prompt") as Label3D
	if prompt == null:
		return
	var art_top := (art.offset.y + art.texture.get_height() * 0.5) * art.pixel_size
	prompt.position.y = art.position.y
	prompt.offset.y = (art_top + PROMPT_GAP) / prompt.pixel_size

func _animate_open() -> void:
	if _map_sprite:
		$Visual.play_open()
		await get_tree().create_timer(OPEN_FRAME_SECONDS * 2.0, false).timeout
		_paint_chest("open_chest")
		await get_tree().create_timer(OPEN_FRAME_SECONDS * 3.0, false).timeout
		return
	if is_instance_valid(_kaykit_lid):
		var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(_kaykit_lid, "rotation_degrees:x", OPEN_LID_ANGLE, OPEN_FRAME_SECONDS * (OPEN_FRAMES.size() - 1))
		await get_tree().create_timer(OPEN_FRAME_SECONDS * OPEN_FRAMES.size(), false).timeout
		return
	$Visual.play_open()
	for frame in OPEN_FRAMES:
		$Sprite3D.texture = frame
		await get_tree().create_timer(OPEN_FRAME_SECONDS, false).timeout

func _show_open() -> void:
	if _map_sprite:
		_paint_chest("open_chest")
		$Visual.set_open(1.0)
	elif is_instance_valid(_kaykit_lid):
		_kaykit_lid.rotation_degrees.x = OPEN_LID_ANGLE
	else:
		$Sprite3D.texture = OPEN_TEXTURE
		$Visual.set_open(1.0)
	if is_instance_valid(_interaction):
		_interaction.queue_free()

static func restore_pending(stage: Node, origin: Vector3 = Vector3.INF, only_key: String = "") -> void:
	if not is_instance_valid(stage) or not stage.is_inside_tree():
		return
	var player := stage.get_node_or_null("Player") as Player
	if player == null:
		return
	for raw_key: Variant in GameManager.flags:
		var key := str(raw_key)
		if not key.begins_with("chest_loot:") or (only_key != "" and only_key != key):
			continue
		var state: Dictionary = GameManager.flags[key]
		var items: Array = state.get("items", [])
		var claimed: Array = state.get("claimed", [])
		var gold_coins := _gold_pickup_count(state)
		var exp_drops := _exp_pickup_count(state, key)
		var total_drops := items.size() + exp_drops + gold_coins
		for index in total_drops:
			if claimed.has(str(index)):
				continue
			var exists := false
			for drop: Node in stage.get_tree().get_nodes_in_group("chest_drops"):
				if stage.is_ancestor_of(drop) and drop.reward_key == key and drop.reward_index == index:
					exists = true
					break
			if exists:
				continue
			var pickup = DROP.instantiate()
			pickup.reward_key = key
			pickup.reward_index = index
			if index < items.size():
				pickup.item_id = str(items[index])
			elif index >= items.size() + exp_drops:
				pickup.gold_amount = int(state.get("gold_amount", GOLD_PER_COIN))
			var angle := TAU * float(index) / float(maxi(1, total_drops))
			var radius_speed := 3.4 if pickup.gold_amount > 0 else 3.0
			pickup.burst = Vector3(cos(angle) * radius_speed, 1.55 if pickup.gold_amount > 0 else 1.4, sin(angle) * radius_speed)
			stage.add_child(pickup)
			pickup.global_position = player.global_position + Vector3.UP if origin == Vector3.INF else origin


static func _gold_pickup_count(state: Dictionary) -> int:
	# Old rolls keep the same indices and denomination for all unclaimed coins.
	if state.has("gold_amount"):
		return 1 if int(state.gold_amount) > 0 else 0
	return maxi(0, int(state.get("gold_coins", 0)))


static func _exp_pickup_count(state: Dictionary, key: String) -> int:
	var legacy_count := 0 if key == "chest_loot:" + B1_PRACTICE_CHEST else 10
	return maxi(0, int(state.get("exp_drops", legacy_count)))
