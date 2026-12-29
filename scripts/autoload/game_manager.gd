extends Node

const TRADE_PRICES := {
	"healing_potion": 45, "protection_potion": 45, "strength_potion": 45, "venom_potion": 45,
	"lightning_scepter": 130, "lightning_lantern": 165,
	"fire_staff": 130, "fire_grimoire": 165,
	"ice_prism": 130, "ice_orb": 165,
	"wind_wand": 130, "wind_harp": 165,
	"armor_light": 100, "armor": 130, "armor_heavy": 165,
}

const CHARM_TRADE_PRICE := 180
const SELL_ONLY_PRICES := {
	"moon_herb": 10, "bow": 12, "throwing_knife": 12, "blood_rune": 12,
}

func _migrate_economy(data: Dictionary) -> void:
	if data.is_empty() or int(data.get("economy_version", 0)) >= 2:
		return
	var old_inventory: Dictionary = data.get("inventory", {})
	var old_flags: Dictionary = data.get("flags", {})
	var seed_refund := maxi(0, int(old_flags.get("farm_seed_spent", 0)))
	var refund := maxi(0, int(old_inventory.get("enchant_spent", 0))) + maxi(0, int(old_flags.get("farm_seed_spent", 0)))
	data["skill_points"] = int(data.get("skill_points", 0)) + refund
	old_inventory.erase("enchant_spent")
	old_inventory.erase("offers")
	old_flags["farm_seed_spent"] = 0
	data["inventory"] = old_inventory
	data["flags"] = old_flags
	data["gold"] = 50
	data["economy_version"] = 2
	var checkpoint: Dictionary = data.get("checkpoint_progress", {})
	if not checkpoint.is_empty():
		var snapshot_inventory: Dictionary = checkpoint.get("inventory", {})
		checkpoint["skill_points"] = int(checkpoint.get("skill_points", 0)) + maxi(0, int(snapshot_inventory.get("enchant_spent", 0))) + seed_refund
		snapshot_inventory.erase("enchant_spent")
		snapshot_inventory.erase("offers")
		checkpoint["inventory"] = snapshot_inventory
		checkpoint["gold"] = 50
		checkpoint["garden_farm_v1"] = old_flags.get("garden_farm_v1", {}).duplicate(true)
		data["checkpoint_progress"] = checkpoint

func buy_trade_item(id: String, offers: Dictionary = TRADE_PRICES, origin := Vector3.INF) -> bool:
	var cost := int(offers.get(id, 0))
	if has_checkpoint_conflict() or cost <= 0 or gold < cost:
		return false
	var uid := inventory.grant(id)
	if uid.is_empty():
		return false
	gold -= cost
	gold_changed.emit(gold, -cost)
	notify_inventory_changed()
	present_item_receipt(id, 1, origin)
	return true

func trade_sell_price(definition: String) -> int:
	if SELL_ONLY_PRICES.has(definition):
		return int(SELL_ONLY_PRICES[definition])
	var item := INVENTORY_STATE.CATALOG.item(definition)
	if item.is_empty() or definition == "starter_blade" or not item.get("sellable", true):
		return 0
	var buy_price := int(TRADE_PRICES.get(definition, CHARM_TRADE_PRICE if item.get("slot") == "charm" else 0))
	return floori(buy_price / 5.0)


func sell_trade_item(uid: String) -> bool:
	if has_checkpoint_conflict() or not inventory.items.has(uid) or uid in inventory.equipped.values():
		return false
	var item: Dictionary = inventory.items[uid]
	var definition := str(item.get("definition", ""))
	var info := INVENTORY_STATE.CATALOG.item(definition)
	if int(item.get("count", 1)) <= 0 or info.is_empty() or definition == "starter_blade" or not info.get("sellable", true):
		return false
	var value := trade_sell_price(definition)
	if value <= 0:
		return false
	if int(item.get("count", 1)) > 1:
		item.count -= 1
	else:
		inventory.items.erase(uid)
	gold += value
	gold_changed.emit(gold, value)
	notify_inventory_changed()
	return true


## Everything that has to outlive a stage change: where the fox appears in the next stage, the last
## checkpoint, world flags (an unlocked door), and the fox's health while it walks through a door.
##
## There is ONE way to switch stages — change_stage(stage, spawn) — used by doors, by respawning
## after death and by continuing a saved game. The new stage calls register_stage() from its
## _ready(), and that is the only place that decides where the fox appears.

## Emitted once a stage has loaded and the fox is in place.
signal stage_changed(stage: Stage)

## The game's main scene. A new game starts here, and so does a fox that dies before touching any
## checkpoint.
const MAIN_MENU := "res://ui/main_menu.tscn"
const SCENE_LOADING := preload("res://ui/scene_loading.gd")
const WORLD_CYCLE := preload("res://scripts/world_cycle.gd")
const CHECKPOINTS := preload("res://scripts/checkpoint_registry.gd")
signal world_cycle_changed
var _cycle_save_elapsed := 0.0

func _process(delta: float) -> void:
	if not _world_clock_active():
		return
	var data := cycle_state()
	var changed := WORLD_CYCLE.advance(data, delta)
	flags[WORLD_CYCLE.KEY] = data
	_cycle_save_elapsed += delta
	if changed:
		world_cycle_changed.emit()
	if changed or _cycle_save_elapsed >= 15.0:
		_cycle_save_elapsed = 0.0
		save_game()

func _world_clock_active() -> bool:
	if is_instance_valid(current_stage) and is_instance_valid(current_stage.player) and current_stage.player.time_core.active:
		return false
	if get_tree().paused or is_changing() or not is_instance_valid(current_stage):
		return false
	var player := current_stage.player
	if player.health <= 0 or player.is_talking or player._is_gameplay_menu_open() or Dialogic.current_timeline != null:
		return false
	return not InventoryMenu.is_open and not PauseMenu.is_open

func cycle_state() -> Dictionary:
	return WORLD_CYCLE.read(flags)

func is_night() -> bool:
	return bool(cycle_state().night)

func capture_room_phase(chest_id: String) -> bool:
	var data := cycle_state()
	if not chest_id.is_empty() and not data.chest_phases.has(chest_id):
		data.chest_phases[chest_id] = bool(data.night)
		flags[WORLD_CYCLE.KEY] = data
		save_game()
	return bool(data.night)

func record_cycle_room_clear(room_id: String) -> bool:
	var data := cycle_state()
	if not WORLD_CYCLE.clear_room(data, room_id):
		return false
	flags[WORLD_CYCLE.KEY] = data
	world_cycle_changed.emit()
	return true # The room saves its flag and unique world claim together; clock is independent.

func chest_has_night_herb(chest_id: String) -> bool:
	return bool(cycle_state().chest_phases.get(chest_id, false))

