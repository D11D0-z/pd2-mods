if not BlackMarketManager or BlackMarketManager._ai_akimbo_hooked then
	return
end

BlackMarketManager._ai_akimbo_hooked = true

local allowed_original = BlackMarketManager.is_weapon_category_allowed_for_crew

function BlackMarketManager:is_weapon_category_allowed_for_crew(weapon_category, ...)
	if weapon_category == "akimbo" then
		return true
	end

	return allowed_original(self, weapon_category, ...)
end
