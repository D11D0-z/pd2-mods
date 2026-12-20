local G = _G

dofile(G.ModPath .. "core.lua")

local VT = G.VisualToggles
local M = rawget(G, "CoreSequenceManager")
local EE = M and M.EffectElement

if not EE or EE._vt_hooked then
	return
end

EE._vt_hooked = true

local function is_glass_effect(name)
	if name:find("/window/", 1, true) then
		return true
	end

	return name:find("glass", 1, true) ~= nil and not name:find("vial", 1, true)
end

local cache = {}
local orig_activate = EE.activate_callback

function EE:activate_callback(env, ...)
	if VT.settings.glass then
		local ok, name = pcall(self.run_parsed_func, self, env, self._name)

		if ok and type(name) == "string" then
			local glass = cache[name]

			if glass == nil then
				glass = is_glass_effect(name)
				cache[name] = glass
			end

			if glass then
				return
			end
		end
	end

	return orig_activate(self, env, ...)
end
