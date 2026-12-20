

if not _G.HeistRunTimes then
	dofile(ModPath .. "lua/core.lua")
end

local H = _G.HeistRunTimes

H.loot_xp = H.loot_xp or 0
H.loot_depth = H.loot_depth or 0

if LootManager and LootManager.sync_secure_loot and not H.loot_xp_hooked then
	H.loot_xp_hooked = true

	Hooks:PreHook(LootManager, "sync_secure_loot", "HeistRunTimes_loot_start", function()
		H.loot_depth = H.loot_depth + 1
	end)

	Hooks:PostHook(LootManager, "sync_secure_loot", "HeistRunTimes_loot_end", function()
		H.loot_depth = math.max(H.loot_depth - 1, 0)
	end)
end

if ExperienceManager and ExperienceManager.mission_xp_award and not H.mission_xp_hooked then
	H.mission_xp_hooked = true

	Hooks:PreHook(ExperienceManager, "mission_xp_award", "HeistRunTimes_mission_xp", function(self, amount)
		if H.loot_depth > 0 and type(amount) == "number" and amount > 0 then
			H.loot_xp = H.loot_xp + amount
		end
	end)
end
