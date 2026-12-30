extends Node
## Detached spares have no physics, groups or callbacks running between uses.
## An internal child owns them for exactly the lifetime of the host scene.
const BIN := &"_CombatSpares"
var _idle: Dictionary = {}


static func take(host: Node, kind: StringName) -> Node:
	var bin := host.get_node_or_null(NodePath(BIN))
	if bin == null or not bin._idle.has(kind):
		return null
	var idle: Array = bin._idle[kind]
	while not idle.is_empty():
		var node: Node = idle.pop_back()
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			return node
	return null


static func recycle(node: Node, kind: StringName, limit: int) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree() or node.is_queued_for_deletion():
		return
	var host := node.get_parent()
	if host.is_queued_for_deletion():
		return
	var bin := host.get_node_or_null(NodePath(BIN))
	if bin == null:
		bin = new()
		bin.name = BIN
		host.add_child(bin, false, Node.INTERNAL_MODE_BACK)
	if not bin._idle.has(kind):
		bin._idle[kind] = []
	var idle: Array = bin._idle[kind]
	if idle.size() >= limit:
		node.queue_free()
		return
	host.remove_child(node)
	idle.append(node)


func _exit_tree() -> void:
	for idle: Array in _idle.values():
		for node in idle:
			if is_instance_valid(node):
				node.free()
	_idle.clear()
