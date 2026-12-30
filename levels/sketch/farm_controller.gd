extends Node3D
## Scene-local farm. Farm stock and Gold share the inventory checkpoint boundary.
const CROPS := ["broccoli", "cucumber", "spinach", "pineapple"]
const NAMES := ["Bông cải", "Dưa leo", "Rau bina", "Dứa"]
const HARVEST_TIMING := preload("res://ui/harvest_timing.gd")
const LESSON_TRAIL := preload("res://levels/sketch/garden_lesson_trail.gd")
const HARVEST_ROUNDS := 3
const GROW_SECONDS := 90.0
const TUTORIAL_GROW_SECONDS := 8.0
const TUTORIAL_ROUND_SECONDS := 3.2
const SEED_OFFER := {"count": 1, "gold": 15}
const SEED_SELL_PRICE := 3
const INTERACTION_DISTANCE := 1.55
enum GardenLesson { OFF, BUY, PLANT, GROW, HARVEST, TIMING, RESULT }
var _lesson := GardenLesson.OFF
var _tutorial_crop := ""
var _tutorial_plot: Node3D
# A practice seed and its harvest stay in this lesson, outside farm stock.
var _tutorial_plant: Dictionary = {}
var _tutorial_produce := 0
var _lesson_overlay: PanelContainer
var _lesson_label: Label
var _lesson_marker: Label3D
var _lesson_trail: Node3D
var _lesson_aisle: Node3D
const FARM_KEY := "garden_farm_v1"
const CROP_ROOT := "res://assets/vendor/free_pixel_farm_crops/crops/x1/"
const GARDEN_SCENE := "res://levels/level_1/garden.tscn"
const RECIPES := {
	"healing_potion": ["cucumber", "pineapple"],
	"protection_potion": ["broccoli", "spinach"],
	"strength_potion": ["broccoli", "pineapple"],
	"venom_potion": ["cucumber", "spinach"],
}
const ART := preload("res://ui/pixel_theme.gd")
const MOBILE := preload("res://ui/mobile_controls.gd")
const MERCHANT_CARD := preload("res://ui/merchant_card.gd")
const ITEM_CATALOG := preload("res://scripts/item_catalog.gd")
@export var plots_path: NodePath = NodePath("../Markers")
@export var plot_key_prefix := ""
@export var merchant_position := Vector3(10, 1, 14)
@export var merchant_title := "Thương nhân Garden"
var menu_page := "plant"
var talking := false
var requested_merchant_page := ""
var trade_notice := ""
var trade_mode := "buy"
var trade_tabs: HBoxContainer
var scroll: ScrollContainer
var _trade_finger := -1
var _trade_origin := Vector2.ZERO
var _trade_scroll_start := 0
var _trade_dragged := false
var close_button: Button
var shop_close: Button
var data: Dictionary
var plots: Array[Node3D] = []
var sprites: Dictionary = {}
var panel: PanelContainer
var ui_root: Control
var title: Label
var choices: GridContainer
var hint: Label3D
var target_plot: Node3D
var opened := false
var old_mouse := Input.MOUSE_MODE_VISIBLE
var refresh_timer := 0.0
var timing: Control
var timing_status: Label
var shop_backdrop: Control
var shop_body: BoxContainer
var shop_detail: PanelContainer
var shop_wallet: Label
var shop_notice: Label
var shop_item_icon: TextureRect
var shop_item_name: Label
var shop_item_type: Label
var shop_item_description: Label
var shop_item_price: Label
var shop_item_count: Label
var shop_selection := ""
var sell_modal: Control
var sell_dialog: PanelContainer
var harvest_result: Label
var sell_question: Label
var sell_no: Button
var _trade_confirmation := ""
var _buy_pending_id := ""
var _sell_pending_uid := ""
var _pending_service := ""
var _trade_busy := false
@onready var player: Player = get_parent().get_node("Player")

func _ready() -> void:
	var saved: Variant = GameManager.flags.get(FARM_KEY, {})
	data = saved.duplicate(true) if saved is Dictionary else {}
	for key in ["seeds", "produce", "plots"]:
		if not data.get(key) is Dictionary:
			data[key] = {}
	for child in get_node(plots_path).get_children():
		if child is Node3D and str(child.name).begins_with("Plot_"):
			plots.append(child)
			var sprite := Sprite3D.new()
			sprite.position.y = 0.55
			sprite.pixel_size = 0.065
			sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			child.add_child(sprite)
			sprites[_plot_key(child)] = sprite
	_make_merchant()
	_make_ui()
	if get_parent().scene_file_path == GARDEN_SCENE:
		player.died.connect(_cancel_garden_lesson)
		_build_lesson_overlay()
	_update_crops()

func _build_lesson_overlay() -> void:
	_lesson_aisle = get_parent().get_node("FarmZone/LessonAisle")
	_lesson_trail = LESSON_TRAIL.new()
	_lesson_trail.name = "LessonTrail"
	add_child(_lesson_trail)
	_lesson_marker = Label3D.new()
	_lesson_marker.name = "LessonPlotMarker"
	_lesson_marker.text = "▼"
	_lesson_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_lesson_marker.no_depth_test = true
	_lesson_marker.font_size = 56
	_lesson_marker.outline_size = 10
	_lesson_marker.modulate = ART.GOLD
	add_child(_lesson_marker)
	_lesson_overlay = PanelContainer.new()
	_lesson_overlay.add_theme_stylebox_override("panel", ART.skin("dark", 8))
	ui_root.add_child(_lesson_overlay)
	_lesson_overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_lesson_overlay.add_child(row)
	_lesson_label = _shop_label(row, "", 16, ART.GOLD)
	var leave := Button.new()
	leave.text = "Rời hướng dẫn"
	ART.style_button(leave)
	leave.pressed.connect(_cancel_garden_lesson)
	row.add_child(leave)
	_lesson_overlay.resized.connect(_center_lesson_overlay)
	_update_lesson_overlay()


func _center_lesson_overlay() -> void:
	_lesson_overlay.position = Vector2((ui_root.size.x - _lesson_overlay.size.x) * 0.5, 84)


func _lesson_message() -> String:
	match _lesson:
		GardenLesson.BUY: return "1/6  Chọn một thẻ hạt giống và xác nhận mua."
		GardenLesson.PLANT: return "2/6  Theo mũi tên đến ô đất. Nhấn F để chọn hạt."
		GardenLesson.GROW: return "4/6  Chờ cây hướng dẫn lớn."
		GardenLesson.HARVEST: return "4/6  Cây đã chín. Đến ô có mũi tên và nhấn F."
	return ""


func _update_lesson_overlay() -> void:
	if _lesson_overlay == null:
		return
	var message := _lesson_message()
	_lesson_overlay.visible = not opened and not message.is_empty()
	if opened or _lesson != GardenLesson.PLANT:
		_lesson_trail.clear()
	_lesson_label.text = message
	_lesson_marker.visible = _lesson_overlay.visible and _lesson != GardenLesson.BUY and is_instance_valid(_tutorial_plot)
	if _lesson_marker.visible:
		_lesson_marker.global_position = _tutorial_plot.global_position + Vector3.UP * 1.6
	var font := _lesson_label.get_theme_font("font")
	var measured := font.get_string_size(_lesson_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		_lesson_label.get_theme_font_size("font_size")).x + 2
	_lesson_label.custom_minimum_size.x = minf(measured, maxf(80.0, ui_root.size.x - 188.0))
	_lesson_overlay.reset_size()
	_center_lesson_overlay()