func _phase_change_allowed(entering_room: Node = null) -> bool:
	if get_tree().paused or is_changing() or has_checkpoint_conflict() or not is_instance_valid(current_stage):
		return false
	if Dialogic.current_timeline != null or not current_stage.player.can_interact():
		return false
	for node in current_stage.find_children("*", "Node3D", true, false):
		if node is BasementRoom:
			if node == entering_room and not node._locked_in:
				continue
			var trigger := node.get_node_or_null("Trigger") as Area3D
			if trigger != null and trigger.get_overlapping_bodies().has(current_stage.player):
				return false
	for actor in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(actor) and current_stage.is_ancestor_of(actor) and actor.health > 0 and actor.found_player == current_stage.player:
			if entering_room != null and actor._combat_room == entering_room and not entering_room._locked_in:
				continue
			return false
	return true

func rest_until_next_phase() -> bool:
	if not is_instance_valid(current_stage) or current_stage.scene_file_path != "res://levels/level_1/garden.tscn" or not _phase_change_allowed():
		return false
	flags[WORLD_CYCLE.KEY] = WORLD_CYCLE.flip(cycle_state())
	world_cycle_changed.emit()
	save_game()
	return true

signal scene_change_failed
var _scene_loading: CanvasLayer

const FIRST_STAGE := "res://levels/level_1/basement_full.tscn"
## Fresh runs use the authored split-floor route. FIRST_STAGE stays the legacy
## integrated checkpoint target so existing b1_start/b2_start saves remain valid.
const NEW_GAME_STAGE := "res://levels/level_1/basement_1.tscn"
const BASEMENT_UID := "uid://mjb8sv4t2f20"
const BASEMENT_CHECKPOINTS := {
	"b1_start": {"floor": "b1", "rank": 1},
	"b2_start": {"floor": "b2", "rank": 2},
	"b3_start": {"floor": "b3", "rank": 3},
}
const LEGACY_BASEMENT_CHECKPOINTS := {
	"res://levels/level_1/basement_b1.tscn": "b1_start",
	"uid://ut8i8xxf74gj": "b1_start",
	"res://levels/level_1/basement_b2.tscn": "b2_start",
	"uid://b7bnu12tjc0e8": "b2_start",
}
const B3_STAGE := "res://levels/level_1/basement_b3.tscn"
const B3_REFERENCES := [B3_STAGE, "uid://d12u1s460ag67"]
const B3_CHECKPOINT_CONTRACT := "explicit_b3_v1"

var current_stage: Stage = null
## Where the next stage puts the fox: a door id or a checkpoint id. "" = the stage's default spot
## (wherever the Player node sits in the scene).
var pending_spawn := ""
## The last checkpoint the fox selected. Both "" = none yet.
var checkpoint_stage := ""
var checkpoint_id := ""
## World flags that survive stage changes and go into the save file, e.g. {"gate": true}.
var flags: Dictionary = {}
## The fox's health carried through a door; -1 = start with full health.
var player_health := -1.0
## Skill points live in one pool. Allocations are stored by node id so a free reset can return
## every spent point without changing the number earned from the world.
const PROGRESSION := preload("res://scripts/skill_progression.gd")
signal level_gained(level: int)
signal level_rewarded(level: int, skill_points_awarded: int)
signal skill_progress_changed
signal gold_changed(current_gold: int, delta_amount: int)
var player_level := 1
var experience := 0
var gold := 50
var _garden_lesson_gold := 0
var _garden_lesson_owner: Node
var skill_spending: Dictionary = {}
const INVENTORY_STATE := preload("res://scripts/inventory_state.gd")
const POISON_POTION := preload("res://scenes/objects/poison_potion.gd")
signal inventory_changed
signal chest_item_received(reward_key: String, item_id: String)
signal item_reward_received(display_name: String, icon: Texture2D, count: int, origin: Vector3)
signal healing_potion_used
signal potion_use_rejected(reason: String)
var inventory := INVENTORY_STATE.new()
var skill_points := 0
var skill_allocations: Dictionary = {}
var weapon_form := ""
var unlocked_skills: Array[String] = []
var collected_exp_points: Array[String] = []
var selected_ultimate_skill := ""

var _changing := false
var _booted := false
var _dialogue_owns_pause := false
var _dialogue_backdrop: CanvasLayer
## Retain unknown fields; SaveSystem's version-1 serializer remains unchanged.
var _loaded_payload: Dictionary = {}
## Player progression, reward claims and inventory copied at the most recent checkpoint.
var _checkpoint_progress: Dictionary = {}


func _ready() -> void:
	load_game()
	get_tree().scene_changed.connect(_on_scene_changed)
	_connect_dialogue_pause.call_deferred()


func _connect_dialogue_pause() -> void:
	# Dialogic is added after GameManager in the autoload order.
	Dialogic.process_mode = Node.PROCESS_MODE_ALWAYS
	Dialogic.timeline_started.connect(_pause_for_dialogue)
	Dialogic.timeline_ended.connect(_resume_after_dialogue)


func _pause_for_dialogue() -> void:
	var layout: Node = Dialogic.Styles.get_layout_node()
	if layout != null:
		layout.process_mode = Node.PROCESS_MODE_ALWAYS
	if _dialogue_backdrop == null:
		_dialogue_backdrop = CanvasLayer.new()
		_dialogue_backdrop.layer = 103 # Story artwork is on 104 and the dialogue UI on 105.
		_dialogue_backdrop.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_dialogue_backdrop)
		var shade := ColorRect.new()
		shade.color = Color(0.0, 0.0, 0.0, 0.58)
		_dialogue_backdrop.add_child(shade)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not get_tree().paused:
		_dialogue_owns_pause = true
		get_tree().paused = true


func _resume_after_dialogue() -> void:
	if _dialogue_backdrop != null:
		_dialogue_backdrop.hide()
		_dialogue_backdrop.queue_free()
		_dialogue_backdrop = null
	if _dialogue_owns_pause:
		_dialogue_owns_pause = false
		get_tree().paused = false


func is_dialogue_active() -> bool:
	var dialogic := get_node_or_null("/root/Dialogic")
	return dialogic != null and dialogic.get("current_timeline") != null


