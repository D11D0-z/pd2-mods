local BB = _G.BigBankDepositPatternHighlighter
local ctx = BB.shared.probe_guide

local BAG_CARRY_IDS = ctx.BAG_CARRY_IDS
local NON_PATTERN_PICKUP_INTERACTION_IDS = ctx.NON_PATTERN_PICKUP_INTERACTION_IDS
local PROBE_GUIDE_USE_GAMEINFO_LOOT_COUNT = ctx.PROBE_GUIDE_USE_GAMEINFO_LOOT_COUNT
local SMALL_LOOT_INTERACTION_IDS = ctx.SMALL_LOOT_INTERACTION_IDS
local is_alive = ctx.is_alive

local function unit_position(unit)
	if not is_alive(unit) or not unit.position then
		return nil
	end

	local ok, position = pcall(unit.position, unit)

	return ok and position or nil
end

local function listen(source, queue_name)
	managers.gameinfo:register_listener("BigBankDepositPatternHighlighter_" .. source, source, "add", function(_, _, data)
		local queue = BB[queue_name]
		if queue then
			queue[#queue + 1] = data
		end
	end)
end

function BB:ReadProbeGuideNewLootUnits()
	if not PROBE_GUIDE_USE_GAMEINFO_LOOT_COUNT or not managers or not managers.gameinfo then
		return nil
	end

	if self.probe_guide_listening ~= managers.gameinfo then
		self.probe_guide_listening = managers.gameinfo
		listen("loot", "probe_guide_loot_queue")
		listen("special_equipment", "probe_guide_pickup_queue")
	end

	local loot_queue = self.probe_guide_loot_queue
	local pickup_queue = self.probe_guide_pickup_queue
	self.probe_guide_loot_queue = {}
	self.probe_guide_pickup_queue = {}

	local new_loot = {}
	local new_pickups = {}

	for _, data in ipairs(loot_queue or {}) do
		if BAG_CARRY_IDS[data.carry_id] then
			local position = unit_position(data.unit)

			if position then
				new_loot[#new_loot + 1] = {
					bagged = data.bagged == true,
					carry_id = data.carry_id,
					position = position
				}
			end
		end
	end

	for _, data in ipairs(pickup_queue or {}) do
		if NON_PATTERN_PICKUP_INTERACTION_IDS[data.interact_id] or SMALL_LOOT_INTERACTION_IDS[data.interact_id] then
			local position = unit_position(data.unit)

			if position then
				new_pickups[#new_pickups + 1] = {
					interact_id = data.interact_id,
					position = position
				}
			end
		end
	end

	return new_loot, new_pickups
end

function BB:ProbeGuideUsesLootCount()
	return self.probe_guide_loot_count_available == true
end
