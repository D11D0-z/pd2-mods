local F = FixesMerge

if not F.once(F, "objective_speedup") then
	return
end

local LEVELS = { "chca", "pent" }
local RELAY_MAX_DELAY = 3
local RELAY_NAMES = { "^link_start_obj", "^link_completed_obj", "^start_objectives_delay" }
local cache = {}

local function is_relay(element)
	local name = element._editor_name
	if type(name) ~= "string" then
		return false
	end
	for _, p in ipairs(RELAY_NAMES) do
		if name:find(p) then
			return true
		end
	end
	return false
end

local function decide(self, params, delay)
	local element = self:get_mission_element(params.id)
	if not element then
		return false
	end
	if rawget(_G, "ElementObjective") and getmetatable(element) == ElementObjective then
		return true
	end
	return delay <= RELAY_MAX_DELAY and is_relay(element)
end

local function rule(self, params, delay)
	if not delay or delay <= 0 then
		return delay
	end
	local row = cache[self._id]
	if not row then
		row = {}
		cache[self._id] = row
	end
	local fast = row[params.id]
	if fast == nil then
		local ok, r = pcall(decide, self, params, delay)
		fast = ok and r or false
		row[params.id] = fast
		if fast then
			log(string.format("[ObjectiveSpeedup] %s: %s -> %s delay %.1f -> 0", tostring(F.level_id()), tostring(self._editor_name), tostring(params.id), delay))
		end
	end
	return fast and 0 or delay
end

for _, level in ipairs(LEVELS) do
	F.element_delay_rule(level, rule)
end