## The only way to switch stages. `spawn_name` is a door id or a checkpoint id in the new stage
## ("" = the stage's default spot). `keep_health` = false for respawning and new games: full
## health.
func change_stage(stage_path: String, spawn_name: String = "", keep_health: bool = true) -> void:
	# Refuse before dialogue/health/loading state changes. No recovery fallback is chosen.
	if stage_path in B3_REFERENCES and not is_door_unlocked("b2_cleared"):
		push_warning("B3 load refused until the B2 enemy zones are cleared; saved progress preserved.")
		return
	if is_basement_reference(stage_path):
		# Door arrival is separate from checkpoint progress; B3 checkpoints live in B3.
		if spawn_name not in ["", "b1_start", "b2_start", "b2_up"]:
			push_warning("Unknown basement spawn refused; no default fallback selected.")
			return
		stage_path = FIRST_STAGE
	if is_changing():
		return    # already switching — a second press of F, for example
	if not ResourceLoader.exists(stage_path):
		# A typo in a door's target_stage, or a save file from an older version of the game. Refuse
		# it here: once _changing is set, nothing would clear it again.
		push_error("No stage at '%s'" % stage_path)
		return
	var health := -1.0
	if keep_health and current_stage != null and is_instance_valid(current_stage):
		health = current_stage.player.health
		if health <= 0:
			return    # a dead fox goes nowhere: respawn() takes it from here, with full health
	_end_dialogue()
	_changing = true
	pending_spawn = spawn_name
	player_health = health
	# Deferred: this usually runs inside a signal fired mid physics step (an Area3D, an animation);
	# swapping the scene right there would free nodes the engine is still walking.
	_begin_scene_change(stage_path)


## A conversation must not follow the fox into the next stage: Dialogic's dialogue box lives under
## the root, not in the stage, so a scene change alone doesn't close it. Looked up by path — the
## addon is optional (it is installed in part 6).
func _end_dialogue() -> void:
	var dialogic := get_node_or_null("/root/Dialogic")
	if dialogic != null and dialogic.current_timeline != null:
		dialogic.end_timeline(true)


func is_changing() -> bool:
	return _changing or (is_instance_valid(_scene_loading) and _scene_loading.busy)


func _ensure_scene_loading() -> void:
	if not is_instance_valid(_scene_loading):
		_scene_loading = SCENE_LOADING.new()
		add_child(_scene_loading)
		_scene_loading.finished.connect(_scene_load_finished)


func set_pause_safely(value: bool) -> void:
	_ensure_scene_loading()
	await _scene_loading.set_pause_safely(value, true)


func _begin_scene_change(path: String) -> void:
	_ensure_scene_loading()
	_scene_loading.start(path)


func _scene_load_finished(success: bool) -> void:
	_changing = false
	if not success:
		pending_spawn = ""
		player_health = -1.0
		scene_change_failed.emit()


func return_to_main_menu() -> void:
	if is_changing(): return
	_end_dialogue()
	_changing = true
	pending_spawn = ""
	player_health = -1.0
	_begin_scene_change(MAIN_MENU)


func continue_game() -> void:
	if is_changing(): return
	load_game()
	if has_checkpoint_conflict(): return
	_booted = true
	var path := checkpoint_stage if checkpoint_id != "" else NEW_GAME_STAGE
	change_stage(path, checkpoint_id, false)
	if is_changing():
		player_health = float(_checkpoint_progress.get("health", -1.0))


## Called by Stage._ready(). The Player is ready by then: Godot runs _ready() on children before
## their parent.
func register_stage(stage: Stage) -> void:
	current_stage = stage
	_changing = false
	stage.player.died.connect(_show_revive_menu)
	for node in stage.find_children("*", "", true, false):
		if node is BasementRoom:
			var room := node as BasementRoom
			room.entered.connect(_save_room_entry.bind(stage, room))
	if not _booted:
		_booted = true
		# F6 supplies --scene even when the selected scene is also the configured main scene.
		# Treat that explicit scene launch as an isolated test: don't restore a saved stage or
		# checkpoint spawn. F5 omits --scene and keeps the normal continue-from-save behavior.
		var is_running_explicit_scene := OS.get_cmdline_args().has("--scene")
		if not is_running_explicit_scene:
			if stage.scene_file_path == FIRST_STAGE and has_checkpoint_conflict():
				push_warning("Checkpoint continuation blocked; unsupported progress preserved without fallback.")
				return
			if checkpoint_id != "" and stage.scene_file_path == FIRST_STAGE:
				if not is_basement_reference(checkpoint_stage):
					change_stage(checkpoint_stage, checkpoint_id, false)
					return
				pending_spawn = checkpoint_id
	if player_health > 0:
		stage.player.health = player_health
	var arrived_spawn := pending_spawn
	if pending_spawn != "":
		stage.place_player_at(pending_spawn)
		pending_spawn = ""
	var recorded_visit := CHECKPOINTS.record_stage_visit(flags, stage.scene_file_path, arrived_spawn, stage.player.global_position.y)
	if recorded_visit and SaveSystem.has_save() and not has_checkpoint_conflict():
		save_game()
	stage_changed.emit(stage)
	_restore_thrown_weapon.call_deferred(stage)


func _save_room_entry(stage: Stage, room: BasementRoom) -> void:
	if stage != current_stage or not is_instance_valid(stage.player) or stage.player.health <= 0.0 \
			or is_changing() or has_checkpoint_conflict() or room.clear_flag.is_empty():
		return
	# Room triggers must not replace the initial rollback snapshot before the B1 pillar is used.
	if stage.scene_file_path == NEW_GAME_STAGE and checkpoint_id.is_empty():
		return
	_checkpoint_progress = _capture_checkpoint_progress()
	_checkpoint_progress["source"] = "room_entry"
	save_game()


func has_room_entry_snapshot() -> bool:
	return _checkpoint_progress.get("source", "") == "room_entry"


func _show_revive_menu() -> void:
	if is_changing() or not is_instance_valid(current_stage) or current_stage.player.health > 0.0:
		return
	if current_stage.get_node_or_null("ReviveMenu") != null:
		return
	save_death_menu_progress()
	var menu := preload("res://ui/revive_menu.gd").new()
	menu.name = "ReviveMenu"
	current_stage.add_child(menu)


## A scene that isn't a Stage (the test yard, a menu) never calls register_stage(), so nothing else
## would clear _changing — and doors and respawning would be refused from then on.
func _on_scene_changed() -> void:
	if not (get_tree().current_scene is Stage):
		current_stage = null
		_changing = false


## Resolve the one-use charm before ordinary checkpoint rollback; the world stays alive.
func try_revive_brimstone(actor: Player, spent_uid: String) -> bool:
	if is_changing() or not is_instance_valid(current_stage) or current_stage.player != actor:
		return false
	if not is_instance_valid(actor) or actor.health > 0 or spent_uid.is_empty():
		return false
	if actor.fsm.current_state != actor.fsm.states.dead:
		return false
	if not inventory.consume_charm_instance(spent_uid, "brimstone_rune"):
		return false
	# Remove this exact UID from the existing checkpoint too, without rolling back
	# current loot, encounters, inventory, position or any other progress.
	var checkpoint_inventory: Dictionary = _checkpoint_progress.get("inventory", {})
	var checkpoint_items: Dictionary = checkpoint_inventory.get("items", {})
	if str(checkpoint_items.get(spent_uid, {}).get("definition", "")) == "brimstone_rune":
		checkpoint_items.erase(spent_uid)
		var checkpoint_equipped: Dictionary = checkpoint_inventory.get("equipped", {})
		if str(checkpoint_equipped.get("charm", "")) == spent_uid:
			checkpoint_equipped["charm"] = ""
	actor.revive_from_brimstone()
	notify_inventory_changed()
	return true


