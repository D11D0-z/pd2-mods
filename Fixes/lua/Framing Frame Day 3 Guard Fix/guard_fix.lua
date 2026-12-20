
local BLOCKED = {
	framing_frame_3 = { [105930] = true }
}

local function is_blocked(element)
	local level = FixesMerge.level_id()
	local ids = level and BLOCKED[level]
	return ids and ids[element._id] and element._values.invulnerable and true or false
end

local orig_make = ElementInvulnerable.make_unit_invulnerable

function ElementInvulnerable:make_unit_invulnerable(unit, ...)
	if is_blocked(self) then
		if not self._ffgf_logged then
			self._ffgf_logged = true
			log("[FFGuardFix] skipped invulnerability for day 3 patrol guard")
		end
		return
	end

	return orig_make(self, unit, ...)
end
