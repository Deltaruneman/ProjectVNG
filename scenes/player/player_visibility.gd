extends Node
## Player art draws above world geometry while visibility and collision stay native.
func _ready() -> void:
	_watch(get_parent())

func _watch(node: Variant) -> void:
	if not is_instance_valid(node) or not node is Node:
		return
	if node is SpriteBase3D and (node == get_parent().get_node("Sprite3D") or node == get_parent().get_node("Direction/Blade/Sprite3D") or node.name == "OffhandCastWeapon"):
		node.no_depth_test = true
		node.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		node.render_priority = 120 if node == get_parent().get_node("Sprite3D") else 119
	if not node.child_entered_tree.is_connected(_on_child):
		node.child_entered_tree.connect(_on_child)
	for child in node.get_children():
		_watch(child)

func _on_child(child: Node) -> void:
	_watch.call_deferred(child)
