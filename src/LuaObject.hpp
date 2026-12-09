/**
 * Copyright (C) 2026 Gil Barbosa Reis.
 * 
 * Permission is hereby granted, free of charge, to any person obtaining a copy of
 * this software and associated documentation files (the “Software”), to deal in
 * the Software without restriction, including without limitation the rights to
 * use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies
 * of the Software, and to permit persons to whom the Software is furnished to do
 * so, subject to the following conditions:
 * 
 * The above copyright notice and this permission notice shall be included in all
 * copies or substantial portions of the Software.
 * 
 * THE SOFTWARE IS PROVIDED “AS IS”, WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 * SOFTWARE.
 */
#ifndef __LUA_OBJECT_HPP__
#define __LUA_OBJECT_HPP__

#include "LuaState.hpp"

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <sol/sol.hpp>

using namespace godot;

namespace luagdextension {

class LuaObject : public RefCounted {
	GDCLASS(LuaObject, RefCounted);

public:
	virtual const sol::reference& get_lua_object() const;
	Ref<LuaState> get_lua_state() const;

	uint64_t get_pointer_value() const;

	template<typename Subclass, typename ref_t>
	static Ref<Subclass> wrap_object(const sol::basic_object<ref_t>& lua_obj) {
		if (LuaObject **known_obj = known_objects.getptr(lua_obj.pointer())) {
			return (Subclass *) *known_obj;
		}
		else {
			return memnew(Subclass(lua_obj));
		}
	}

protected:
	static void _bind_methods();

	virtual String _to_string() const;

	static HashMap<const void *, LuaObject *> known_objects;
};


template<class TReference>
class LuaObjectSubclass : public LuaObject {
public:
	LuaObjectSubclass() {
		ERR_FAIL_MSG("FIXME: LuaObjectSubclass should never be instanced with default constructor");
	}
	LuaObjectSubclass(TReference&& lua_object) : lua_object(lua_object) {
		if (!lua_object.valid()) {
			ERR_FAIL_MSG("FIXME: invalid reference to Lua object");
		}
		known_objects.insert(lua_object.pointer(), this);
		keep_thread_alive();
		lua_state = get_lua_state();
	}
	LuaObjectSubclass(const TReference& lua_object) : lua_object(lua_object) {
		if (!lua_object.valid()) {
			ERR_FAIL_MSG("FIXME: invalid reference to Lua object");
		}
		known_objects.insert(lua_object.pointer(), this);
		keep_thread_alive();
		lua_state = get_lua_state();
	}

	virtual ~LuaObjectSubclass() {
		known_objects.erase(lua_object.pointer());
	}

	const sol::reference& get_lua_object() const override {
		return lua_object;
	}

private:
	// References remember the lua_State they were created in. Lua script methods run on
	// pooled coroutines, so that lua_State may be collected while this Godot-side object
	// is still alive, leaving get_lua_object().lua_state() dangling. Keep the thread
	// anchored in the main state's registry for as long as this object lives.
	void keep_thread_alive() {
		lua_State *L = lua_object.lua_state();
		if (L == nullptr) {
			return;
		}
		lua_State *main_L = sol::main_thread(L, L);
		if (main_L == nullptr || main_L == L) {
			return;
		}
		ERR_FAIL_COND_MSG(!lua_checkstack(L, 1) || !lua_checkstack(main_L, 1), "Cannot keep Lua thread alive: out of stack space");
		lua_pushthread(L);
		lua_xmove(L, main_L, 1);
		thread_keeper = sol::reference(main_L, -1);
		lua_pop(main_L, 1);
	}

	// WARNING: keep the declaration order below: members are destroyed in reverse,
	// so lua_object goes first, then thread_keeper, then the LuaState that owns main_L.
	Ref<LuaState> lua_state;
	sol::reference thread_keeper;

protected:
	TReference lua_object;
};

}

#endif

