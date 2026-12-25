extends RefCounted

signal some_signal()

var test_class = load("res://gdscript_tests/lua_files/test_class.lua")
var test_class_scene: PackedScene = load("res://gdscript_tests/scene_files/test_class.tscn")
var _signal_handled = false


func _setup():
	_signal_handled = false


func _handle_signal(arg1, arg2):
	_signal_handled = true


func test_init() -> bool:
	var obj = test_class.new(1, 2, 3)
	assert(obj is RefCounted, "Object is not RefCounted")
	assert(obj.get_script() is LuaScript, "Object should have LuaScript attached")
	assert(obj.init_values == [1, 2, 3])
	return true


func test_init_scene() -> bool:
	var obj = test_class_scene.instantiate()
	assert(obj._init_called == true)
	obj.queue_free()
	return true


func test_signal() -> bool:
	var obj = test_class.new()
	assert(obj.some_signal is Signal, "Object should have signal defined in script")
	obj.some_signal.connect(_handle_signal)
	assert(not _signal_handled)
	obj.send_signal()
	assert(_signal_handled, "Signal was not handled")
	return true;


func test_array_properties() -> bool:
	var obj = test_class.new()
	var empty_array = obj.empty_array
	assert(obj.empty_array == [])
	assert(is_same(empty_array, obj.empty_array))
	assert(!is_same(obj.empty_array, test_class.get_property_default_value("empty_array")), "Properties should be duplicated on instantiation")
	assert(obj.preinitialized_array == [1, 2, 3])
	assert(!is_same(obj.preinitialized_array, test_class.get_property_default_value("preinitialized_array")), "Properties should be duplicated on instantiation")
	return true


func test_non_existent_property() -> bool:
	var obj = test_class.new()
	assert(obj.get("some crazy non-existent property name") == null)
	return true;


func test_property_getter_function() -> bool:
	var obj = test_class.new()
	assert(obj.getter_counter == 1)
	assert(obj.getter_counter == 2)
	assert(obj.getter_counter == 3)
	return true;


func test_property_getter_name() -> bool:
	var obj = test_class.new()
	assert(obj.getter_name == "a")
	obj.a = "value"
	assert(obj.getter_name == "value")
	return true;


func test_property__get() -> bool:
	var obj = test_class.new()
	assert(obj.rawget("_get_some_property") == null)
	assert(obj._get_some_property == "_get_some_property")
	return true


func test_property_setter_function() -> bool:
	var obj = test_class.new()
	obj.setter_increment = 5
	assert(obj.setter_increment == 6)
	return true


func test_property_setter_name() -> bool:
	var obj = test_class.new()
	assert(obj.get("a") == null)
	obj.setter_name = "value"
	assert(obj.setter_name == null)
	assert(obj.a == "value")
	return true


func test_property_setter_reentrancy() -> bool:
	var obj = test_class.new()
	obj.direct_setter = 42
	assert(obj.direct_setter == 42, "Setter should be able to store the value with `self.prop = v`")
	return true


func test_property_getter_reentrancy() -> bool:
	var obj = test_class.new()
	assert(obj.direct_getter == null, "Getter should be able to read the backing value with `self.prop`")
	return true


func test_nested_property_getters() -> bool:
	var obj = test_class.new()
	obj.rawset("cycle_a", 10)
	obj.rawset("cycle_b", 20)
	# Both getters should run once before falling back to the first property's raw value.
	assert(obj.cycle_a == 13)
	assert(obj.cycle_b == 23)
	assert(obj.cycle_a == 13)
	return true


func test_nested_property_setters() -> bool:
	var obj = test_class.new()
	obj.cycle_a = 10
	assert(obj.rawget("cycle_a") == 13)
	assert(obj.rawget("cycle_b") == null)
	# The guard must be gone for both properties on the next call.
	obj.cycle_b = 20
	assert(obj.rawget("cycle_a") == 13)
	assert(obj.rawget("cycle_b") == 23)
	return true


func test_property__set() -> bool:
	var obj = test_class.new()
	assert(obj.rawget("_set_some_property") == null)
	obj._set_some_property = "_set_some_property"
	assert(obj.rawget("_set_some_property") == "_set_some_property")
	return true


func test_method() -> bool:
	var obj = test_class.new()
	assert(obj.echo() == null)
	assert(obj.echo(1) == 1)
	assert(obj.echo("hello!") == "hello!")
	assert(obj.echo([3]) == [3])
	var arr = [3]
	assert(is_same(obj.echo(arr), arr))
	assert(obj.echo is Callable)
	assert(obj.echo.bind("callable").call() == "callable")
	return true


func test_await_signal() -> bool:
	var obj = test_class.new()
	obj.await_signal(some_signal)
	assert(not obj.signal_awaited)
	some_signal.emit()
	assert(obj.signal_awaited)
	return true


func test_lua_error_doesnt_crash() -> bool:
	var obj = test_class.new()
	obj.raise_error()
	return true


func test_connect_signal_from_lua() -> bool:
	var obj = test_class.new()
	obj.connect_signal(some_signal)
	some_signal.emit()
	assert(obj.signal_handler_invoked)
	return true


func test_get_method_list() -> bool:
	var obj = test_class.new()
	var methods = obj.get_method_list()
	assert(methods.any(func(mi): return mi.name == "get_a"))
	assert(methods.any(func(mi): return mi.name == "await_signal"))
	return true
