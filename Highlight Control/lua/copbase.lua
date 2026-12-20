dofile(ModPath .. "lua/core.lua")

if CopBase and CopBase.set_visibility_state and not HLControl.copbase_hooked then
	HLControl.copbase_hooked = true
	local orig = CopBase.set_visibility_state

	function CopBase:set_visibility_state(stage, ...)
		local e = HLControl.tracked and HLControl.tracked[self._unit:key()]
		if not stage and HLControl:WantsRendered(self._unit) and HLControl.UnitInView(self._unit) then
			stage = 3
			if e then
				e.hl_forced = true
			end
		elseif stage and e and not HLControl.forcing then
			e.hl_forced = nil
		end
		return orig(self, stage, ...)
	end
elseif CopBase and not CopBase.set_visibility_state then
	log("[Highlight Control] CopBase:set_visibility_state not found; far-away highlighted enemies may still be hidden")
end