func _start_garden_lesson() -> void:
	_cancel_garden_lesson()
	_lesson = GardenLesson.BUY
	_update_lesson_overlay()


func _cancel_garden_lesson() -> void:
	var close_lesson_panel := opened and _lesson != GardenLesson.OFF and (
		(_lesson == GardenLesson.BUY and menu_page == "shop")
		or (target_plot != null and target_plot == _tutorial_plot))
	_clear_garden_lesson()
	if close_lesson_panel:
		_close()
	_update_lesson_overlay()
	_update_crops()


func _clear_garden_lesson() -> void:
	if _lesson != GardenLesson.OFF:
		GameManager.release_garden_lesson_gold(self)
	_lesson = GardenLesson.OFF
	_tutorial_crop = ""
	_tutorial_plot = null
	_tutorial_plant.clear()
	_tutorial_produce = 0
	if is_instance_valid(_lesson_trail):
		_lesson_trail.clear()


func _nearest_empty_plot() -> Node3D:
	var nearest: Node3D
	var distance := INF
	var origin := player.global_position
	for plot in plots:
		if not _lesson_plot_is_empty(plot):
			continue
		var candidate := origin.distance_squared_to(plot.global_position)
		if candidate < distance:
			distance = candidate
			nearest = plot
	return nearest


func _lesson_plot_is_empty(plot: Node3D) -> bool:
	return is_instance_valid(plot) and not plot.is_queued_for_deletion() \
		and plot.is_visible_in_tree() and not data.plots.has(_plot_key(plot))


func _update_lesson_trail(delta: float) -> void:
	if opened or talking or not player.can_interact() or GameManager.is_changing():
		_lesson_trail.clear()
		return
	if not _lesson_plot_is_empty(_tutorial_plot):
		_tutorial_plot = _nearest_empty_plot()
		if _tutorial_plot == null:
			_cancel_garden_lesson()
			return
		_update_lesson_overlay()
	var offset := _tutorial_plot.global_position - player.global_position
	if Vector2(offset.x, offset.z).length() < INTERACTION_DISTANCE:
		_lesson_trail.clear()
		return
	var occupied: Array[Vector3] = []
	for plot in plots:
		if is_instance_valid(plot) and data.plots.has(_plot_key(plot)):
			occupied.append(plot.global_position)
	_lesson_trail.update_trail(delta, player, _tutorial_plot, _lesson_aisle, occupied)


func _plot_record(plot: Node3D) -> Dictionary:
	if plot == _tutorial_plot and not _tutorial_plant.is_empty():
		return _tutorial_plant
	return data.plots.get(_plot_key(plot), {})


func _make_merchant() -> void:
	var merchant := Node3D.new()
	merchant.name = "SeedMerchant"
	merchant.position = merchant_position
	add_child(merchant)
	var body := Sprite3D.new()
	body.texture = preload("res://assets/monsters/mushroom/mushroom_sprite_sheet.png")
	body.hframes = 3
	body.vframes = 6
	body.frame = 0
	body.pixel_size = 0.055
	body.position.y = 0.8
	body.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	body.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	merchant.add_child(body)
	var label := Label3D.new()
	label.text = merchant_title if offers_trading() else "Mushroom"
	label.position.y = 1.65
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 42
	label.font = ART.font()
	label.outline_size = 10
	merchant.add_child(label)

func _make_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 110
	add_child(canvas)
	ui_root = Control.new()
	ui_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(ui_root)
	ui_root.theme = InventoryMenu._panel.theme
	shop_backdrop = Control.new()
	shop_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(shop_backdrop)
	shop_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ART.add_background(shop_backdrop)
	shop_backdrop.hide()
	hint = Label3D.new()
	hint.name = "PlotHint"
	hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hint.no_depth_test = true
	hint.font_size = 42
	hint.font = ART.font()
	hint.outline_size = 8
	hint.pixel_size = 0.008
	add_child(hint)
	panel = PanelContainer.new()
	panel.name = "FarmPanel"
	panel.visibility_changed.connect(func(): shop_backdrop.visible = panel.visible)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", ART.skin("panel", 18))
	panel.theme = InventoryMenu._panel.theme
	ui_root.add_child(panel)
	_build_sell_modal()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	shop_body = BoxContainer.new()
	shop_body.name = "ShopBody"
	shop_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_body.add_theme_constant_override("separation", 16)
	box.add_child(shop_body)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_body.add_child(scroll)
	harvest_result = _shop_label(shop_body, "", 22, ART.INK)
	harvest_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	harvest_result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	harvest_result.size_flags_vertical = Control.SIZE_EXPAND_FILL
	harvest_result.hide()
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)
	title = Label.new()
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_font_override("font", ART.font())
	title.add_theme_color_override("font_color", ART.RED)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	box.move_child(title, 0) # Keep merchant name/Gold visible while item rows scroll.
	trade_tabs = HBoxContainer.new()
	trade_tabs.name = "TradeTabs"
	trade_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(trade_tabs)
	box.move_child(trade_tabs, 1)
	for mode: String in ["buy", "sell"]:
		var tab := Button.new()
		tab.name = "BuyTab" if mode == "buy" else "SellTab"
		var tab_caption := "Mua" if mode == "buy" else "Bán"
		tab.text = ""
		tab.toggle_mode = true
		tab.custom_minimum_size = Vector2(172, 42)
		tab.pressed.connect(_select_trade_tab.bind(mode))
		trade_tabs.add_child(tab)
		var centered_text := Label.new()
		centered_text.name = "CenteredText"
		centered_text.text = tab_caption
		centered_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		centered_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		centered_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		centered_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tab.add_child(centered_text)
	choices = GridContainer.new()
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices.columns = 1
	content.add_child(choices)
	_build_shop_detail()
	shop_wallet = Label.new()
	shop_wallet.name = "ShopWallet"
	shop_wallet.add_theme_font_size_override("font_size", 20)
	shop_wallet.add_theme_color_override("font_color", ART.RED)
	var shop_header := HBoxContainer.new()
	shop_header.name = "ShopHeader"
	shop_header.add_theme_constant_override("separation", 12)
	box.add_child(shop_header)
	box.move_child(shop_header, 0)
	title.reparent(shop_header)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shop_wallet.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shop_header.add_child(shop_wallet)
	shop_close = ART.close_button(_back, "Đóng bảng")
	shop_header.add_child(shop_close)
	shop_notice = Label.new()
	shop_notice.name = "ShopNotice"
	shop_notice.add_theme_font_size_override("font_size", 14)
	shop_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(shop_notice)
	close_button = Button.new()
	close_button.text = "Rời đi · Esc"
	close_button.pressed.connect(_back)
	box.add_child(close_button)
	get_viewport().size_changed.connect(_layout_ui)
	_layout_ui()
	panel.hide()