## The fox died without an available resurrection: back to the last checkpoint with full health — by RELOADING its stage, even when
## it's the stage the fox is in, so everything half-done is cleared: a carried mushroom, bullets in
## flight, crabs mid-chase. No checkpoint yet: the start of the game.
func respawn() -> void:
	if is_changing():
		return
	if has_checkpoint_conflict():
		push_warning("Respawn blocked: unresolved checkpoint reference; progress preserved.")
		return
	_restore_checkpoint_progress()
	save_game()
	# A fresh Player initializes full HP after restored upgrades/equipment apply.
	# Keep change_stage's no-health-transfer sentinel instead of snapshot HP.
	if checkpoint_id != "":
		change_stage(checkpoint_stage, checkpoint_id, false)
	else:
		var fallback := "f1_start" if is_instance_valid(current_stage) and current_stage.scene_file_path == NEW_GAME_STAGE else ""
		change_stage(NEW_GAME_STAGE, fallback, false)


func save_death_menu_progress() -> void:
	if has_checkpoint_conflict(): return
	_restore_checkpoint_progress()
	save_game()


## A checkpoint was selected: remember it and save the game right away.
func set_checkpoint(stage_path: String, id: String) -> bool:
	if is_basement_reference(stage_path) or stage_path in B3_REFERENCES:
		return activate_basement_checkpoint(stage_path, id) == "accepted"
	if has_checkpoint_conflict():
		return false
	if LEGACY_BASEMENT_CHECKPOINTS.has(stage_path):
		var canonical_id := str(LEGACY_BASEMENT_CHECKPOINTS[stage_path])
		if id != canonical_id:
			push_warning("Standalone basement checkpoint '%s' refused for mismatched id '%s'." % [stage_path, id])
			return false
		if is_checkpoint_reference(checkpoint_stage, checkpoint_id) \
				and basement_checkpoint_rank(canonical_id) <= basement_checkpoint_rank(checkpoint_id):
			return false
		checkpoint_stage = FIRST_STAGE
		checkpoint_id = canonical_id
		CHECKPOINTS.record_saved(flags, FIRST_STAGE, canonical_id)
		_heal_checkpoint_player()
		_checkpoint_progress = _capture_checkpoint_progress()
		save_game()
		return true
	checkpoint_stage = stage_path
	checkpoint_id = id
	CHECKPOINTS.record_visited(flags, stage_path, id)
	CHECKPOINTS.record_saved(flags, stage_path, id)
	_heal_checkpoint_player()
	_checkpoint_progress = _capture_checkpoint_progress()
	save_game()
	return true


func is_checkpoint_saved(stage_path: String, id: String) -> bool:
	if stage_path.is_empty() or id.is_empty():
		return false
	if CHECKPOINTS.is_saved(flags, stage_path, id, checkpoint_stage, checkpoint_id):
		return true
	if is_basement_reference(checkpoint_stage) and LEGACY_BASEMENT_CHECKPOINTS.get(stage_path, "") == id:
		return true
	if is_checkpoint_reference(stage_path, id):
		if checkpoint_matches(stage_path, id):
			return true
		if is_checkpoint_reference(checkpoint_stage, checkpoint_id) \
				and basement_checkpoint_rank(id) <= basement_checkpoint_rank(checkpoint_id):
			return true
	return false


func record_visited_checkpoint(stage_path: String, id: String, persist: bool = true) -> bool:
	var changed := CHECKPOINTS.record_visited(flags, stage_path, id)
	if changed and persist and SaveSystem.has_save() and not has_checkpoint_conflict():
		save_game()
	return changed


func visited_checkpoints() -> Array[Dictionary]:
	var current_path := current_stage.scene_file_path if is_instance_valid(current_stage) else ""
	return CHECKPOINTS.available_destinations(flags, checkpoint_stage, checkpoint_id, current_path)


func _heal_checkpoint_player() -> void:
	if is_instance_valid(current_stage) and is_instance_valid(current_stage.player) and current_stage.player.health > 0.0:
		current_stage.player.health = current_stage.player.max_health


func is_basement_reference(stage_path: String) -> bool:
	return stage_path == FIRST_STAGE or stage_path == BASEMENT_UID


## Ranks come only from this definition table, never from a saved/caller rank.
func basement_checkpoint_rank(id: String) -> int:
	return int(BASEMENT_CHECKPOINTS.get(id, {}).get("rank", 0))


func is_checkpoint_reference(stage_path: String, id: String) -> bool:
	return (is_basement_reference(stage_path) and id in ["b1_start", "b2_start"]) \
		or (stage_path in B3_REFERENCES and id == "b3_start")


func has_supported_b3_checkpoint() -> bool:
	return checkpoint_stage in B3_REFERENCES and checkpoint_id == "b3_start" \
		and _loaded_payload.get("basement_checkpoint_contract", "") == B3_CHECKPOINT_CONTRACT \
		and is_door_unlocked("b2_cleared")


func checkpoint_matches(stage_path: String, id: String) -> bool:
	if checkpoint_id != id or not is_checkpoint_reference(stage_path, id):
		return false
	if id == "b3_start":
		return has_supported_b3_checkpoint()
	return is_basement_reference(checkpoint_stage)


## accepted = one progression write; unchanged/rejected = no write or success feedback.
func activate_basement_checkpoint(stage_path: String, id: String, heal_on_revisit := false) -> String:
	if not is_checkpoint_reference(stage_path, id) or not is_instance_valid(current_stage) \
			or _changing or has_checkpoint_conflict():
		return "rejected"
	var canonical_stage := B3_STAGE if id == "b3_start" else FIRST_STAGE
	if current_stage.scene_file_path != canonical_stage \
			or (id == "b3_start" and not is_door_unlocked("b2_cleared")):
		return "rejected"
	# The declaration must belong to this active Stage, not an inherited foreign root.
	var declared := 0
	for point: Node in get_tree().get_nodes_in_group("spawn_points"):
		if current_stage.is_ancestor_of(point) and point.get("id") == id:
			if point.owner != current_stage or not point.get_node_or_null("Spawn") is Marker3D:
				return "rejected"
			declared += 1
	if declared != 1:
		return "rejected"
	if is_checkpoint_reference(checkpoint_stage, checkpoint_id):
		# Interaction at an older ranked stone may heal without moving the respawn backwards.
		if heal_on_revisit and basement_checkpoint_rank(id) <= basement_checkpoint_rank(checkpoint_id):
			_heal_checkpoint_player()
			return "healed"
		if basement_checkpoint_rank(id) < basement_checkpoint_rank(checkpoint_id):
			return "rejected"
		if id == checkpoint_id:
			return "unchanged"
	checkpoint_stage = canonical_stage
	checkpoint_id = id
	CHECKPOINTS.record_saved(flags, canonical_stage, id)
	_heal_checkpoint_player()
	_checkpoint_progress = _capture_checkpoint_progress()
	if id == "b3_start":
		# Only a fresh, validated activation creates this discriminator. Old pairs stay held.
		_loaded_payload["basement_checkpoint_contract"] = B3_CHECKPOINT_CONTRACT
	save_game()
	return "accepted"


