Hooks:PreHook(BlackMarketManager, "modify_weapon", "FastBlackMarketReload-PreHook-BlackMarketManager:modify_weapon", function()
	local cache = _G.WeaponCraftingCache
	if cache then
		cache.bmm_crafted = nil
	end
end)

Hooks:PreHook(BlackMarketManager, "clear_preview_blueprint", "FastBlackMarketReload-PreHook-BlackMarketManager:clear_preview_blueprint", function()
	local cache = _G.WeaponCraftingCache
	if cache and not cache._old_preview_copy then
		cache.bmm_preview = nil
	end
end)

local orig_BlackMarketManager_is_previewing_any_mod = BlackMarketManager.is_previewing_any_mod
function BlackMarketManager:is_previewing_any_mod(...)
	local cache = _G.WeaponCraftingCache
	if cache and cache._reloading and cache._current_tab then
		cache.bmm_once = cache.bmm_once or {}
		if cache.bmm_once.is_previewing_any_mod == nil then
			cache.bmm_once.is_previewing_any_mod = orig_BlackMarketManager_is_previewing_any_mod(self, ...) or false
		end
		return cache.bmm_once.is_previewing_any_mod
	end

	return orig_BlackMarketManager_is_previewing_any_mod(self, ...)
end

local orig_BlackMarketManager_is_previewing_mod = BlackMarketManager.is_previewing_mod
function BlackMarketManager:is_previewing_mod(part_id, ...)
	local cache = _G.WeaponCraftingCache
	if cache and cache._reloading and cache._current_tab then
		cache.bmm_preview = cache.bmm_preview or {}
		if not cache.bmm_preview.is_previewing_mod then
			cache.bmm_preview.is_previewing_mod = {}
			local preview_blueprint = self:get_preview_blueprint(cache.category, cache.slot)
			for _, preview_part_id in ipairs(preview_blueprint) do
				cache.bmm_preview.is_previewing_mod[preview_part_id] = true
			end
		end
		return cache.bmm_preview.is_previewing_mod[part_id] or false
	end

	return orig_BlackMarketManager_is_previewing_mod(self, part_id, ...)
end

local orig_BlackMarketManager_preview_mod_forbidden = BlackMarketManager.preview_mod_forbidden
function BlackMarketManager:preview_mod_forbidden(category, slot, part_id, ...)
	local cache = _G.WeaponCraftingCache
	if cache and cache._reloading and cache._current_tab then
		cache.bmm_preview = cache.bmm_preview or {}
		cache.bmm_preview.preview_mod_forbidden = cache.bmm_preview.preview_mod_forbidden or {}

		if cache.bmm_preview.preview_mod_forbidden[part_id] == nil then
			cache.bmm_preview.preview_mod_forbidden[part_id] = orig_BlackMarketManager_preview_mod_forbidden(self, category, slot, part_id, ...) or false
		end
		return cache.bmm_preview.preview_mod_forbidden[part_id] or nil
	end

	return orig_BlackMarketManager_preview_mod_forbidden(self, category, slot, part_id, ...)
end

local orig_BlackMarketManager_can_modify_weapon = BlackMarketManager.can_modify_weapon
function BlackMarketManager:can_modify_weapon(category, slot, part_id, ...)
	local cache = _G.WeaponCraftingCache
	if cache and cache._reloading and cache._current_tab then
		cache.bmm_crafted = cache.bmm_crafted or {}
		cache.bmm_crafted.can_modify_weapon = cache.bmm_crafted.can_modify_weapon or {}

		if cache.bmm_crafted.can_modify_weapon[part_id] == nil then
			cache.bmm_crafted.can_modify_weapon[part_id] = orig_BlackMarketManager_can_modify_weapon(self, category, slot, part_id, ...) or false
		end
		return cache.bmm_crafted.can_modify_weapon[part_id] or nil
	end

	return orig_BlackMarketManager_can_modify_weapon(self, category, slot, part_id, ...)
end

local orig_BlackMarketManager_get_modify_weapon_consequence = BlackMarketManager.get_modify_weapon_consequence
function BlackMarketManager:get_modify_weapon_consequence(category, slot, part_id, ...)
	local cache = _G.WeaponCraftingCache
	if cache and cache._reloading and cache._current_tab then
		cache.bmm_crafted = cache.bmm_crafted or {}
		cache.bmm_crafted.get_modify_weapon_consequence = cache.bmm_crafted.get_modify_weapon_consequence or {}
		if cache.bmm_crafted.get_modify_weapon_consequence[part_id] == nil then
			local replaces, removes = orig_BlackMarketManager_get_modify_weapon_consequence(self, category, slot, part_id, ...)
			cache.bmm_crafted.get_modify_weapon_consequence[part_id] = {
				replaces,
				removes
			}
		end
		local result = cache.bmm_crafted.get_modify_weapon_consequence[part_id]
		return result[1], result[2]
	end

	return orig_BlackMarketManager_get_modify_weapon_consequence(self, category, slot, part_id, ...)
end

local orig_BlackMarketManager_get_weapon_stats_with_mod = BlackMarketManager.get_weapon_stats_with_mod
function BlackMarketManager:get_weapon_stats_with_mod(category, slot, ...)
	local cache = _G.WeaponCraftingCache
	if cache and cache._reloading and cache._current_tab then
		cache.bmm_crafted = cache.bmm_crafted or {}
		if not cache.bmm_crafted.get_weapon_stats_with_mod then
			local current_zoom = self:get_weapon_stats(category, slot).zoom
			cache.bmm_crafted.get_weapon_stats_with_mod = {zoom = current_zoom}
		end
		return cache.bmm_crafted.get_weapon_stats_with_mod
	end

	return orig_BlackMarketManager_get_weapon_stats_with_mod(self, category, slot, ...)
end

local orig_BlackMarketManager_get_weapon_stats = BlackMarketManager.get_weapon_stats
function BlackMarketManager:get_weapon_stats(category, slot, blueprint, ...)
	local cache = _G.WeaponCraftingCache
	if cache and cache._reloading and cache._current_tab == "weapon_cosmetics" then
		cache.bmm_cosmetics = cache.bmm_cosmetics or {}
		cache.bmm_cosmetics.get_weapon_stats = cache.bmm_cosmetics.get_weapon_stats or {}
		cache.bmm_cosmetics.get_weapon_stats[blueprint] = cache.bmm_cosmetics.get_weapon_stats[blueprint] or orig_BlackMarketManager_get_weapon_stats(self, category, slot, blueprint, ...)
		return cache.bmm_cosmetics.get_weapon_stats[blueprint]
	end
	return orig_BlackMarketManager_get_weapon_stats(self, category, slot, blueprint, ...)
end
