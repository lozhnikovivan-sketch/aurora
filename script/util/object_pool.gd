class_name ObjectPool
extends Node2D
var free_objects: Array[Node2D] = []
var created_count: int = 0
var node_script: Script

func configure(script: Script, prewarm: int) -> void:
	node_script = script
	for i in range(prewarm):
		var object := _create()
		release(object)

func _create() -> Node2D:
	var object: Node2D = node_script.new()
	object.set("pool", self)
	add_child(object)
	created_count += 1
	return object

func acquire() -> Node2D:
	var object: Node2D = free_objects.pop_back() if not free_objects.is_empty() else _create()
	object.visible = true
	object.set_process(true)
	return object

func release(object: Node2D) -> void:
	object.visible = false
	object.set_process(false)
	if not free_objects.has(object):
		free_objects.append(object)

func deactivate_all() -> void:
	for child in get_children():
		if child is Node2D:
			if "is_alive" in child:
				child.is_alive = false
			release(child)