## Unknown references are held for explicit case review, never folded into legacy B1/B2.
func has_checkpoint_conflict() -> bool:
	if checkpoint_stage in B3_REFERENCES:
		return not has_supported_b3_checkpoint()
	if is_basement_reference(checkpoint_stage):
		return checkpoint_id not in ["", "b1_start", "b2_start"]
	if LEGACY_BASEMENT_CHECKPOINTS.has(checkpoint_stage):
		return true # exact known pairs were already normalized by load_game()
	if checkpoint_stage == "" and checkpoint_id == "":
		return false
	return checkpoint_stage == "" or checkpoint_id == "" or not ResourceLoader.exists(checkpoint_stage)


func unlock_door(flag: String) -> void:
	flags[flag] = true
	save_game()


func is_door_unlocked(flag: String) -> bool:
	return flags.get(flag, false)


func enemy_zone_defeated_slots(zone_key: String) -> Array[int]:
	var defeated_by_zone: Variant = flags.get("enemy_zone_defeated_slots", {})
	var saved_slots: Variant = defeated_by_zone.get(zone_key, []) if defeated_by_zone is Dictionary else []
	var result: Array[int] = []
	if saved_slots is Array:
		for raw_slot: Variant in saved_slots:
			var slot := int(raw_slot)
			if slot >= 0 and not result.has(slot):
				result.append(slot)
	return result


func record_enemy_zone_defeat(zone_key: String, slot: int) -> void:
	if zone_key.is_empty() or slot < 0:
		return
	var defeated_by_zone: Variant = flags.get("enemy_zone_defeated_slots", {})
	var stored: Dictionary = defeated_by_zone.duplicate(true) if defeated_by_zone is Dictionary else {}
	var defeated_slots: Variant = stored.get(zone_key, [])
	var slots: Array = defeated_slots.duplicate() if defeated_slots is Array else []
	if slots.has(slot):
		return
	slots.append(slot)
	stored[zone_key] = slots
	flags["enemy_zone_defeated_slots"] = stored
	save_game()


## Practice gold stays unavailable to regular purchases until the lesson ends.
func hold_garden_lesson_gold(owner: Node, amount: int) -> bool:
	if _garden_lesson_gold != 0 or amount <= 0 or amount > gold or has_checkpoint_conflict() or is_changing():
		return false
	_garden_lesson_owner = owner
	_garden_lesson_gold = amount
	gold -= amount
	return true


func release_garden_lesson_gold(owner: Node) -> void:
	if _garden_lesson_owner == owner:
		gold += _garden_lesson_gold
		_clear_garden_lesson_hold()


func _clear_garden_lesson_hold() -> void:
	_garden_lesson_gold = 0
	_garden_lesson_owner = null


## Preserve unknown save fields and persist the balance available after practice.
func save_game() -> void:
	if has_checkpoint_conflict():
		push_warning("Save held: unresolved checkpoint reference; existing file preserved.")
		return
	var payload := _loaded_payload.duplicate(true)
	payload["stage"] = checkpoint_stage
	payload["checkpoint"] = checkpoint_id
	var merged_flags: Dictionary = {}
	if payload.get("flags") is Dictionary:
		merged_flags = payload["flags"].duplicate(true)
	merged_flags.merge(flags, true)
	payload["flags"] = merged_flags
	payload["player_level"] = player_level
	payload["experience"] = experience
	payload["gold"] = gold + _garden_lesson_gold
	payload["economy_version"] = 2
	payload["skill_spending"] = skill_spending
	payload["skill_points"] = skill_points
	payload["skill_allocations"] = skill_allocations
	payload["weapon_form"] = weapon_form
	payload["unlocked_skills"] = unlocked_skills
	payload["collected_exp_points"] = collected_exp_points
	payload["checkpoint_progress"] = _checkpoint_progress.duplicate(true)
	payload.erase("collected_skill_points")
	payload["selected_ultimate_skill"] = selected_ultimate_skill
	payload["inventory"] = inventory.serialize()
	SaveSystem.save_data(payload)
	_loaded_payload = payload


func exp_to_next_level() -> int:
	return PROGRESSION.exp_to_next_level(player_level)


func award_experience(amount: int, source_id: String = "") -> bool:
	if amount <= 0 or (source_id != "" and collected_exp_points.has(source_id)):
		return false
	if source_id != "":
		collected_exp_points.append(source_id)
	experience += amount
	# EXP rewards never mint Gold; selling items is the income source.
	while experience >= exp_to_next_level():
		experience -= exp_to_next_level()
		player_level += 1
		var awarded := PROGRESSION.SKILL_POINTS_PER_LEVEL if player_level <= PROGRESSION.LAST_SP_LEVEL else 0
		skill_points += awarded
		level_rewarded.emit(player_level, awarded)
		level_gained.emit(player_level)
	_publish_skill_progress()
	save_game()
	return true


func award_gold(amount: int, source_id: String = "") -> bool:
	if amount <= 0 or (source_id != "" and collected_exp_points.has(source_id)):
		return false
	if source_id != "":
		collected_exp_points.append(source_id)
	gold += amount
	gold_changed.emit(gold, amount)
	# Currency alone changes neither equipment nor skill progression. Keep each
	# pickup visible and durable without rebuilding the skill book per coin.
	inventory_changed.emit()
	save_game()
	return true


func _capture_checkpoint_progress() -> Dictionary:
	var enemy_slots: Variant = flags.get("enemy_zone_defeated_slots", {})
	var chest_loot: Dictionary = {}
	for raw_key: Variant in flags:
		var key := str(raw_key)
		var state: Variant = flags[raw_key]
		if key.begins_with("chest_loot:") and state is Dictionary:
			chest_loot[key] = state.duplicate(true)
	return {
		"health": current_stage.player.health if is_instance_valid(current_stage) and is_instance_valid(current_stage.player) else -1.0,
		"player_level": player_level,
		"experience": experience,
		"gold": gold + _garden_lesson_gold,
		"garden_farm_v1": flags.get("garden_farm_v1", {}).duplicate(true),
		"collected_exp_points": collected_exp_points.duplicate(),
		"skill_points": skill_points,
		"skill_spending": skill_spending.duplicate(true),
		"skill_allocations": skill_allocations.duplicate(true),
		"weapon_form": weapon_form,
		"unlocked_skills": unlocked_skills.duplicate(),
		"selected_ultimate_skill": selected_ultimate_skill,
		"inventory": inventory.serialize(),
		"enemy_zone_defeated_slots": enemy_slots.duplicate(true) if enemy_slots is Dictionary else {},
		"chest_loot": chest_loot,
	}


