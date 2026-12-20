local F = {
	ASSET_TYPE = "pent_parked_car",
	VAN_RANDOM_ID = 100239,
	DELAY_AFTER_VAN = 1,
	MAX_HOLD = 15
}

_G.PentVanHintFix = F

local function now()
	return TimerManager:game():time()
end

local function log_line(message)
	log("[Mountain Master Van Hint Fix] " .. tostring(message))
end

local function release(pm, state, reason)
	local held = state.held
	state.held = {}
	for _, item in ipairs(held) do
		log_line("running the held van hint now (" .. reason .. ")")
		local ok, err = coroutine.resume(coroutine.create(F.orig_execute), pm, item.type, item.element)
		if not ok then
			log_line("error running the van hint: " .. tostring(err))
		end
	end
end

local function tick(pm, state)
	if #state.held == 0 then
		return false
	end
	local t = now()
	if state.van_t and t >= state.van_t + F.DELAY_AFTER_VAN then
		release(pm, state, "van picked")
	elseif t >= state.held_t + F.MAX_HOLD then
		release(pm, state, "timed out waiting for the van to be picked")
	end
	return #state.held > 0
end

FixesMerge.level_patch("pent", {
	name = "Mountain Master Van Hint Fix",
	ready = function(mm)
		local pm = managers.preplanning
		local van = mm:get_element_by_id(F.VAN_RANDOM_ID)
		if not pm or not van then
			return
		end
		local state = { held = {} }
		F.state = state

		local on_executed = van.on_executed
		local function picked(...)
			state.van_t = state.van_t or now()
			return ...
		end
		rawset(van, "on_executed", function(e, ...)
			return picked(on_executed(e, ...))
		end)

		F.orig_execute = PrePlanningManager.execute
		rawset(pm, "execute", function(self, type, element, ...)
			if type == F.ASSET_TYPE and Network:is_server() and (not state.van_t or now() < state.van_t + F.DELAY_AFTER_VAN) then
				state.held_t = state.held_t or now()
				state.held[#state.held + 1] = { type = type, element = element }
				ModKit.every("PentVanHintFix", 0.25, function()
					return tick(self, state)
				end, "game")
				if state.van_t then
					log_line("heist started right after the van was picked: holding the van hint for a moment")
				else
					log_line("heist started before the van was picked: holding the van hint until it is")
				end
				return
			end
			return F.orig_execute(self, type, element, ...)
		end)
	end
})