func _layout_ui() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var portrait := viewport_size.x < viewport_size.y
	var design := Vector2(540, 960) if portrait else Vector2(960, 540)
	var factor := maxf(0.1, minf(viewport_size.x / design.x, viewport_size.y / design.y))
	ui_root.scale = Vector2.ONE * factor
	ui_root.size = viewport_size / factor
	_update_lesson_overlay()
	var trading := menu_page in ["trade", "shop", "brew"]
	panel.size = ui_root.size - Vector2(32, 32) if trading else Vector2(minf(560, ui_root.size.x - 32), minf(480, ui_root.size.y - 32))
	panel.position = (ui_root.size - panel.size) * 0.5
	if is_instance_valid(sell_modal):
		sell_modal.size = ui_root.size
		sell_dialog.size = Vector2(minf(480, ui_root.size.x - 48), 156)
		sell_dialog.position = (ui_root.size - sell_dialog.size) * 0.5
	shop_body.vertical = not trading or portrait
	var gap := 22 if menu_page == "trade" and MOBILE.is_mobile_device() else 10
	choices.add_theme_constant_override("h_separation", gap)
	choices.add_theme_constant_override("v_separation", gap)
	choices.columns = (2 if portrait or menu_page == "shop" else 3) if trading else 1
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if menu_page == "shop" else ScrollContainer.SCROLL_MODE_AUTO
	# ScrollContainer must reserve actual width for the one-column plot menu.
	choices.custom_minimum_size.x = 0.0 if trading else maxf(220.0, minf(440.0, panel.size.x - 72.0))
	shop_detail.visible = trading
	shop_detail.custom_minimum_size = Vector2(0, 210) if portrait else Vector2(232, 0)
	shop_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL if portrait else Control.SIZE_FILL
	shop_detail.size_flags_vertical = Control.SIZE_FILL if portrait else Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if trading else HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26 if trading else 22)
	shop_wallet.visible = trading and menu_page != "brew"
	shop_close.visible = trading
	shop_notice.visible = trading

func _build_shop_detail() -> void:
	shop_detail = PanelContainer.new()
	shop_detail.name = "ShopItemDetail"
	shop_detail.add_theme_stylebox_override("panel", ART.skin("panel", 14))
	shop_body.add_child(shop_detail)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	shop_detail.add_child(stack)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	stack.add_child(header)
	shop_item_icon = TextureRect.new()
	shop_item_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shop_item_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shop_item_icon.custom_minimum_size = Vector2(48, 48)
	header.add_child(shop_item_icon)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(names)
	shop_item_type = _shop_label(names, "VẬT PHẨM", 12, ART.MUTED)
	shop_item_name = _shop_label(names, "", 18, ART.RED)
	shop_item_price = _shop_label(stack, "", 18, ART.RED)
	shop_item_count = _shop_label(stack, "", 14, ART.MUTED)
	stack.add_child(HSeparator.new())
	var detail_scroll := ScrollContainer.new()
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(detail_scroll)
	shop_item_description = _shop_label(detail_scroll, "", 16, ART.INK)
	shop_item_description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_detail.hide()

func _shop_label(parent: Node, caption: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size + 2)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _preview_shop_item(id: String, price: int, selling: bool, count: int) -> void:
	if selling and not GameManager.inventory.items.has(id):
		return # A sold card can still have a queued hover/focus callback this frame.
	shop_selection = id
	var definition := str(GameManager.inventory.items[id].definition) if selling else id
	var info := _equipment_data(definition)
	shop_item_icon.texture = _equipment_texture(definition)
	shop_item_name.text = str(info.name)
	shop_item_type.text = str(ITEM_CATALOG.SLOTS.get(str(info.get("slot", "")), "Vật phẩm")).to_upper()
	shop_item_description.text = str(info.get("description", ""))
	shop_item_price.text = ("Bán: +%d Vàng / món" if selling else "Mua: %d Vàng") % price
	shop_item_price.add_theme_color_override("font_color", ART.GREEN if selling or GameManager.gold >= price else ART.RED)
	var owned := 0
	for item: Dictionary in GameManager.inventory.items.values():
		if str(item.definition) == definition: owned += int(item.get("count", 1))
	shop_item_count.text = "Trong túi: %d" % owned
	if selling: shop_item_count.text += " · Bán từng món"

func _shop_card(id: String, definition: String, price: int, selling: bool, count: int, available: bool) -> Button:
	var info := _equipment_data(definition)
	var card := MERCHANT_CARD.new()
	card.name = ("Sell_" if selling else "Buy_") + id
	var category := str(ITEM_CATALOG.SLOTS.get(str(info.get("slot", "")), "Vật phẩm"))
	var stats := str(info.get("short_stats", info.get("effect", "")))
	if str(info.get("slot", "")) == "consumable": stats = str(info.get("description", "")).get_slice(".", 0)
	card.configure(str(info.name), _equipment_texture(definition), category, stats, price, selling, available, count, "", "", false, MOBILE.is_mobile_device())
	card.disabled = not available
	choices.add_child(card)
	card.mouse_entered.connect(_preview_shop_item.bind(id, price, selling, count))
	card.focus_entered.connect(_preview_shop_item.bind(id, price, selling, count))
	card.pressed.connect(_trade_item.bind("sell" if selling else "buy", id))
	if shop_selection == id or shop_item_name.text.is_empty(): _preview_shop_item(id, price, selling, count)
	return card

func _build_sell_modal() -> void:
	sell_modal = ColorRect.new()
	sell_modal.name = "SellConfirmation"
	sell_modal.color = Color(0, 0, 0, 0.72)
	sell_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	sell_modal.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			sell_modal.accept_event()
			# Keep the backdrop in place for the whole tap, including touch-emulated mouse input.
			if not event.pressed:
				_cancel_sell.call_deferred()
	)
	ui_root.add_child(sell_modal)
	sell_dialog = PanelContainer.new()
	sell_dialog.name = "Dialog"
	sell_dialog.add_theme_stylebox_override("panel", ART.skin("panel", 18))
	sell_modal.add_child(sell_dialog)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	sell_dialog.add_child(body)
	sell_question = Label.new()
	sell_question.text = "Bạn có xác nhận bán vật phẩm này không?"
	sell_question.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sell_question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sell_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sell_question.custom_minimum_size.x = 406
	sell_question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sell_question.add_theme_font_size_override("font_size", 18)
	body.add_child(sell_question)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	body.add_child(buttons)
	var yes := Button.new()
	yes.text = "Có"
	yes.alignment = HORIZONTAL_ALIGNMENT_CENTER
	yes.custom_minimum_size = Vector2(100, 38)
	yes.pressed.connect(_accept_trade)
	ART.style_button(yes)
	buttons.add_child(yes)
	sell_no = Button.new()
	sell_no.text = "Không"
	sell_no.alignment = HORIZONTAL_ALIGNMENT_CENTER
	sell_no.custom_minimum_size = Vector2(100, 38)
	sell_no.pressed.connect(_cancel_sell)
	ART.style_button(sell_no)
	buttons.add_child(sell_no)
	for button in [yes, sell_no]:
		var other: NodePath = button.get_path_to(sell_no if button == yes else yes)
		button.focus_next = other
		button.focus_previous = other
		button.focus_neighbor_left = other
		button.focus_neighbor_right = other
		button.focus_neighbor_top = other
		button.focus_neighbor_bottom = other
	sell_modal.hide()

func _open_trade_confirmation(mode: String, question: String) -> void:
	_trade_confirmation = mode
	shop_close.disabled = true
	panel.process_mode = Node.PROCESS_MODE_DISABLED
	sell_question.text = question
	sell_modal.show()
	sell_no.grab_focus()

func _request_sell(uid: String) -> void:
	if sell_modal.visible or not GameManager.inventory.items.has(uid):
		return
	_sell_pending_uid = uid
	_open_trade_confirmation("sell", "Bạn có xác nhận bán vật phẩm này không?")

func _request_buy(id: String) -> void:
	if sell_modal.visible or not trade_offers().has(id):
		return
	_buy_pending_id = id
	_open_trade_confirmation("buy", "Mua %s với %d Vàng?" % [
		_equipment_data(id).name, int(trade_offers()[id])])

