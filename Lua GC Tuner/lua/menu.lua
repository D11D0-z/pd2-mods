local T = LuaGCTuner
if not T or T.menu_hooked then
	return
end
T.menu_hooked = true

ModKit.menu({
	id = "lua_gc_tuner_menu",
	title = "Lua GC Tuner",
	desc = "Garbage collector settings",
	settings = T.settings,
	on_change = function()
		T:apply()
	end,
	items = {
		{ type = "slider", id = "lua_gc_tuner_pause", key = "pause", min = 100, max = 600, step = 25, round = 25, title = "GC pause (200 = game default)", desc = "A collection cycle starts when Lua memory reaches this % of the live data. Higher = fewer GC hitches, more memory. Applies right away." }
	}
})
