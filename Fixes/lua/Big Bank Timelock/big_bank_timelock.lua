local F = FixesMerge
local LEVEL = "big"
local REDUCED_TIME = 60
local SET_TIME_REDUCED_ID = 100170
local EVENT_RANDOM_ID = 103473
local CALL_ID = 106614
local TIMER_ID = 103102
local EVENT_GATE_ID = 106585
local CALL_DEADLINE = 60
local DESC_ID = "menu_pp_asset_reduce_timelock_60_desc"
local DESC = "Inject malware into the time lock code. Sets the time lock duration to 1 minute."

if RequiredScript == "lib/managers/localizationmanager" then
	if not F.once(LocalizationManager, "bbt") then
		return
	end

	local orig_text = LocalizationManager.text

	function LocalizationManager:text(string_id, ...)
		if string_id == DESC_ID and F.level_id() == LEVEL then
			return DESC
		end

		return orig_text(self, string_id, ...)
	end

	return
end

if RequiredScript ~= "lib/managers/missionmanager" or not F.once(MissionManager, "bbt") then
	return
end

local function force_call_first(random, call)
	if random._bbt_patched then
		return
	end

	random._bbt_patched = true

	local orig = random.on_executed
	local base = getmetatable(random).super

	random.on_executed = function(self, instigator, ...)
		if self._values.enabled and call:enabled() then
			for _, link in ipairs(self._original_on_executed or {}) do
				if link.id == CALL_ID then
					self._values.on_executed = { link }

					return base.on_executed(self, instigator, ...)
				end
			end
		end

		return orig(self, instigator, ...)
	end
end

local function add_call_deadline(timer, gate, call)
	if timer._bbt_patched then
		return
	end

	timer._bbt_patched = true

	local orig_update = timer.update_timer

	timer.update_timer = function(self, t, dt, ...)
		if not self._bbt_call_done then
			self._bbt_elapsed = (self._bbt_elapsed or 0) + (dt or 0)

			if not call:enabled() then
				self._bbt_call_done = true
			elseif self._bbt_elapsed >= CALL_DEADLINE then
				self._bbt_call_done = true

				if gate:enabled() then
					gate:on_executed(nil)
				end
			end
		end

		return orig_update(self, t, dt, ...)
	end
end

local function patch(mm)
	local reduced = mm:get_element_by_id(SET_TIME_REDUCED_ID)

	if reduced and reduced._values.operation == "set_time" then
		reduced._values.time = REDUCED_TIME
	end

	local random = mm:get_element_by_id(EVENT_RANDOM_ID)
	local call = mm:get_element_by_id(CALL_ID)

	if random and call and random._original_on_executed and getmetatable(random).super then
		force_call_first(random, call)
	end

	local timer = mm:get_element_by_id(TIMER_ID)
	local gate = mm:get_element_by_id(EVENT_GATE_ID)

	if timer and gate and call and timer.update_timer then
		add_call_deadline(timer, gate, call)
	end
end

F.on_mission_ready(LEVEL, patch)
