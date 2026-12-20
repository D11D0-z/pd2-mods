if not _G.WSE then dofile(ModPath .. "lua/core.lua") end
local WSE = _G.WSE

local GUN_CATEGORIES = { primaries = true, secondaries = true }

local function skin_swaps_parts(cosmetics)
	local td = cosmetics and tweak_data.blackmarket.weapon_skins[cosmetics.id]
	return td and (td.default_blueprint or td.locked) and true or false
end

local function active()

	return WSE.settings.per_profile and Global.wse_profiles_loaded and managers.multi_profile and not WSE._applying
end

local function get_crafted(bm, category, slot)
	return bm._global.crafted_items[category] and bm._global.crafted_items[category][slot]
end

local function fill_others(bm, category, slot)
	if not active() or not GUN_CATEGORIES[category] then
		return
	end
	local crafted = get_crafted(bm, category, slot)
	if not crafted then
		return
	end
	local mpm = managers.multi_profile
	local cur = mpm._global._current_profile
	local key = tostring(slot)
	for idx in pairs(mpm._global._profiles) do
		if idx ~= cur then
			local d = WSE:profile_data(idx)
			local rec = d and d[category][key]
			if d and (not rec or rec.weapon_id ~= crafted.weapon_id) then
				d[category][key] = { weapon_id = crafted.weapon_id, cosmetics = WSE.copy_cosmetics(crafted.cosmetics) }
			end
		end
	end
end

local function record(bm, category, slot)
	if not active() or not GUN_CATEGORIES[category] then
		return
	end
	local crafted = get_crafted(bm, category, slot)
	local d = crafted and WSE:profile_data()
	if d then
		d[category][tostring(slot)] = { weapon_id = crafted.weapon_id, cosmetics = WSE.copy_cosmetics(crafted.cosmetics) }
	end
end

Hooks:PreHook(BlackMarketManager, "_set_weapon_cosmetics", "WSE_FillOthersSet", function(self, category, slot)
	fill_others(self, category, slot)
end)
Hooks:PostHook(BlackMarketManager, "_set_weapon_cosmetics", "WSE_RecordSkin", function(self, category, slot, cosmetics)
	local crafted = get_crafted(self, category, slot)
	if crafted and crafted.cosmetics == cosmetics then
		record(self, category, slot)
	end
end)

Hooks:PreHook(BlackMarketManager, "on_remove_weapon_cosmetics", "WSE_FillOthersRemove", function(self, category, slot)
	fill_others(self, category, slot)
end)
Hooks:PostHook(BlackMarketManager, "on_remove_weapon_cosmetics", "WSE_RecordRemove", function(self, category, slot)
	local crafted = get_crafted(self, category, slot)
	if crafted and not crafted.cosmetics then
		record(self, category, slot)
	end
end)

Hooks:PostHook(BlackMarketManager, "on_sell_weapon", "WSE_ForgetSlot", function(self, category, slot)
	if not GUN_CATEGORIES[category] then
		return
	end
	for _, d in ipairs(WSE:all_profiles_data()) do
		d[category][tostring(slot)] = nil
	end
end)

function WSE:apply_profile_skin(bm, category, slot)
	if not active() or not GUN_CATEGORIES[category] then
		return false
	end
	local crafted = get_crafted(bm, category, slot)
	local d = crafted and self:profile_data()
	local rec = d and d[category][tostring(slot)]
	if not rec or rec.weapon_id ~= crafted.weapon_id then
		return false
	end

	local want, have = rec.cosmetics, crafted.cosmetics
	if self.same_cosmetics(want, self.copy_cosmetics(have)) then
		return false
	end

	if skin_swaps_parts(want) or skin_swaps_parts(have) then
		return false
	end

	self._applying = true
	local ok, err = pcall(function()
		if want then
			local td = tweak_data.blackmarket.weapon_skins[want.id]
			if not td or not bm:weapon_cosmetics_type_check(crafted.weapon_id, want.id) then
				return
			end
			if not td.is_a_unlockable then

				if not (bm._global.inventory_tradable and bm._global.inventory_tradable[want.instance_id]) then
					return
				end
				local users = bm:get_weapons_with_cosmetics_instance()[want.instance_id] or {}
				for _, used in ipairs(users) do
					if used[1] ~= category or used[2] ~= slot then
						bm:on_remove_weapon_cosmetics(used[1], used[2], true)
					end
				end
			end
			local c = self.copy_cosmetics(want)
			if td.is_a_color_skin then
				bm:on_equip_weapon_color(category, slot, c, false)
			else
				bm:_set_weapon_cosmetics(category, slot, c, false)
			end
		else
			bm:on_remove_weapon_cosmetics(category, slot, true)
		end
	end)
	self._applying = nil
	if not ok then
		self:log("apply profile skin failed:", category, slot, err)
	end
	return ok
end

function WSE:apply_profile_all(bm)
	if not active() then
		return
	end
	local block = Global.block_update_outfit_information
	Global.block_update_outfit_information = true
	local changed = 0
	for category in pairs(GUN_CATEGORIES) do
		for slot in pairs(bm._global.crafted_items[category] or {}) do
			if self:apply_profile_skin(bm, category, slot) then
				changed = changed + 1
			end
		end
	end
	Global.block_update_outfit_information = block
	self:log("profile", managers.multi_profile._global._current_profile, "applied", changed, "weapon skins")
end

Hooks:PreHook(BlackMarketManager, "equip_weapon", "WSE_ApplyProfileSkin", function(self, category, slot)
	WSE:apply_profile_skin(self, category, slot)
end)
