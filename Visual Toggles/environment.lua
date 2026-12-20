local G = _G

dofile(G.ModPath .. "core.lua")

local NS = G.VisualToggles.shadows

core:module("CoreEnvironmentHandler")

if EnvironmentHandler._vt_hooked then
	return
end

EnvironmentHandler._vt_hooked = true

local orig_get_material = EnvironmentHandler._get_post_processor_modifier_material

function EnvironmentHandler:_get_post_processor_modifier_material(viewport, scene, id, ...)
	local material = orig_get_material(self, viewport, scene, id, ...)

	if id == NS.SHADOW_MODIFIER_ID then
		return NS.shadow_feed(material, viewport)
	end

	return material
end
