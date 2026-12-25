extends Node

var test_class_node = load("res://gdscript_tests/lua_files/test_class_node.lua")


func test_exported_node_hint_string() -> bool:
	var obj = test_class_node.new()
	var properties = obj.get_property_list()
	obj.free()
	for prop in properties:
		if prop.name == "target_label":
			assert(prop.hint == PROPERTY_HINT_NODE_TYPE)
			assert(prop.hint_string == "Label")
			return true
	return false


func test_rpc_call() -> bool:
	var obj = test_class_node.new()
	add_child(obj)
	obj.rpc("rpc_method")
	assert(obj.rpc_called)
	return true
