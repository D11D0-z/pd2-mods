dofile(ModPath .. "lua/core.lua")

if BaseInteractionExt and BaseInteractionExt.set_active and not HLControl.interaction_hooked then
	HLControl.interaction_hooked = true

	local function reapply(self)
		if self._unit then
			HLControl:ApplyNow(self._unit)
		end
	end

	Hooks:PostHook(BaseInteractionExt, "set_active", "HLControl_BaseInteractionExt_set_active", reapply)

	if BaseInteractionExt.set_contour then
		Hooks:PostHook(BaseInteractionExt, "set_contour", "HLControl_BaseInteractionExt_set_contour", reapply)
	end
end