func _restore_checkpoint_progress() -> void:
	gold += _garden_lesson_gold
	_clear_garden_lesson_hold()
	if _checkpoint_progress.is_empty():
		_checkpoint_progress = _capture_checkpoint_progress()
	player_level = maxi(1, int(_checkpoint_progress.get("player_level", player_level)))
	experience = maxi(0, int(_checkpoint_progress.get("experience", experience)))
	skill_points = maxi(0, int(_checkpoint_progress.get("skill_points", skill_points)))
	var checkpoint_spending: Variant = _checkpoint_progress.get("skill_spending", skill_spending)
	if checkpoint_spending is Dictionary:
		skill_spending = checkpoint_spending.duplicate(true)
	var checkpoint_allocations: Variant = _checkpoint_progress.get("skill_allocations", skill_allocations)
	if checkpoint_allocations is Dictionary:
		skill_allocations = checkpoint_allocations.duplicate(true)
	weapon_form = str(_checkpoint_progress.get("weapon_form", weapon_form))
	var checkpoint_skills: Variant = _checkpoint_progress.get("unlocked_skills", unlocked_skills)
	if checkpoint_skills is Array:
		unlocked_skills.clear()
		for skill: Variant in checkpoint_skills:
			unlocked_skills.append(str(skill))
	selected_ultimate_skill = str(_checkpoint_progress.get("selected_ultimate_skill", selected_ultimate_skill))
	if not unlocked_skills.has(selected_ultimate_skill):
		selected_ultimate_skill = ""
	var saved_collectibles: Variant = _checkpoint_progress.get("collected_exp_points", collected_exp_points)
	collected_exp_points.clear()
	if saved_collectibles is Array:
		for collectible: Variant in saved_collectibles:
			collected_exp_points.append(str(collectible))
	inventory.restore(_checkpoint_progress.get("inventory", inventory.serialize()))
	gold = maxi(0, int(_checkpoint_progress.get("gold", gold)))
	flags["garden_farm_v1"] = _checkpoint_progress.get("garden_farm_v1", {}).duplicate(true)
	var checkpoint_enemy_slots: Variant = _checkpoint_progress.get("enemy_zone_defeated_slots", {})
	if checkpoint_enemy_slots is Dictionary:
		flags["enemy_zone_defeated_slots"] = checkpoint_enemy_slots.duplicate(true)
	var checkpoint_chest_loot: Variant = _checkpoint_progress.get("chest_loot", {})
	if checkpoint_chest_loot is Dictionary:
		for raw_key: Variant in flags.keys():
			var key := str(raw_key)
			if not key.begins_with("chest_loot:") or checkpoint_chest_loot.has(key):
				continue
			var current_state: Variant = flags[raw_key]
			if current_state is Dictionary:
				var rerolled_state: Dictionary = current_state.duplicate(true)
				rerolled_state["claimed"] = []
				flags[key] = rerolled_state
		for raw_key: Variant in checkpoint_chest_loot:
			var snapshot_state: Variant = checkpoint_chest_loot[raw_key]
			if snapshot_state is Dictionary:
				flags[str(raw_key)] = snapshot_state.duplicate(true)
	_normalize_elemental_progress()
	inventory_changed.emit()
	_publish_skill_progress()


# Compatibility adapter for existing enemy/chest reward integrations.
func award_exp_point(source_id: String = "") -> bool:
	return award_experience(PROGRESSION.EXP_PER_POINT, source_id)


func reward_mini_boss(boss_id: String) -> bool:
	return award_experience(PROGRESSION.EXP_PER_POINT, "mini_boss:%s" % boss_id)


func reward_floor_clear(stage_id: String) -> bool:
	return award_experience(PROGRESSION.EXP_PER_POINT, "floor_clear:%s" % stage_id)


func reward_hidden_chest(chest_id: String) -> bool:
	return award_experience(PROGRESSION.EXP_PER_POINT, "hidden_chest:%s" % chest_id)


func passive_rank(form: String, key: String) -> int:
	if form != weapon_form or form not in PROGRESSION.FORMS:
		return 0
	return clampi(int(skill_allocations.get("passive_%s_%s" % [form, key], 0)), 0, PROGRESSION.PASSIVE_RANKS)


func skill_point_cost(node_id: String) -> int:
	var data := PROGRESSION.definition(node_id)
	if data.is_empty():
		return 0
	return mini(5, int(data.cost) + (int(skill_allocations.get(node_id, 0)) if data.get("scaling", false) else 0))


func is_skill_upgraded(skill_id: String) -> bool:
	var parts := skill_id.split("_")
	if parts.size() != 3 or parts[1] != weapon_form:
		return false
	if skill_id not in ["active_%s_1" % weapon_form, "active_%s_2" % weapon_form, "ultimate_%s_2" % weapon_form]:
		return false
	var key := "c" if parts[0] == "ultimate" else ("z" if parts[2] == "1" else "x")
	return int(skill_allocations.get("upgrade_%s_%s" % [parts[1], key], 0)) > 0


func skill_visual_tier(skill_id: String) -> int:
	if not is_skill_upgraded(skill_id):
		return 1
	if skill_id.begins_with("active_") and passive_rank(weapon_form, "focus") == PROGRESSION.PASSIVE_RANKS:
		return 3
	return 2


func can_purchase_skill(node_id: String) -> bool:
	var data := PROGRESSION.definition(node_id)
	if data.is_empty() or int(skill_allocations.get(node_id, 0)) >= int(data.max):
		return false
	if skill_points < skill_point_cost(node_id):
		return false
	if data.has("choose_form") and weapon_form != "":
		return false
	if data.has("form") and weapon_form != str(data.form):
		return false
	return not data.has("requires") or skill_allocations.has(str(data.requires)) or unlocked_skills.has(str(data.requires))


func spend_skill_point(node_id: String, form: String = "") -> bool:
	if not can_purchase_skill(node_id):
		return false
	var data := PROGRESSION.definition(node_id)
	if form != "" and str(data.get("choose_form", "")) != form:
		return false
	var cost := skill_point_cost(node_id)
	if data.has("choose_form"):
		weapon_form = str(data.choose_form)
	skill_points -= cost
	skill_spending[node_id] = int(skill_spending.get(node_id, 0)) + cost
	skill_allocations[node_id] = int(skill_allocations.get(node_id, 0)) + 1
	if node_id.begins_with("active_") or node_id.begins_with("ultimate_"):
		if not unlocked_skills.has(node_id):
			unlocked_skills.append(node_id)
	if node_id.begins_with("ultimate_"):
		selected_ultimate_skill = node_id
	_publish_skill_progress()
	save_game()
	return true