func _cancel_sell() -> void:
	_trade_confirmation = ""
	_sell_pending_uid = ""
	_buy_pending_id = ""
	_pending_service = ""
	sell_modal.hide()
	shop_close.disabled = false
	panel.process_mode = Node.PROCESS_MODE_INHERIT
	if opened and is_instance_valid(close_button):
		close_button.grab_focus()

func _accept_trade() -> void:
	if _trade_confirmation == "sell":
		_accept_sell()
	elif _trade_confirmation == "buy":
		_confirm_trade("buy", _buy_pending_id)
	elif _trade_confirmation in ["seed", "seed_sell", "brew"]:
		_confirm_service()

func _accept_sell() -> void:
	_confirm_trade("sell", _sell_pending_uid)

func _confirm_trade(mode: String, id: String) -> void:
	if _trade_busy or not sell_modal.visible or mode != _trade_confirmation:
		return
	_trade_busy = true
	_cancel_sell()
	var safe := not has_method("_shop_is_safe") or bool(call("_shop_is_safe"))
	var accepted := false
	if opened and menu_page == "trade" and trade_mode == mode and offers_trading() and safe and not GameManager.is_changing():
		if mode == "sell":
			accepted = GameManager.sell_trade_item(id)
			if accepted and not GameManager.inventory.items.has(id):
				shop_selection = ""
		else:
			accepted = GameManager.buy_trade_item(id, trade_offers(), $SeedMerchant.global_position)
	if mode == "sell":
		trade_notice = "Đã bán." if accepted else "Không thể bán vật phẩm này."
	else:
		trade_notice = "Đã mua." if accepted else "Không thể giao dịch. Kiểm tra Vàng hoặc vật phẩm."
	_trade_busy = false
	if opened:
		_refresh_menu()

func _process(delta: float) -> void:
	if _lesson_trail != null and _lesson == GardenLesson.PLANT:
		_update_lesson_trail(delta)
	refresh_timer += delta
	if refresh_timer >= 0.5:
		refresh_timer = 0.0
		_update_crops()
		if _lesson == GardenLesson.GROW and _crop_ready(_tutorial_plant):
			_lesson = GardenLesson.HARVEST
			_update_lesson_overlay()
	if opened or talking or not player.can_interact():
		hint.text = ""
		return
	var near := _nearest()
	if near != null:
		hint.global_position = near.global_position + Vector3.UP * 2.6
	if near == null:
		hint.text = ""
	elif near == $SeedMerchant:
		hint.text = "F: Nói chuyện với thương nhân" if offers_trading() else "F: Nói chuyện với người làm vườn"
	else:
		var planted := _plot_record(near)
		if planted.is_empty():
			hint.text = "F: Trồng hạt hướng dẫn" if near == _tutorial_plot else "F: Chọn hạt và trồng"
		else:
			hint.text = "F: Thu hoạch · 3 nhịp" if _crop_ready(planted) else "Đang lớn: %ds" % ceili(maxf(0.0, _crop_grow_seconds(planted) - _crop_age(planted)))
			if near == _tutorial_plot:
				hint.text = "Cây hướng dẫn · " + hint.text

func _nearest() -> Node3D:
	if is_instance_valid(_tutorial_plot):
		var offset := _tutorial_plot.global_position - player.global_position
		if Vector2(offset.x, offset.z).length() < INTERACTION_DISTANCE:
			return _tutorial_plot
	var nearest: Node3D = null
	var best := INTERACTION_DISTANCE
	for node: Node3D in plots + [$SeedMerchant]:
		var p := node.global_position - player.global_position
		var distance := Vector2(p.x, p.z).length()
		if distance < best:
			best = distance
			nearest = node
	return nearest

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_trade_finger = -1


# Capture above Button so a swipe starting on artwork never opens a purchase.
func _trade_touch(event: InputEvent) -> bool:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return false
	var local: Vector2 = scroll.get_global_transform_with_canvas().affine_inverse() * event.position
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		if not Rect2(Vector2.ZERO, scroll.size).has_point(local):
			return false
		if _trade_finger == -1:
			_trade_finger = event.index
			_trade_origin = local
			_trade_scroll_start = scroll.scroll_vertical
			_trade_dragged = false
		return true
	if event.index != _trade_finger:
		return false
	var offset := local - _trade_origin
	_trade_dragged = _trade_dragged or offset.length() > 10.0
	if event is InputEventScreenDrag:
		if _trade_dragged:
			scroll.scroll_vertical = _trade_scroll_start - roundi(offset.y)
		return true
	_trade_finger = -1
	if not event.canceled and not _trade_dragged and Rect2(Vector2.ZERO, scroll.size).has_point(local):
		for card in choices.get_children():
			if card is Button and card.is_visible_in_tree():
				var point: Vector2 = card.get_global_transform_with_canvas().affine_inverse() * event.position
				if Rect2(Vector2.ZERO, card.size).has_point(point):
					card.mouse_entered.emit()
					if not card.disabled:
						card.pressed.emit()
					break
	return true


func _input(event: InputEvent) -> void:
	if opened and menu_page == "trade" and not sell_modal.visible and MOBILE.is_mobile_device() and _trade_touch(event):
		get_viewport().set_input_as_handled()
		return
	# F opens the merchant. Once the shop is up, selection uses click or ui_accept.
	if opened and (menu_page == "trade" or sell_modal.visible) and event.is_action("interact"):
		get_viewport().set_input_as_handled()
		return
	if opened and menu_page == "harvest" and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		if is_instance_valid(timing):
			timing.attempt()
		return
	# Close the modal before the pause menu sees Escape.
	if opened and event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if sell_modal.visible:
			_cancel_sell()
		else:
			_back()

func _unhandled_input(event: InputEvent) -> void:
	if talking:
		if event.is_action_pressed("ui_cancel") and not event.is_echo():
			requested_merchant_page = ""
			Dialogic.end_timeline(true)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("interact") and not event.is_echo():
			if Dialogic.current_state == Dialogic.States.AWAITING_CHOICE:
				Dialogic.Choices.select_focused_choice()
			elif Dialogic.current_state == Dialogic.States.REVEALING_TEXT:
				Dialogic.Text.skip_text_reveal()
			elif Dialogic.current_state == Dialogic.States.IDLE:
				Dialogic.handle_next_event()
			get_viewport().set_input_as_handled()
		return
	if opened:
		if sell_modal.visible:
			return
		if event.is_action_pressed("interact") and not event.is_echo():
			var focused := get_viewport().gui_get_focus_owner() as Button
			if focused != null and not focused.disabled and panel.is_ancestor_of(focused):
				focused.pressed.emit()
			get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("interact") or event.is_echo() or not player.can_interact():
		return
	var near := _nearest()
	if near == null:
		return
	get_viewport().set_input_as_handled()
	if near == $SeedMerchant:
		_open(null)
	else:
		var planted := _plot_record(near)
		if planted.is_empty():
			_open(near)
		elif _crop_ready(planted):
			if near == _tutorial_plot:
				_lesson = GardenLesson.TIMING
			_start_interaction()
			_show_panel(near, "harvest")

func _talk() -> void:
	if talking or opened or not player.can_interact() or Dialogic.current_timeline != null:
		return
	talking = true
	requested_merchant_page = ""
	_start_interaction()
	Dialogic.signal_event.connect(_on_merchant_signal)
	Dialogic.Choices.use_input_action = true
	Dialogic.start("res://dialog/timelines/seed_merchant.dtl")
	await Dialogic.timeline_ended
	if Dialogic.signal_event.is_connected(_on_merchant_signal):
		Dialogic.signal_event.disconnect(_on_merchant_signal)
	talking = false
	var page := requested_merchant_page
	requested_merchant_page = ""
	if page != "" and is_inside_tree() and not GameManager.is_changing():
		_show_panel(null, page)
	else:
		_finish_interaction()

