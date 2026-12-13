extends "res://levels/sketch/farm_controller.gd"
## Trade-only reuse of Garden's native shop. No crop state or additional collision bodies.
const FLOORS := ["res://levels/level_1/basement_1.tscn", "res://levels/level_1/basement_2.tscn", "res://levels/level_1/basement_3.tscn"]
@export var local_charm_price := 0
@export var garden_vendor := false
var _owns_interaction := false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	data = {"seeds": {}, "produce": {}, "plots": {}}
	merchant_position = Vector3.ZERO
	_make_merchant()
	_apply_table_sprite()
	_make_ui()
	var sign := Sprite3D.new()
	sign.name = "TradeSign"
	sign.texture = preload("res://assets/ui/arcana/icon-gold.png")
	sign.pixel_size = 0.009
	sign.position.y = 3.5
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	$SeedMerchant.add_child(sign)
const TABLE_SHEET := preload("res://assets/npc/merchant_table_v1.png")
const TABLE_FRAMES := 4
const TABLE_PIXEL_SIZE := 0.045
var _table_sprite: Sprite3D
var _table_time := 0.0
func _apply_table_sprite() -> void:
	var merchant := $SeedMerchant
	for child in merchant.get_children():
		if child is Sprite3D:
			_table_sprite = child
		elif child is Label3D:
			child.position.y = 3.0
	if _table_sprite == null:
		return
	_table_sprite.texture = TABLE_SHEET
	_table_sprite.hframes = TABLE_FRAMES
	_table_sprite.vframes = 1
	_table_sprite.frame = 0
	_table_sprite.pixel_size = TABLE_PIXEL_SIZE
	_table_sprite.position.y = 64.0 * TABLE_PIXEL_SIZE * 0.5
func offers_trading() -> bool:
	return get_parent() != null and (get_parent().scene_file_path in FLOORS \
		or (garden_vendor and get_parent().scene_file_path == GARDEN_SCENE) \
		or (local_charm_price > 0 and get_parent().scene_file_path == "res://levels/level_1/castle_b2.tscn"))
func trade_offers() -> Dictionary:
	if local_charm_price <= 0:
		return super.trade_offers()
	var offers := super.trade_offers().duplicate()
	for id: String in ITEM_CATALOG.definitions():
		var item := ITEM_CATALOG.item(id)
		# Blood Rune is the fixed reward of the B3 prisoner quest.
		if id != "blood_rune" and item.get("slot") == "charm" and not item.get("quest_only", false):
			offers[id] = local_charm_price
	return offers

func offers_brewing() -> bool:
	return false
func _nearest() -> Node3D:
	if not is_instance_valid(player) or absf(player.global_position.y - $SeedMerchant.global_position.y) > 1.3:
		return null
	return super._nearest()
func _shop_is_safe() -> bool:
	if not is_inside_tree() or not offers_trading() or not is_instance_valid(player) or not player.is_inside_tree():
		return false
	if get_tree().paused or GameManager.is_changing() or GameManager.has_checkpoint_conflict() or GameManager.current_stage != get_parent():
		return false
	if player.health <= 0 or Dialogic.current_timeline != null or _nearest() != $SeedMerchant:
		return false
	if player.is_talking and not _owns_interaction:
		return false
	for node in get_parent().find_children("*", "Node3D", true, false):
		if node is BasementRoom and node._locked_in and not node.is_cleared:
			return false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and not enemy.scene_file_path.ends_with("/training_dummy.tscn") and get_parent().is_ancestor_of(enemy) and enemy.health > 0 and enemy.found_player == player:
			return false
	return true
func _talk() -> void:
	if opened or talking or not _shop_is_safe() or not player.can_interact():
		return
	_owns_interaction = true
	_start_interaction()
	_show_panel(null, "trade")
func _show_panel(plot: Node3D, page: String) -> void:
	if plot != null or page != "trade" or not _shop_is_safe():
		_finish_interaction()
		return
	super._show_panel(null, "trade")
func _trade_item(action: String, id: String) -> void:
	if not _shop_is_safe():
		_close()
		return
	super._trade_item(action, id)
func _back() -> void:
	_close() # Dungeon merchants have no seed dialogue to reopen on Escape.
func _finish_interaction() -> void:
	if not _owns_interaction:
		return
	_owns_interaction = false
	if is_instance_valid(player) and player.is_inside_tree():
		super._finish_interaction()
	else:
		Input.mouse_mode = old_mouse
func _process(delta: float) -> void:
	if _table_sprite != null:
		_table_time += delta
		_table_sprite.frame = int(_table_time * 3.0) % TABLE_FRAMES
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	if opened and not _shop_is_safe():
		_close()
	if not opened and _nearest() == $SeedMerchant and not _shop_is_safe():
		hint.global_position = $SeedMerchant.global_position + Vector3.UP * 2.6
		hint.text = "Kết thúc giao tranh để mua bán" if player.health > 0 and not player.is_talking else ""
		return
	super._process(delta)