func weapon_evolution_tier() -> int:
	if not weapon_form in PROGRESSION.FORMS:
		return 0
	return 2 if unlocked_skills.has("ultimate_%s_2" % weapon_form) else 1

func _publish_skill_progress() -> void:
	var tier := weapon_evolution_tier()
	var changed := inventory.weapon_evolution_tier != tier
	inventory.weapon_evolution_tier = tier
	if changed:
		inventory_changed.emit()
	skill_progress_changed.emit()

## Fixed Z/X slots: learning a skill equips it without another menu.
func active_skill_loadout() -> Array[String]:
	var result: Array[String] = ["", ""]
	if weapon_form not in PROGRESSION.FORMS:
		return result
	for index in 2:
		var id := "active_%s_%d" % [weapon_form, index + 1]
		if unlocked_skills.has(id):
			result[index] = id
	return result

## Retained API for callers; fixed slots cannot be swapped.
func equip_active_skill(skill_id: String, slot: int) -> bool:
	return slot >= 0 and slot < 2 and skill_id != "" and active_skill_loadout()[slot] == skill_id

func select_ultimate_skill(skill_id: String) -> bool:
	if weapon_form not in PROGRESSION.FORMS or skill_id != "ultimate_%s_2" % weapon_form or not unlocked_skills.has(skill_id):
		return false
	selected_ultimate_skill = skill_id
	_publish_skill_progress()
	save_game()
	return true

## Normalize both normal saves and room-entry snapshots; refund recorded costs once.
func _normalize_elemental_progress() -> void:
	for raw_id: Variant in skill_allocations.keys():
		var id := str(raw_id)
		if not PROGRESSION.is_retired(id):
			# Old saves paid for the element and a more expensive ultimate.
			if id.begins_with("form_") or id.begins_with("ultimate_"):
				var paid := int(skill_spending.get(id, skill_allocations[raw_id]))
				var price := skill_point_cost(id)
				if paid > price:
					skill_points += paid - price
					skill_spending[id] = price
			continue
		skill_points += maxi(0, int(skill_spending.get(id, skill_allocations[raw_id])))
		skill_allocations.erase(raw_id)
		skill_spending.erase(id)
	for index in range(unlocked_skills.size() - 1, -1, -1):
		if PROGRESSION.is_retired(unlocked_skills[index]):
			unlocked_skills.remove_at(index)
	for form in PROGRESSION.FORMS:
		flags.erase("combat_loadout:" + str(form))
	var ultimate := "ultimate_%s_2" % weapon_form
	selected_ultimate_skill = ultimate if weapon_form in PROGRESSION.FORMS and unlocked_skills.has(ultimate) else ""


func reset_skill_tree() -> void:
	skill_points += allocated_skill_points()
	skill_allocations.clear()
	inventory.resonance_upgrades.clear()
	skill_spending.clear()
	for form in PROGRESSION.FORMS:
		flags.erase("combat_loadout:" + str(form))
	weapon_form = ""
	unlocked_skills.clear()
	selected_ultimate_skill = ""
	_publish_skill_progress()
	save_game()


func allocated_skill_points() -> int:
	var total := 0
	for node_id: Variant in skill_allocations:
		total += int(skill_spending.get(node_id, skill_allocations[node_id]))
	return total


func total_skill_points() -> int:
	return skill_points + allocated_skill_points()


## Reads the save file into memory. Doesn't move the fox — register_stage() does that for the
## first stage of the session. Known old B1/B2 pairs retain their checkpoint identity.
## Unsupported references are retained for review, not deleted or redirected.
func load_game() -> void:
	_clear_garden_lesson_hold()
	var data := SaveSystem.load_data()
	_migrate_economy(data)
	_loaded_payload = data.duplicate(true)
	checkpoint_stage = str(data.get("stage", ""))
	checkpoint_id = str(data.get("checkpoint", ""))
	var saved_flags: Variant = data.get("flags", {})
	inventory.restore(data.get("inventory", {}))
	player_level = maxi(1, int(data.get("player_level", 1)))
	experience = maxi(0, int(data.get("experience", 0)))
	gold = maxi(0, int(data.get("gold", 50)))
	var saved_spending: Variant = data.get("skill_spending", {})
	skill_spending = saved_spending.duplicate(true) if saved_spending is Dictionary else {}
	skill_points = maxi(0, int(data.get("skill_points", 0)))
	var saved_allocations: Variant = data.get("skill_allocations", {})
	skill_allocations = saved_allocations.duplicate(true) if saved_allocations is Dictionary else {}
	# Legacy purchases cost one SP per rank. Preserve that basis for future refunds.
	for node_id: Variant in skill_allocations:
		if not skill_spending.has(node_id):
			skill_spending[node_id] = int(skill_allocations[node_id])
	# Retired aerial-jump upgrade: return exactly the recorded spending once.
	if skill_allocations.has("char_double_jump"):
		skill_points += maxi(0, int(skill_spending.get("char_double_jump", 0)))
		skill_allocations.erase("char_double_jump")
		skill_spending.erase("char_double_jump")
	weapon_form = str(data.get("weapon_form", ""))
	var saved_skills: Variant = data.get("unlocked_skills", [])
	unlocked_skills.clear()
	if saved_skills is Array:
		for skill: Variant in saved_skills:
			unlocked_skills.append(str(skill))
	selected_ultimate_skill = str(data.get("selected_ultimate_skill", ""))
	if not unlocked_skills.has(selected_ultimate_skill):
		selected_ultimate_skill = ""
	var saved_collectibles: Variant = data.get("collected_exp_points", data.get("collected_skill_points", []))
	collected_exp_points.clear()
	if saved_collectibles is Array:
		for collectible: Variant in saved_collectibles:
			collected_exp_points.append(str(collectible))
	flags = saved_flags.duplicate(true) if saved_flags is Dictionary else {}
	_normalize_elemental_progress()
	inventory.weapon_evolution_tier = weapon_evolution_tier()
	if LEGACY_BASEMENT_CHECKPOINTS.get(checkpoint_stage, "") == checkpoint_id \
			and LEGACY_BASEMENT_CHECKPOINTS.has(checkpoint_stage):
		checkpoint_stage = FIRST_STAGE
	elif is_basement_reference(checkpoint_stage) and checkpoint_id in ["", "b1_start", "b2_start"]:
		checkpoint_stage = FIRST_STAGE
	elif has_supported_b3_checkpoint():
		checkpoint_stage = B3_STAGE
	# Preserve the active stone from saves predating the saved-stone registry.
	if not has_checkpoint_conflict():
		CHECKPOINTS.record_saved(flags, checkpoint_stage, checkpoint_id)
	var saved_checkpoint_progress: Variant = data.get("checkpoint_progress", {})
	if saved_checkpoint_progress is Dictionary and saved_checkpoint_progress.has("inventory"):
		_checkpoint_progress = saved_checkpoint_progress.duplicate(true)
		var checkpoint_inventory := INVENTORY_STATE.new()
		checkpoint_inventory.restore(_checkpoint_progress["inventory"])
		_checkpoint_progress["inventory"] = checkpoint_inventory.serialize()
		# Older checkpoint snapshots did not store skill-tree or chest-claim data. Preserve the
		# currently loaded values as their baseline rather than inventing a rollback for old saves.
		var current_progress := _capture_checkpoint_progress()
		for key: String in ["skill_points", "skill_spending", "skill_allocations", "weapon_form",
				"unlocked_skills", "selected_ultimate_skill", "chest_loot", "gold", "garden_farm_v1"]:
			if not _checkpoint_progress.has(key):
				_checkpoint_progress[key] = current_progress[key]
	else:
		# Older saves have no checkpoint snapshot; treat their loaded progress as the baseline.
		_checkpoint_progress = _capture_checkpoint_progress()