func _on_merchant_signal(argument: Variant) -> void:
	if not talking:
		return
	if argument == "seed_shop":
		requested_merchant_page = "shop"
	elif argument == "garden_tutorial" and _lesson_overlay != null:
		_start_garden_lesson()
		requested_merchant_page = "shop"

func offers_trading() -> bool:
	return false

func trade_offers() -> Dictionary:
	return GameManager.TRADE_PRICES

func offers_brewing() -> bool:
	return get_parent().scene_file_path == GARDEN_SCENE

func _open(plot: Node3D) -> void:
	if plot == null:
		_talk()
	else:
		_start_interaction()
		_show_panel(plot, "plant")

func _show_panel(plot: Node3D, page: String) -> void:
	if page == "brew" and not offers_brewing():
		_finish_interaction()
		return
	if page == "trade" and not offers_trading():
		_finish_interaction()
		return
	trade_notice = ""
	shop_selection = ""
	if page == "trade":
		trade_mode = "buy"
	target_plot = plot
	menu_page = page
	opened = true
	panel.show()
	_update_lesson_overlay()
	_refresh_menu()

func _start_interaction() -> void:
	old_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.start_talk()

func _finish_interaction() -> void:
	Input.mouse_mode = old_mouse
	if is_instance_valid(player):
		player.finish_talk()

func _plot_key(plot: Node3D) -> String:
	return plot_key_prefix + str(plot.name)

func _back() -> void:
	var return_to_merchant := menu_page == "shop" and _lesson == GardenLesson.OFF
	if menu_page == "shop" and _lesson == GardenLesson.BUY:
		_cancel_garden_lesson()
		return
	_close()
	if return_to_merchant:
		_talk.call_deferred()

func _close() -> void:
	if not opened:
		return
	opened = false
	_trade_finger = -1
	_cancel_sell()
	if is_instance_valid(timing):
		timing.running = false
	if _lesson == GardenLesson.RESULT:
		_clear_garden_lesson()
	elif _lesson == GardenLesson.TIMING and target_plot == _tutorial_plot:
		_lesson = GardenLesson.HARVEST
	panel.hide()
	_finish_interaction()
	_update_lesson_overlay()

func _exit_tree() -> void:
	requested_merchant_page = ""
	_clear_garden_lesson()
	if talking:
		Dialogic.end_timeline(true)
		_finish_interaction()
	_close()

func _refresh_menu() -> void:
	harvest_result.hide()
	scroll.show()
	_layout_ui()
	if is_instance_valid(timing):
		timing.running = false
	timing = null
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and choices.is_ancestor_of(focused):
		focused.release_focus()
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	close_button.text = "Quay lại · Esc" if menu_page in ["shop", "trade"] else "Đóng · Esc"
	close_button.focus_neighbor_top = NodePath()
	close_button.focus_neighbor_bottom = NodePath()
	_trade_finger = -1
	scroll.scroll_vertical = 0
	trade_tabs.visible = menu_page == "trade"
	for tab: Button in trade_tabs.get_children():
		tab.button_pressed = (tab.name == "BuyTab") == (trade_mode == "buy")
		ART.style_tab(tab, tab.button_pressed)
		(tab.get_node("CenteredText") as Label).add_theme_color_override("font_color", ART.GOLD if tab.button_pressed else ART.LIGHT)
	if menu_page == "harvest":
		_build_harvesting()
	elif menu_page == "brew":
		_build_brew_recipes()
	elif menu_page == "trade":
		_build_item_trade()
	elif menu_page == "shop":
		_build_seed_shop()
	else:
		_build_seed_choices()
	# The previous tab's cards may have enlarged PanelContainer's minimum size.
	# Reconcile geometry after rebuilding the actual list, including an empty Sell tab.
	_layout_ui.call_deferred()
	_focus_first.call_deferred()

func _build_item_trade() -> void:
	title.text = merchant_title.to_upper()
	shop_wallet.text = "VÍ VÀNG   %d" % GameManager.gold
	shop_notice.text = trade_notice if not trade_notice.is_empty() else ("Chọn thẻ để mua 1 món · Rê chuột / phím hướng để xem" if trade_mode == "buy" else "Chọn thẻ để bán 1 món · Đồ đang trang bị được giữ lại")
	if MOBILE.is_mobile_device() and trade_notice.is_empty():
		shop_notice.text = "Vuốt để xem thêm · Chạm một món để xác nhận mua hoặc bán"
	if MOBILE.is_mobile_device():
		close_button.text = "Quay lại"
	shop_notice.add_theme_color_override("font_color", ART.GREEN if not trade_notice.is_empty() else ART.MUTED)
	shop_item_name.text = ""
	if trade_mode == "buy":
		var offers := trade_offers()
		for id: String in offers:
			var cost := int(offers[id])
			_shop_card(id, id, cost, false, 1, not GameManager.has_checkpoint_conflict() and GameManager.gold >= cost)
	else:
		var count := 0
		for uid: String in GameManager.inventory.items:
			if uid in GameManager.inventory.equipped.values(): continue
			var item: Dictionary = GameManager.inventory.items[uid]
			if str(item.definition) == "starter_blade" or not ITEM_CATALOG.item(item.definition).get("sellable", true): continue
			var price := GameManager.trade_sell_price(str(item.definition))
			if price <= 0: continue
			_shop_card(uid, str(item.definition), price, true, int(item.get("count", 1)), not GameManager.has_checkpoint_conflict() and GameManager.flags.get("thrown_main_weapon", {}).is_empty())
			count += 1
		if count == 0:
			shop_selection = ""
			shop_item_icon.texture = ART.icon("inventory")
			shop_item_name.text = "Không có đồ dư"
			shop_item_type.text = "HÀNH TRANG"
			shop_item_description.text = "Vật phẩm nhiệm vụ và đồ đang trang bị không xuất hiện trong danh sách bán."
			shop_item_price.text = ""
			shop_item_count.text = ""

func _select_trade_tab(mode: String) -> void:
	if not opened or menu_page != "trade" or sell_modal.visible or mode not in ["buy", "sell"]:
		return
	trade_mode = mode
	trade_notice = ""
	shop_selection = ""
	_refresh_menu()

func _trade_item(action: String, id: String) -> void:
	if not opened or menu_page != "trade" or action != trade_mode or not offers_trading() or GameManager.is_changing():
		return
	if sell_modal.visible:
		return
	if action == "sell":
		_request_sell(id)
		return
	_request_buy(id)

func _build_seed_choices() -> void:
	if _lesson == GardenLesson.PLANT and target_plot == _tutorial_plot:
		title.text = "3/6  Chọn hạt hướng dẫn"
		var index := CROPS.find(_tutorial_crop)
		var button := _panel_button("Hạt %s · 1" % NAMES[index], InventoryMenu._farm_icon("seeds", _tutorial_crop))
		button.disabled = GameManager.has_checkpoint_conflict()
		button.pressed.connect(_choose.bind(index))
		return
	title.text = "Chọn hạt để trồng"
	var available := 0
	for i in range(CROPS.size()):
		var index := i
		var count := int(data.seeds.get(CROPS[i], 0))
		if count <= 0:
			continue
		available += 1
		var button := _panel_button("Hạt %s · %d" % [NAMES[i], count], InventoryMenu._farm_icon("seeds", CROPS[i]))
		button.disabled = GameManager.has_checkpoint_conflict()
		button.pressed.connect(func(): _choose(index))
	if available == 0:
		var padding := MarginContainer.new()
		padding.add_theme_constant_override("margin_left", 12)
		choices.add_child(padding)
		var empty_label := _shop_label(padding, "Không có hạt giống.", 18, ART.RED)
		empty_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		empty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_label.custom_minimum_size.x = 220.0

