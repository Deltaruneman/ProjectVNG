extends Stage
## Each region owns its enemies and clear flags. Safe landings stay outside territories.
const Art := preload("space_art.gd")
const ARCH := preload("../castle_b2/architecture.gd")
const MANTA := preload("manta.tscn")
const CREATURE := preload("space_creature.gd")
const CHEST := preload("res://levels/objects/experience_point/floor_clear_chest.tscn")
const DOOR := preload("res://levels/objects/door/door.tscn")
const REGIONS := [
	{"title":"I · Bến Tinh Vân", "next":"space_archive", "prev":"garden",
	"back":"space_return", "entry":"space_entry", "exit":"space_dock_exit",
	"rects":[Rect2(-8,30,16,12),Rect2(-2,24,4,6),Rect2(-10,10,20,14),Rect2(-22,14,12,4),Rect2(-34,8,12,18),Rect2(10,14,10,4),Rect2(20,8,14,16),Rect2(-2,0,4,10),Rect2(-8,-12,16,12)],
	"rooms":[Rect2(-10,10,20,14),Rect2(-34,8,12,18),Rect2(20,8,14,16)],
	"labels":["Bến cập sao","Sân tuần tra","Vườn thiên thạch","Kho hàng thất lạc","Cổng đến Thư viện"]},
	{"title":"II · Thư viện Đứt Gãy", "next":"space_bastion", "prev":"space_castle",
	"back":"space_dock_exit", "entry":"space_archive_entry", "exit":"space_archive_exit",
	"rects":[Rect2(-8,30,16,12),Rect2(-2,24,4,6),Rect2(-8,10,16,14),Rect2(-2,4,4,6),Rect2(-30,-8,60,12),Rect2(-30,4,4,6),Rect2(26,4,4,6),Rect2(-34,10,16,14),Rect2(18,10,16,14),Rect2(-2,-14,4,6),Rect2(-8,-26,16,12)],
	"rooms":[Rect2(-8,10,16,14),Rect2(-34,10,16,14),Rect2(18,10,16,14),Rect2(-30,-8,60,12)],
	"labels":["Tiền sảnh","Kho ký ức","Kho lưu trữ phía tây","Đài thiên văn","Hành lang đứt gãy","Cổng đến Pháo đài"]},
	{"title":"III · Pháo đài Tinh Tú", "next":"space_throne", "prev":"space_archive",
	"back":"space_archive_exit", "entry":"space_bastion_entry", "exit":"space_bastion_exit",
	"rects":[Rect2(-8,30,16,12),Rect2(-2,24,4,6),Rect2(-12,10,24,14),Rect2(-2,4,4,6),Rect2(-12,-12,24,16),Rect2(-24,-6,12,4),Rect2(-36,-14,12,20),Rect2(12,-6,12,4),Rect2(24,-14,12,20),Rect2(-2,-18,4,6),Rect2(-8,-30,16,12)],
	"rooms":[Rect2(-12,10,24,14),Rect2(-12,-12,24,16),Rect2(-36,-14,12,20),Rect2(24,-14,12,20)],
	"labels":["Trạm tiếp tế","Sân tập vệ binh","Đại sảnh Hư Không","Cánh tây","Kho vũ khí sao","Cổng đến Ngai sao"]}
]
@export_range(0,2) var region := 0
var data: Dictionary
var cells := {}
var groups := {}
var _chart: Control
var _hint: Label
var _sky := ShaderMaterial.new()
var _exit: Node3D
var _timer := 0.0
const WAVE_COUNTS := [[1, 2, 2], [2, 2, 3], [2, 3, 3]]
var _waves := {}
var _delays := {}
var _hazards: Array[Dictionary] = []


func _ready() -> void:
	data = REGIONS[region]
	GameManager.flags["space_visited"] = true
	_build()
	_doors()
	_encounters()
	super._ready()
	$MentorGuide.hide()
	$MentorGuide.set_process(false)
	for layer in [get_node_or_null("Hud/EnemyIndicatorLayer"),get_node_or_null("Player/Hud/EnemyIndicatorLayer")]:
		if layer: layer.hide()
	_sky.shader = preload("cosmos.gdshader")
	var sky := ColorRect.new()
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.material = _sky
	$GameplayBackdrop.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var guide := CanvasLayer.new()
	guide.layer = 24
	add_child(guide)
	_hint = Label.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hint.position.y = 40
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size",10)
	_hint.add_theme_constant_override("outline_size",4)
	guide.add_child(_hint)
	_chart = Control.new()
	guide.add_child(_chart)
	_chart.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_chart.offset_left = -94
	_chart.offset_right = -10
	_chart.offset_top = 8
	_chart.offset_bottom = 96
	_chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chart.draw.connect(_draw_chart)


