if not _G.WSE then dofile(ModPath .. "lua/core.lua") end
local WSE = _G.WSE
local CAT = "wse_melee"

function WSE:melee_colors_limited(melee_id)
	local td = melee_id and tweak_data.blackmarket.melee_weapons[melee_id]
	return not (td and td.unit and self.ccmap[td.unit])
end

local function first_mental_color()
	for _, id in ipairs(tweak_data.blackmarket.weapon_colors or {}) do
		local td = tweak_data.blackmarket.weapon_skins[id]
		if td and td.mental_data then
			return id
		end
	end
end

local function default_color(melee_id)
	local id = WSE:melee_colors_limited(melee_id) and first_mental_color() or tweak_data.blackmarket.weapon_color_default
	return {
		id = id,
		instance_id = id,
		quality = "mint",
		color_index = 1,
		pattern_scale = tweak_data.blackmarket.weapon_color_pattern_scale_default
	}
end

if RequiredScript == "lib/managers/blackmarketmanager" then
	local orig_get = BlackMarketManager.get_crafted_category_slot
	function BlackMarketManager:get_crafted_category_slot(category, slot, ...)
		if category == CAT then
			local cur = WSE:melee_cosmetics(slot)
			local td = cur and tweak_data.blackmarket.weapon_skins[cur.id]
			return { weapon_id = CAT, cosmetics = td and td.is_a_color_skin and clone(cur) or default_color(slot) }
		end
		return orig_get(self, category, slot, ...)
	end

	local orig_view = BlackMarketManager.view_weapon_with_cosmetics
	function BlackMarketManager:view_weapon_with_cosmetics(category, slot, cosmetics, ...)
		if category == CAT then
			WSE:spawn_melee_preview(slot, cosmetics)
			return
		end
		return orig_view(self, category, slot, cosmetics, ...)
	end

	local orig_color = BlackMarketManager.on_equip_weapon_color
	function BlackMarketManager:on_equip_weapon_color(category, slot, cosmetics, ...)
		if category == CAT then
			cosmetics.instance_id = cosmetics.instance_id or cosmetics.id
			WSE:set_melee_cosmetics(slot, cosmetics)
			WSE:spawn_melee_preview(slot)
			return
		end
		return orig_color(self, category, slot, cosmetics, ...)
	end
end

local function with_proxy(node, fn, ...)
	local wcd = node and node.weapon_color_data
	local ms = managers.menu_scene
	if not wcd or wcd.category ~= CAT or not ms then
		return fn(...)
	end
	local melee_id = wcd.slot
	local proxy = {}
	function proxy:alive()
		return true
	end
	function proxy:base()
		return {
			change_cosmetics = function(_, cosmetics)
				WSE:skin_melee_preview(melee_id, cosmetics)
			end
		}
	end
	ms.get_item_unit_data = function()
		return { unit = proxy }
	end
	local res = { pcall(fn, ...) }
	ms.get_item_unit_data = nil
	if not res[1] then
		WSE:log("color node refresh failed:", res[2])
		return
	end
	return unpack(res, 2)
end

if RequiredScript == "lib/managers/menu/renderers/menunodecustomizeweaponcolorgui" then
	local orig_refresh = MenuCustomizeWeaponColorInitiator.refresh_node
	function MenuCustomizeWeaponColorInitiator:refresh_node(node, ...)
		return with_proxy(node, orig_refresh, self, node, ...)
	end

	Hooks:PostHook(MenuCustomizeWeaponColorInitiator, "setup_node", "WSE_LimitColorGroups", function(self, node, node_data)
		local wcd = node and node.weapon_color_data
		local cgd = node and node.color_group_data
		if not wcd or wcd.category ~= CAT or not cgd or not WSE:melee_colors_limited(wcd.slot) then
			return
		end
		local keep = { all = true }
		for _, id in ipairs(tweak_data.blackmarket.weapon_colors or {}) do
			local td = tweak_data.blackmarket.weapon_skins[id]
			if td and td.mental_data and td.group_id then
				keep[td.group_id] = true
			end
		end
		local options = {}
		for _, opt in ipairs(cgd.options) do
			if keep[opt.value] then
				options[#options + 1] = opt
			end
		end
		cgd.options = options
		cgd.selected = 1
	end)
elseif RequiredScript == "lib/managers/menumanagerpd2" then

	local orig_visible = MenuCallbackHandler.is_weapon_color_option_visible
	function MenuCallbackHandler:is_weapon_color_option_visible(item_option, ...)
		local menu = managers.menu:active_menu()
		local node = menu and menu.logic:selected_node()
		local wcd = node and node.weapon_color_data
		if wcd and wcd.category == CAT and WSE:melee_colors_limited(wcd.slot) then
			local td = tweak_data.blackmarket.weapon_skins[item_option:value()]
			if not (td and td.mental_data) then
				return false
			end
		end
		return orig_visible(self, item_option, ...)
	end

	local orig_refresh_wc = MenuCallbackHandler.refresh_weapon_color
	function MenuCallbackHandler:refresh_weapon_color(node, ...)
		local n = node or (managers.menu:active_menu() and managers.menu:active_menu().logic:selected_node())
		return with_proxy(n, orig_refresh_wc, self, node, ...)
	end
end