func _panel_button(text: String, icon: Texture2D) -> Button:
	var button := Button.new()
	button.text = text
	button.icon = icon
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 54)
	button.add_theme_constant_override("icon_max_width", 36)
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	choices.add_child(button)
	return button

func _service_header(caption: String, instructions: String) -> void:
	title.text = caption
	shop_wallet.text = "VÍ VÀNG   %d" % GameManager.gold
	shop_notice.text = trade_notice if not trade_notice.is_empty() else instructions
	shop_notice.add_theme_color_override("font_color", ART.GREEN if not trade_notice.is_empty() else ART.MUTED)
	shop_item_name.text = ""

func _build_seed_shop() -> void:
	var tutorial := _lesson == GardenLesson.BUY
	_service_header("MUA HẠT GIỐNG", _lesson_message() if tutorial else "Chọn hạt để xem giá và mua.")
	for index in CROPS.size():
		var crop: String = CROPS[index]
		var available := not GameManager.has_checkpoint_conflict() and not GameManager.is_changing() and GameManager.gold >= SEED_OFFER.gold
		var summary := "Hạt hướng dẫn · Lớn sau %d giây" % TUTORIAL_GROW_SECONDS if tutorial else "Có %d hạt · Lớn sau 90 giây" % int(data.seeds.get(crop, 0))
		var card := _service_card(crop, "Hạt " + NAMES[index], InventoryMenu._farm_icon("seeds", crop), "Hạt giống", summary, available, "%d Vàng" % SEED_OFFER.gold, "MUA %d HẠT" % SEED_OFFER.count if available else ("THIẾU VÀNG" if GameManager.gold < SEED_OFFER.gold else "TẠM KHÓA"))
		card.name = "Seed_" + crop
		card.pressed.connect(_choose.bind(index))
		if not tutorial and int(data.seeds.get(crop, 0)) > 0:
			var sell_available := not GameManager.has_checkpoint_conflict() and not GameManager.is_changing()
			var sell_card := _service_card(crop + "_sell", "Hạt " + NAMES[index],
				InventoryMenu._farm_icon("seeds", crop), "Bán hạt", summary, sell_available,
				"+%d Vàng" % SEED_SELL_PRICE, "BÁN 1 HẠT")
			sell_card.name = "SellSeed_" + crop
			sell_card.pressed.connect(_request_seed_sale.bind(crop))
		if tutorial and available:
			var arrow := Label.new()
			arrow.name = "LessonArrow"
			arrow.text = "➜"
			arrow.position = Vector2(10, 6)
			arrow.add_theme_font_size_override("font_size", 23)
			arrow.add_theme_color_override("font_color", ART.RED)
			arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(arrow)
	_update_seed_arrow()


func _update_seed_arrow() -> void:
	if _lesson != GardenLesson.BUY or menu_page != "shop":
		return
	for card in choices.get_children():
		var arrow := card.get_node_or_null("LessonArrow") as Label
		if arrow != null:
			arrow.visible = card.get_meta("service_id") == shop_selection and not card.disabled

func _service_card(id: String, caption: String, icon: Texture2D, category: String, summary: String, available: bool, cost: String, action: String) -> Button:
	var card := MERCHANT_CARD.new()
	card.configure(caption, icon, category, summary, 0, false, available, 1, cost, action, menu_page in ["shop", "brew"])
	card.set_meta("service_id", id)
	card.disabled = not available
	card.focus_mode = Control.FOCUS_ALL if available else Control.FOCUS_NONE
	choices.add_child(card)
	card.mouse_entered.connect(_preview_service.bind(id))
	card.focus_entered.connect(_preview_service.bind(id))
	if shop_selection == id or (shop_selection.is_empty() and shop_item_name.text.is_empty()):
		_preview_service(id)
	return card

func _recipe_ingredients(id: String) -> String:
	if id == "moon_brew":
		return "Nguyệt thảo · %d / 1\nDứa · %d / 1" % [_inventory_count("moon_herb"), _produce_count("pineapple")]
	var lines := PackedStringArray()
	for crop: String in RECIPES[id]:
		lines.append("%s · %d / 1" % [NAMES[CROPS.find(crop)], _produce_count(crop)])
	return "\n".join(lines)

func _inventory_count(definition: String) -> int:
	var count := 0
	for item: Dictionary in GameManager.inventory.items.values():
		if str(item.definition) == definition:
			count += int(item.get("count", 1))
	return count

func _preview_service(id: String) -> void:
	shop_selection = id
	if menu_page == "shop":
		var selling := id.ends_with("_sell")
		var crop := id.trim_suffix("_sell") if selling else id
		var index := CROPS.find(crop)
		if index < 0:
			return
		shop_item_icon.texture = InventoryMenu._farm_icon("seeds", crop)
		shop_item_type.text = "HẠT GIỐNG"
		shop_item_name.text = "Hạt " + NAMES[index]
		shop_item_price.text = ("Bán: %d Vàng / 1 hạt" % SEED_SELL_PRICE) if selling else ("Mua: %d Vàng / %d hạt" % [SEED_OFFER.gold, SEED_OFFER.count])
		shop_item_price.add_theme_color_override("font_color", ART.GREEN if selling or GameManager.gold >= SEED_OFFER.gold else ART.RED)
		shop_item_count.text = "Trong túi: %d hạt\nĐã thu hoạch: %d" % [int(data.seeds.get(crop, 0)), _produce_count(crop)]
		shop_item_description.text = "Hạt dành cho lượt hướng dẫn. Vàng được hoàn khi kết thúc." if _lesson == GardenLesson.BUY else "Gieo trên một ô đất trống. Cây lớn sau 90 giây. Thu hoạch nhận 1 nông sản; đúng cả 3 nhịp nhận 2."
		_update_seed_arrow()
	elif menu_page == "brew":
		var definition := "healing_potion" if id == "moon_brew" else id
		var info := _equipment_data(definition)
		var amount := 2 if id == "moon_brew" else 1
		var available := _can_brew_moon() if id == "moon_brew" else _can_brew(id)
		shop_item_icon.texture = _equipment_texture(definition)
		shop_item_type.text = "CÔNG THỨC ÁNH TRĂNG" if id == "moon_brew" else "CÔNG THỨC THUỐC"
		shop_item_name.text = str(info.name)
		shop_item_price.text = "Điều chế: nhận %d bình" % amount
		shop_item_price.add_theme_color_override("font_color", ART.GREEN if available else ART.RED)
		shop_item_count.text = "Trong túi: %d bình" % _inventory_count(definition)
		shop_item_description.text = "Nguyên liệu (đang có / cần)\n%s\n\n%s" % [_recipe_ingredients(id), str(info.get("description", ""))]