## Called by the title menu after its save replacement check.
func new_game() -> void:
	if is_changing() or is_dialogue_active(): return
	SaveSystem.delete_save()
	reset()
	_booted = true    # nothing left to continue
	# A fresh level-1 run starts with one point for the first spell.
	skill_points = PROGRESSION.INITIAL_SKILL_POINTS
	_checkpoint_progress = _capture_checkpoint_progress()
	_publish_skill_progress()
	save_game()
	change_stage(NEW_GAME_STAGE, "", false)


## Forgets everything held in memory, as if the game had just started without a save file.
func reset() -> void:
	_clear_garden_lesson_hold()
	_cycle_save_elapsed = 0.0
	current_stage = null
	pending_spawn = ""
	checkpoint_stage = ""
	checkpoint_id = ""
	_checkpoint_progress = {}
	flags = {}
	player_level = 1
	experience = 0
	gold = 50
	skill_spending.clear()
	skill_points = 0
	skill_allocations = {}
	weapon_form = ""
	unlocked_skills.clear()
	selected_ultimate_skill = ""
	collected_exp_points.clear()
	inventory = INVENTORY_STATE.new()
	inventory_changed.emit()
	player_health = -1
	_changing = false
	_booted = false
	_loaded_payload = {}
	_checkpoint_progress = _capture_checkpoint_progress()





func notify_inventory_changed() -> void:
	inventory_changed.emit()
	_publish_skill_progress()
	save_game()

## Rescue transactions persist only their inventory/farm changes across death.
## Preserve the checkpoint location and its unrelated rollback data.
func commit_rescue_inventory(added_uid: String, spent_item: String, harvest_cost: Dictionary) -> void:
	var snapshot: Dictionary = _checkpoint_progress["inventory"]
	var stock: Dictionary = snapshot["items"]
	if not spent_item.is_empty():
		INVENTORY_STATE.take_one(stock, snapshot["equipped"], spent_item)
	if not added_uid.is_empty():
		stock[added_uid] = inventory.items[added_uid].duplicate(true)
		snapshot["next_id"] = maxi(int(snapshot["next_id"]), inventory.next_id)
	var farm: Dictionary = _checkpoint_progress.get("garden_farm_v1", {})
	var produce: Dictionary = farm.get("produce", {})
	if not harvest_cost.is_empty():
		for crop: String in harvest_cost:
			produce[crop] = maxi(0, int(produce.get(crop, 0)) - int(harvest_cost[crop]))
		farm["produce"] = produce
		_checkpoint_progress["garden_farm_v1"] = farm
	notify_inventory_changed()


func grant_item(definition: String, count: int = 1) -> String:
	var uid := inventory.grant(definition, count)
	if uid != "":
		notify_inventory_changed()
	return uid

## Call after a successful grant and any accompanying save transaction.
func present_item_receipt(definition: String, count: int, origin: Vector3) -> void:
	var tier := weapon_evolution_tier()
	var item := INVENTORY_STATE.CATALOG.item(definition, tier)
	if not item.is_empty():
		item_reward_received.emit(str(item.name), INVENTORY_STATE.CATALOG.texture(definition, false, tier), count, origin)


func equip_item(uid: String) -> bool:
	if not inventory.equip(uid):
		return false
	notify_inventory_changed()
	return true

func unequip_item(slot: String) -> bool:
	if not inventory.equipped.has(slot) or inventory.equipped[slot] == "":
		return false
	inventory.equipped[slot] = ""
	notify_inventory_changed()
	return true

func use_quick_item() -> bool:
	if get_tree().paused:
		return false
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or not player.can_interact():
		return false
	return use_inventory_item(str(inventory.equipped.get("consumable", "")))


func use_inventory_item(uid: String) -> bool:
	if not inventory.items.has(uid) or int(inventory.items[uid].count) <= 0:
		return false
	var definition := str(inventory.items[uid].definition)
	if INVENTORY_STATE.CATALOG.item(definition).get("slot") != "consumable":
		return false
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return false
	var reason := _throw_poison_potion(player) if definition == "venom_potion" else player.apply_potion(definition)
	if not reason.is_empty():
		potion_use_rejected.emit(reason)
		return false
	inventory.items[uid].count -= 1
	if inventory.items[uid].count <= 0:
		inventory.items.erase(uid)
		if inventory.equipped.get("consumable", "") == uid:
			inventory.equipped.consumable = ""
	notify_inventory_changed()
	if definition == "healing_potion":
		healing_potion_used.emit()
	return true


func _throw_poison_potion(player: Player) -> String:
	if get_tree().paused or is_changing() or not player.can_interact():
		return "Dùng phím Q để ném khi đang chơi."
	if has_checkpoint_conflict() or not is_instance_valid(current_stage) or current_stage.player != player:
		return "Chưa thể ném bình tại đây."
	var effects := current_stage.get_node_or_null(POISON_POTION.NODE_NAME)
	if effects == null:
		effects = POISON_POTION.new()
		effects.name = POISON_POTION.NODE_NAME
		current_stage.add_child(effects)
	if not effects.throw_from_camera():
		return "Không tìm thấy điểm đáp cho bình độc."
	return ""


func buy_offhand_resonance(_form: String) -> bool:
	return false

func _restore_thrown_weapon(_stage: Stage) -> void:
	# Weapon throwing is retired; safely re-equip any legacy saved thrown weapon.
	var record: Dictionary = flags.get("thrown_main_weapon", {})
	if record.is_empty():
		return
	var uid := str(record.get("uid", ""))
	flags.erase("thrown_main_weapon")
	if not uid.is_empty() and inventory.items.has(uid) and str(inventory.equipped.get("main", "")).is_empty():
		inventory.equip(uid)
		notify_inventory_changed()
	save_game()