func _build() -> void:
	for rect: Rect2 in data.rects:
		for x in range(int(rect.position.x), int(rect.end.x),2):
			for z in range(int(rect.position.y),int(rect.end.y),2):
				cells[Vector2i(x,z)] = true
		var at := rect.get_center()
		var slab := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = rect.size
		var mat := ShaderMaterial.new()
		mat.shader = preload("star_floor.gdshader")
		mat.set_shader_parameter("span",rect.size)
		mat.set_shader_parameter("kind",region % 2)
		plane.material = mat
		slab.mesh = plane
		slab.position = Vector3(at.x,1,at.y)
		$Islands.add_child(slab)
		ARCH.body($Islands,Vector3(at.x,0.7,at.y),Vector3(rect.size.x,0.6,rect.size.y))
		ARCH.box($Islands,Vector3(at.x,0.35,at.y),Vector3(rect.size.x,0.7,rect.size.y),Color("34254c"))
	for cell: Vector2i in cells:
		for edge in [Vector2i(2,0),Vector2i(-2,0),Vector2i(0,2),Vector2i(0,-2)]:
			if cells.has(cell+edge): continue
			var at := Vector3(cell.x+1+edge.x*0.5,5,cell.y+1+edge.y*0.5)
			ARCH.body($Islands,at,Vector3(0.18 if edge.x else 2.0,9,0.18 if edge.y else 2.0))
	for i in data.rooms.size():
		var room: Rect2 = data.rooms[i]
		var center := room.get_center()
		_label(Vector3(center.x,1,room.end.y-1),data.labels[i+1])
		for side in [-1,1]:
			var at := Vector3(center.x+side*(room.size.x/2-1.4),1,room.position.y+1.3)
			Art.prop($Islands,"spire" if region==2 else "crystal",at,2.3)
			ARCH.body($Islands,at+Vector3.UP*0.55,Vector3(1.1,1.1,0.7))
	Art.prop($Islands,"planet",Vector3(-43,-3,10),11)
	Art.prop($Islands,"isle",Vector3(42,-2,-16),10)
	$WestCheckpoint.position = Vector3(-5,1,35)
	$WestCheckpoint.id = "space_crystal" if region==0 else "space_region_%d_crystal" % region
	$WestCheckpoint/PillarVisual.hide()
	Art.prop($Islands,"crystal",$WestCheckpoint.position,2.3)


func _label(at: Vector3, title: String) -> void:
	var label := Label3D.new()
	label.text = title
	label.position = at + Vector3.UP*0.05
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 28
	label.pixel_size = 0.012
	label.outline_size = 10
	label.modulate = Color("b1e6ff")
	$Islands.add_child(label)


func _doors() -> void:
	var back := $Return
	back.position = Vector3(0,1,40)
	back.rotation = Vector3(0,PI,0)
	back.id = data.entry
	back.target_stage = "res://levels/level_1/%s.tscn" % data.prev
	back.target_door = data.back
	back.destination_prompt = "F · " + ("Garden" if region==0 else REGIONS[region-1].title)
	back.get_node("Spawn").position = Vector3(0,0,4)
	# Configuration happens after this scene child readied. Update its existing prompt too.
	back.get_node("InteractiveArea3D/Prompt").text = back.destination_prompt
	Art.prop($Islands,"arch",back.position,3.4)
	_exit = DOOR.instantiate()
	_exit.name = "Forward"
	_exit.position = Vector3(0,1,-9 if region==0 else (-23 if region==1 else -27))
	_exit.id = data.exit
	_exit.target_stage = "res://levels/level_1/%s.tscn" % data.next
	_exit.target_door = ["space_archive_entry","space_bastion_entry","space_throne_entry"][region]
	_exit.show_door_sprite = false
	_exit.destination_prompt = "F · " + data.labels[-1]
	add_child(_exit)
	_exit.get_node("Spawn").position = Vector3(0,0,4)
	Art.prop($Islands,"arch",_exit.position,3.4)
	_label(_exit.position+Vector3(0,3.8,0),data.labels[-1])


func _encounters() -> void:
	for i in data.rooms.size():
		var room: Rect2 = data.rooms[i]
		var key := "space_zone_%d_%d" % [region,i]
		var at := room.get_center()
		if GameManager.is_door_unlocked(key):
			_reward(key,Vector3(at.x,1,at.y))
			continue
		groups[key] = 0
		_waves[key] = 0
		_delays[key] = 0.65
		if region>0 and i==1:
			var target := Vector3(at.x,1.01,room.end.y-2)
			var mark := Art.mark($Islands,target,Vector2(5,2),false)
			_hazards.append({"mark":mark,"at":target})


func _wave_status(i: int, delta: float) -> String:
	var key := "space_zone_%d_%d" % [region, i]
	if not _waves.has(key): return " · Đã dọn sạch"
	var wave: int = _waves[key]
	if groups[key] == 0:
		if not player.time_core.active and not player.is_talking and player.health > 0:
			_delays[key] -= delta
			if _delays[key] <= 0:
				_spawn_wave(i, key, wave)
		if groups[key] == 0:
			return " · Đợt %d/3 sắp đến" % (wave + 1)
	return " · Đợt %d/3 · Còn %d" % [wave + 1, groups[key]]