func _build_brew_recipes() -> void:
	_service_header("ĐIỀU CHẾ THUỐC", "Chọn thẻ để điều chế · Nguyên liệu đang có / cần trong khung chi tiết")
	for potion: String in RECIPES:
		var available := _can_brew(potion)
		var card := _service_card(potion, str(_equipment_data(potion).name), _equipment_texture(potion), "Thuốc", _recipe_ingredients(potion), available, "Nhận 1 bình", "ĐIỀU CHẾ" if available else ("TẠM KHÓA" if GameManager.has_checkpoint_conflict() else "THIẾU NGUYÊN LIỆU"))
		card.name = potion
		card.pressed.connect(_request_brew.bind(potion))
	var available := _can_brew_moon()
	var moon_card := _service_card("moon_brew", "Bình hồi phục ×2", _equipment_texture("healing_potion"), "Ánh trăng", _recipe_ingredients("moon_brew"), available, "Nhận 2 bình", "ĐIỀU CHẾ" if available else ("TẠM KHÓA" if GameManager.has_checkpoint_conflict() else "THIẾU NGUYÊN LIỆU"))
	moon_card.name = "moon_brew"
	moon_card.pressed.connect(_request_brew.bind("moon_brew"))

func _request_brew(recipe: String) -> void:
	if sell_modal.visible or not opened or menu_page != "brew":
		return
	var ingredients := PackedStringArray()
	var potion := recipe
	var count := 1
	if recipe == "moon_brew":
		if not _can_brew_moon():
			return
		ingredients.append("1 Nguyệt thảo")
		ingredients.append("1 Dứa")
		potion = "healing_potion"
		count = 2
	elif _can_brew(recipe):
		for crop: String in RECIPES[recipe]:
			ingredients.append("1 " + NAMES[CROPS.find(crop)])
	else:
		return
	_pending_service = recipe
	_open_trade_confirmation("brew", "Dùng %s để nhận %d %s?" % [
		" + ".join(ingredients), count, _equipment_data(potion).name])


func _confirm_service() -> void:
	if _trade_busy or not sell_modal.visible:
		return
	var mode := _trade_confirmation
	var entry := _pending_service
	_trade_busy = true
	_cancel_sell()
	if opened and not GameManager.has_checkpoint_conflict() and not GameManager.is_changing():
		if mode == "seed" and menu_page == "shop":
			_buy_seed(entry)
		elif mode == "seed_sell" and menu_page == "shop":
			_sell_seed(entry)
		elif mode == "brew" and menu_page == "brew":
			if not (_can_brew_moon() if entry == "moon_brew" else _can_brew(entry)):
				trade_notice = "Thiếu nguyên liệu để điều chế."
				_refresh_menu()
			elif entry == "moon_brew":
				_brew_moon()
			else:
				_brew(entry)
	_trade_busy = false


func _request_seed_sale(crop: String) -> void:
	if not opened or menu_page != "shop" or sell_modal.visible or _lesson == GardenLesson.BUY:
		return
	if crop not in CROPS or int(data.seeds.get(crop, 0)) <= 0:
		return
	_pending_service = crop
	_open_trade_confirmation("seed_sell", "Bán 1 hạt %s lấy %d Vàng?" % [NAMES[CROPS.find(crop)], SEED_SELL_PRICE])


func _sell_seed(crop: String) -> void:
	if _lesson == GardenLesson.BUY or crop not in CROPS or int(data.seeds.get(crop, 0)) <= 0:
		return
	data.seeds[crop] = int(data.seeds[crop]) - 1
	shop_selection = crop
	trade_notice = "Đã bán 1 hạt %s." % NAMES[CROPS.find(crop)]
	GameManager.gold += SEED_SELL_PRICE
	GameManager.gold_changed.emit(GameManager.gold, SEED_SELL_PRICE)
	_save()
	_refresh_menu()


func _buy_seed(crop: String) -> void:
	if crop not in CROPS or GameManager.gold < SEED_OFFER.gold:
		trade_notice = "Không đủ vàng để mua hạt."
		_refresh_menu()
		return
	if _lesson == GardenLesson.BUY:
		var plot := _nearest_empty_plot()
		if plot == null:
			trade_notice = "Cần một ô đất trống để thực hành."
			_refresh_menu()
			return
		if not GameManager.hold_garden_lesson_gold(self, SEED_OFFER.gold):
			return
		_tutorial_crop = crop
		_tutorial_plot = plot
		_lesson = GardenLesson.PLANT
		_close()
		return
	var index := CROPS.find(crop)
	shop_selection = crop
	trade_notice = "Đã mua %d hạt %s." % [SEED_OFFER.count, NAMES[index]]
	GameManager.gold -= SEED_OFFER.gold
	data.seeds[crop] = int(data.seeds.get(crop, 0)) + SEED_OFFER.count
	_save()
	GameManager.skill_progress_changed.emit()
	_present_farm_reward("seeds", crop, SEED_OFFER.count, $SeedMerchant.global_position)
	_refresh_menu()


func _present_farm_reward(category: String, crop: String, count: int, origin: Vector3) -> void:
	var label: String = NAMES[CROPS.find(crop)]
	if category == "seeds":
		label = "Hạt " + label
	GameManager.item_reward_received.emit(label, InventoryMenu._farm_icon(category, crop), count, origin)


func _refresh_brew_recipes() -> void:
	_refresh_menu()

func _produce_count(crop: String) -> int:
	return maxi(0, int(data.produce.get(crop, 0)))

func _can_brew(potion: String) -> bool:
	if GameManager.has_checkpoint_conflict() or GameManager.is_changing() or not RECIPES.has(potion):
		return false
	for crop: String in RECIPES[potion]:
		if _produce_count(crop) < 1:
			return false
	return true

func _brew(potion: String) -> void:
	if not opened or menu_page != "brew" or not _can_brew(potion):
		return
	# The low-level grant does not save. Publish both farm and inventory in one update.
	if GameManager.inventory.grant(potion) == "":
		return
	for crop: String in RECIPES[potion]:
		data.produce[crop] = _produce_count(crop) - 1
	shop_selection = potion
	trade_notice = "Đã điều chế 1 %s." % str(_equipment_data(potion).name)
	_save(true)
	GameManager.present_item_receipt(potion, 1, _brewing_origin())
	_refresh_brew_recipes()

func _moon_herb_uid() -> String:
	for uid: String in GameManager.inventory.items:
		if str(GameManager.inventory.items[uid].definition) == "moon_herb":
			return uid
	return ""

func _can_brew_moon() -> bool:
	return not GameManager.has_checkpoint_conflict() and not GameManager.is_changing() and _produce_count("pineapple") > 0 and not _moon_herb_uid().is_empty()

func _brew_moon() -> void:
	if not opened or menu_page != "brew" or not _can_brew_moon():
		return
	var herb := _moon_herb_uid()
	if GameManager.inventory.grant("healing_potion", 2).is_empty():
		return
	GameManager.inventory.items.erase(herb)
	data.produce["pineapple"] = _produce_count("pineapple") - 1
	shop_selection = "moon_brew"
	trade_notice = "Đã điều chế 2 Bình hồi phục."
	_save(true) # Farm and inventory commit in the same existing save transaction.
	GameManager.present_item_receipt("healing_potion", 2, _brewing_origin())
	_refresh_brew_recipes()

func _brewing_origin() -> Vector3:
	var table := get_parent().get_node_or_null("BrewingTable") as Node3D
	return table.global_position if table != null else player.global_position


func _focus_first() -> void:
	if not opened or sell_modal.visible:
		return
	for button in choices.get_children():
		if button is Button and not button.disabled and button.get_meta("service_id", "") == shop_selection and not shop_selection.is_empty():
			button.grab_focus()
			return
	for button in choices.get_children():
		if button is Button and not button.disabled:
			button.grab_focus()
			return
	close_button.grab_focus()

