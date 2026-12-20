if not _G.WSE then dofile(ModPath .. "lua/core.lua") end
local WSE = _G.WSE

Hooks:PostHook(MultiProfileManager, "load", "WSE_ProfilesLoaded", function(self)
	Global.wse_profiles_loaded = true
	WSE:log("profiles loaded, current", self._global._current_profile)
end)

Hooks:PreHook(MultiProfileManager, "load_current", "WSE_ApplyAllSkins", function(self)
	if WSE.apply_profile_all and managers.blackmarket then
		WSE:apply_profile_all(managers.blackmarket)
	end
end)
