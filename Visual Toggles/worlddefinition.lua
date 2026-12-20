local G = _G

dofile(G.ModPath .. "core.lua")

local VT = G.VisualToggles

core:module("CoreWorldDefinition")

local WD = WorldDefinition

if not WD or WD._vt_hooked then
	return
end

WD._vt_hooked = true

local ids_light = Idstring("light")
local checked = {}

local function light_only(unit)
	if unit:num_bodies() > 0 or unit:damage() or unit:interaction() then
		return false
	end

	local base = unit:base()

	if type(base) == "table" and (base.GADGET_TYPE ~= nil or base._flashlight_data ~= nil) then
		return false
	end

	local lights = unit:get_objects_by_type(ids_light)

	return lights ~= nil and #lights > 0
end

local orig_assign_unit_data = WD.assign_unit_data

function WD:assign_unit_data(unit, data, ...)
	if VT.settings.lights and Global.load_level and not Application:editor() and alive(unit) and self._ignore_spawn_list then
		local key = unit:name():key()

		if not checked[key] then
			local ok, remove = pcall(light_only, unit)

			if ok and remove then
				self._ignore_spawn_list[key] = true
				unit:set_slot(0)
				VT.removed_light_types = (VT.removed_light_types or 0) + 1

				return
			end

			checked[key] = true
		end
	end

	return orig_assign_unit_data(self, unit, data, ...)
end