func _choose(index: int) -> void:
	if not opened or GameManager.has_checkpoint_conflict() or GameManager.is_changing() or index < 0 or index >= CROPS.size():
		return
	var crop: String = CROPS[index]
	if menu_page == "shop":
		if sell_modal.visible or GameManager.gold < SEED_OFFER.gold:
			return
		_pending_service = crop
		_open_trade_confirmation("seed", "Mua %d hạt %s với %d Vàng?" % [
			SEED_OFFER.count, NAMES[index], SEED_OFFER.gold])
	elif menu_page == "plant":
		_plant_seed(crop)


func _plant_seed(crop: String) -> void:
	if not is_instance_valid(target_plot) or target_plot.is_queued_for_deletion() \
			or not plots.has(target_plot) or not _plot_record(target_plot).is_empty():
		return
	var record := {"crop": crop, "planted_at": Time.get_unix_time_from_system(), "timing_version": 2, "attempts": 0, "hits": 0}
	if target_plot == _tutorial_plot:
		if _lesson != GardenLesson.PLANT or crop != _tutorial_crop:
			return
		_tutorial_plant = record
		_lesson = GardenLesson.GROW
	else:
		if int(data.seeds.get(crop, 0)) <= 0:
			return
		data.seeds[crop] = int(data.seeds[crop]) - 1
		data.plots[_plot_key(target_plot)] = record
		_save()
	_update_crops()
	_close()

func _harvest(plot: Node3D) -> bool:
	if not is_instance_valid(plot) or GameManager.has_checkpoint_conflict():
		return false
	var record := _plot_record(plot)
	var crop := str(record.get("crop", ""))
	if crop not in CROPS or not _crop_ready(record) or int(record.get("attempts", 0)) < HARVEST_ROUNDS:
		return false
	var count := _harvest_yield(record)
	if plot == _tutorial_plot:
		_tutorial_produce = count
		_tutorial_plant.clear()
		_lesson = GardenLesson.RESULT
		_update_crops()
		return true
	var key := _plot_key(plot)
	data.produce[crop] = _produce_count(crop) + count
	data.plots.erase(key)
	_save()
	_update_crops()
	_present_farm_reward("produce", crop, count, plot.global_position)
	return true


func _harvest_yield(record: Dictionary) -> int:
	return 2 if int(record.get("hits", 0)) == HARVEST_ROUNDS else 1

func _save(inventory_changed: bool = false) -> void:
	GameManager.flags[FARM_KEY] = data.duplicate(true)
	if inventory_changed:
		GameManager.notify_inventory_changed()
	else:
		GameManager.save_game()

func _update_crops() -> void:
	for plot in plots:
		var sprite: Sprite3D = sprites[_plot_key(plot)]
		var record := _plot_record(plot)
		var crop := str(record.get("crop", ""))
		if crop not in CROPS:
			sprite.texture = null
			continue
		var stage := "stage4_harvest" if _crop_ready(record) else str(["stage0_seed", "stage1_sprout", "stage2_growing", "stage3_mature"][clampi(int(_crop_age(record) / _crop_grow_seconds(record) * 4.0), 0, 3)])
		var path := CROP_ROOT + crop + "/" + crop + "_" + stage + ".png"
		if sprite.texture == null or sprite.texture.resource_path != path:
			sprite.texture = load(path)


func _crop_age(record: Dictionary) -> float:
	return maxf(0.0, Time.get_unix_time_from_system() - float(record.get("planted_at", Time.get_unix_time_from_system())))

func _crop_ready(record: Dictionary) -> bool:
	if record.is_empty():
		return false
	# Existing active-tending crops keep their progress and are ready for harvest.
	if int(record.get("timing_version", 0)) == 1:
		return true
	return _crop_age(record) >= _crop_grow_seconds(record)


func _crop_grow_seconds(record: Dictionary) -> float:
	if not _tutorial_plant.is_empty() and is_same(record, _tutorial_plant):
		return TUTORIAL_GROW_SECONDS
	return GROW_SECONDS

func _build_harvesting() -> void:
	if not is_instance_valid(target_plot):
		_close()
		return
	var record := _plot_record(target_plot)
	var crop := str(record.get("crop", ""))
	if crop not in CROPS or not _crop_ready(record):
		_close()
		return
	if int(record.get("attempts", 0)) >= HARVEST_ROUNDS:
		_finish_harvest(record)
		return
	var tutorial := target_plot == _tutorial_plot
	title.text = "%sThu hoạch %s · 3 nhịp" % ["5/6  " if tutorial else "", NAMES[CROPS.find(crop)]]
	var instructions := Label.new()
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instructions.text = "Bấm khi vạch sáng vào vùng xanh. Luôn nhận 1 nguyên liệu; đúng cả 3 nhịp nhận 2. Có thể đóng và tiếp tục sau."
	choices.add_child(instructions)
	timing_status = Label.new()
	timing_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	choices.add_child(timing_status)
	timing = HARVEST_TIMING.new()
	if tutorial:
		timing.round_seconds = TUTORIAL_ROUND_SECONDS
	choices.add_child(timing)
	timing.attempted.connect(_on_harvest_attempt)
	var button := _panel_button("Canh nhịp · F / Enter / Space", InventoryMenu._farm_icon("produce", crop))
	button.pressed.connect(timing.attempt)
	_update_harvest_status(record)
	timing.start_round(int(record.get("attempts", 0)))

func _update_harvest_status(record: Dictionary, feedback: String = "") -> void:
	timing_status.text = "%sNhịp %d / 3 · Đúng: %d" % [feedback, mini(3, int(record.get("attempts", 0)) + 1), int(record.get("hits", 0))]

func _on_harvest_attempt(success: bool) -> void:
	if not opened or menu_page != "harvest" or not is_instance_valid(target_plot) or GameManager.has_checkpoint_conflict() or not is_instance_valid(timing) or timing.running:
		return
	var record := _plot_record(target_plot)
	if record.is_empty() or not _crop_ready(record) or int(record.get("attempts", 0)) >= HARVEST_ROUNDS:
		return
	record["attempts"] = int(record.get("attempts", 0)) + 1
	record["hits"] = int(record.get("hits", 0)) + (1 if success else 0)
	if int(record.attempts) >= HARVEST_ROUNDS:
		_finish_harvest(record)
	else:
		if target_plot != _tutorial_plot:
			_save()
		_update_harvest_status(record, "Đúng nhịp! · " if success else "Tiếp tục nhé · ")
		timing.start_round(int(record.attempts))

func _finish_harvest(record: Dictionary) -> void:
	var crop := str(record.crop)
	var count := _harvest_yield(record)
	var tutorial := target_plot == _tutorial_plot
	if not _harvest(target_plot):
		_close()
		return
	menu_page = "harvest_result"
	if is_instance_valid(timing):
		timing.running = false
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	timing = null
	title.text = "6/6  Kết quả hướng dẫn" if tutorial else "Thông báo"
	scroll.hide()
	harvest_result.text = "Đã thu hoạch được +%d %s" % [_tutorial_produce if tutorial else count, NAMES[CROPS.find(crop)]]
	if tutorial:
		harvest_result.text += "\nBạn đã hoàn thành bài Hướng dẫn trồng vườn!"
	harvest_result.show()
	close_button.text = "Xong · Esc"
	close_button.grab_focus()
func _equipment_data(definition: String) -> Dictionary:
	return ITEM_CATALOG.item(definition, GameManager.weapon_evolution_tier())

func _equipment_texture(definition: String) -> Texture2D:
	return ITEM_CATALOG.texture(definition, false, GameManager.weapon_evolution_tier())