func _spawn_wave(i: int, key: String, wave: int) -> void:
	var room: Rect2 = data.rooms[i]
	var at := room.get_center()
	var count: int = WAVE_COUNTS[region][wave]
	if wave == 0 and i >= 2: count = 1
	var pads: Array[Vector3] = []
	# Pick safe points at spawn time, including when the player re-enters.
	for offset in [Vector2(-4.3,-3), Vector2(4.3,3), Vector2(4.3,-3), Vector2(-4.3,3), Vector2(-5.5,0), Vector2(5.5,0)]:
		var pad := Vector3(at.x + offset.x, 1, at.y + offset.y)
		if pad.distance_to(player.global_position) >= 5.0:
			pads.append(pad)
	if pads.size() < count: return
	groups[key] = count
	for j in count:
		var enemy := MANTA.instantiate()
		if (i+j+region+wave)%3!=0:
			enemy.set_script(CREATURE)
			enemy.creature = 0 if (i+j+wave)%2==0 else 1
		enemy.name = ("CometWarden" if enemy.get_script()==CREATURE and enemy.creature==0 else ("NebulaEye" if enemy.get_script()==CREATURE else "VoidManta")) + "_%d_%d" % [i,j]
		if wave > 0: enemy.name += "_wave%d" % (wave+1)
		enemy.territory = room
		enemy.blink_a = pads[j]
		enemy.blink_b = Vector3(at.x * 2 - pads[j].x, 1, pads[j].z)
		enemy.position = enemy.blink_a
		enemy.max_health = [60.0,72.0,90.0][region]
		enemy.attack_damage = [3.0,3.5,4.0][region]
		enemy.cast_seconds = [1.0,0.9,0.8][region]
		enemy.defeated.connect(_defeated.bind(key,Vector3(at.x,1,at.y)))
		add_child(enemy)
		# Stagger first casts so pairs leave a recoverable dodge interval.
		enemy.cast_offset = j * 0.65
		enemy._rest = 0.7 + enemy.cast_offset
		var ring := Art.portal($Islands, enemy.position, wave == 2, 2.6)
		var vanish := ring.create_tween()
		vanish.tween_property(ring, "scale", Vector3.ZERO, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		vanish.tween_callback(ring.queue_free)


func _defeated(key: String, at: Vector3) -> void:
	if groups[key] <= 0: return
	groups[key] -= 1
	if groups[key] > 0: return
	_waves[key] += 1
	if _waves[key] < WAVE_COUNTS[region].size():
		_delays[key] = 1.5
		return
	_waves.erase(key)
	_delays.erase(key)
	GameManager.unlock_door(key)
	_reward(key,at)


func _reward(key: String, at: Vector3) -> void:
	if GameManager.flags.has("chest_loot:"+key): return
	var chest := CHEST.instantiate()
	chest.chest_id = key
	chest.offscreen_indicator_enabled = false
	chest.position = at
	add_child(chest)
	chest.get_node("Visual").hide()
	var image := chest.get_node("Sprite3D") as Sprite3D
	Art.paint(image,"treasure",1.85)
	image.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	image.position.y = 0.8
	image.show()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_chart) or GameManager.is_changing(): return
	var p := player.global_position
	_sky.set_shader_parameter("drift",Vector2(p.x,p.z)*4)
	_chart.queue_redraw()
	var title: String = data.labels[0]
	for i in data.rooms.size():
		if data.rooms[i].has_point(Vector2(p.x,p.z)):
			title = data.labels[i+1] + _wave_status(i, delta)
	# The permanent area HUD already names the region. Keep wave text clear of HP.
	_hint.text = title
	if player.time_core.active or player.is_talking or player.health<=0: return
	var before := fmod(_timer,3.8)
	_timer += delta
	var cycle := fmod(_timer,3.8)
	for hazard in _hazards:
		hazard.mark.visible = cycle<2.0
		hazard.mark.mesh.material.set_shader_parameter("progress",minf(cycle/1.75,1.0))
		if before<1.75 and cycle>=1.75 and absf(p.x-hazard.at.x)<2.5 and absf(p.z-hazard.at.z)<1 and p.y<2.5:
			player.get_node("Direction/HurtArea3D").take_damage(Vector3.BACK,1.2,self)


func _draw_chart() -> void:
	_chart.draw_rect(Rect2(0,0,84,88),Color("100e27e0"))
	_chart.draw_rect(Rect2(0,0,84,88),Color("cfaf76"),false,0.8)
	var origin := Vector2(42,36)
	for rect: Rect2 in data.rects:
		_chart.draw_rect(Rect2(origin+rect.position*0.9,rect.size*0.9),Color("666590"))
	for i in data.rooms.size():
		var key := "space_zone_%d_%d" % [region, i]
		if _waves.has(key) and groups[key] == 0:
			_chart.draw_circle(origin + data.rooms[i].get_center()*0.9, 2, Color("efc570"), false, 1.0)
	for child in get_children():
		if child is EnemyCharacter and child.health>0:
			_chart.draw_circle(origin+Vector2(child.position.x,child.position.z)*0.9,1.6,Color("ff805d"))
	for p in [Vector2(0,40),Vector2(_exit.position.x,_exit.position.z)]:
		_chart.draw_circle(origin+p*0.9,2.5,Color.CYAN)
	_chart.draw_circle(origin+Vector2(player.position.x,player.position.z)*0.9,2,Color.WHITE)
