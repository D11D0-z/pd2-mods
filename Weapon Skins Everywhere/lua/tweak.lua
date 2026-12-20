if not _G.WSE then dofile(ModPath .. "lua/core.lua") end
local WSE = _G.WSE

local CASH_BLASTER = "money"

Hooks:PostHook(BlackMarketTweakData, "_init_weapon_skins", "WSE_CashBlasterSkins", function(self)
	local colors, others = 0, 0

	for id, skin in pairs(self.weapon_skins) do
		if skin.use_blacklist and skin.weapon_ids then

			for i = #skin.weapon_ids, 1, -1 do
				if skin.weapon_ids[i] == CASH_BLASTER then
					table.remove(skin.weapon_ids, i)
					colors = colors + 1
				end
			end
		elseif WSE.settings.cash_blaster_all_skins and not skin.use_blacklist then

			local legendary = skin.rarity == "legendary" or skin.default_blueprint or skin.locked or skin.unique_name_id
			if not legendary then
				if skin.weapon_ids then
					if not table.contains(skin.weapon_ids, CASH_BLASTER) then
						table.insert(skin.weapon_ids, CASH_BLASTER)
						others = others + 1
					end
				elseif skin.weapon_id and skin.weapon_id ~= CASH_BLASTER then
					skin.weapon_ids = { skin.weapon_id, CASH_BLASTER }
					others = others + 1
				end
			end
		end
	end

	WSE:log("Cash Blaster: unblocked", colors, "weapon colors, added", others, "other skins")
end)
