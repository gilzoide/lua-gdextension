extends RefCounted


var lua_state: LuaState


func _init():
	lua_state = LuaState.new()
	lua_state.open_libraries()


func test_is_same_table() -> bool:
	lua_state.do_string("""
		t = {}
	""")
	var t = lua_state.globals["t"]
	assert(lua_state.globals["t"] == t)
	assert(is_same(lua_state.globals["t"], t))
	return true


func test_is_same_coroutine() -> bool:
	lua_state.do_string("""
		c = coroutine.create(function() end)
	""")
	var c = lua_state.globals["c"]
	assert(lua_state.globals["c"] == c)
	assert(is_same(lua_state.globals["c"], c))
	return true


func test_is_same_function() -> bool:
	lua_state.do_string("""
		f = function() end
	""")
	var f = lua_state.globals["f"]
	assert(lua_state.globals["f"] == f)
	assert(is_same(lua_state.globals["f"], f))
	return true


func test_objects_outlive_creating_coroutine() -> bool:
	# The result of resume() is converted on the coroutine's stack. Holding those
	# objects in Godot must neither keep that stack alive nor depend on it.
	var creator: LuaCoroutine = lua_state.do_string("""
		local main_thread = coroutine.running()
		local co = coroutine.create(function()
			local n = 42
			local function read() return n end
			local child = coroutine.create(function() return 7 end)
			local id = debug.upvalueid and debug.upvalueid(read, 1)
			return {answer = n}, read, child, io.stdout, id, main_thread
		end)
		weak_creator = setmetatable({co}, {__mode = 'v'})
		return co
	""")
	var objects: Array = creator.resume()
	creator = null
	var collected = lua_state.do_string("""
		collectgarbage("collect")
		collectgarbage("collect")
		return weak_creator[1] == nil
	""")
	assert(collected, "The original coroutine should be collectible")
	for obj in objects:
		if obj is LuaObject:
			assert(obj.get_lua_state() == lua_state)

	assert(objects[0] is LuaTable and objects[0].get_value("answer") == 42)
	assert(objects[1] is LuaFunction and objects[1].invoke() == 42)
	assert(objects[2] is LuaCoroutine and objects[2].resume() == 7)
	assert(objects[3] is LuaUserdata)
	assert(lua_state.do_string("return io.type").invoke(objects[3]) == "file")
	if objects[4] != null: # debug.upvalueid depends on the runtime.
		assert(objects[4] is LuaLightUserdata)
		assert(lua_state.do_string("return debug.upvalueid").invoke(objects[1], 1) == objects[4])
	if objects[5] != null: # LuaJIT returns nil on the main thread.
		assert(objects[5] is LuaThread and not objects[5] is LuaCoroutine)
		assert(objects[5].is_main_thread())
	return true
