if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

LuaGCTuner = LuaGCTuner or {}
local T = LuaGCTuner

T.DEFAULT_PAUSE = 300

function T:apply()
	local pause = math.max(100, math.min(1000, math.floor(tonumber(self.settings.pause) or 200)))
	local old = collectgarbage("setpause", pause)
	if not self._logged or old ~= pause then
		log(string.format("[LuaGCTuner] GC pause %d (was %d)", pause, old))
		self._logged = true
	end
end

T.settings = ModKit.settings((SavePath or "mods/saves/") .. "lua_gc_tuner.json", { pause = T.DEFAULT_PAUSE })
T:apply()
