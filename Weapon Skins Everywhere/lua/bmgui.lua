if not _G.WSE then dofile(ModPath .. "lua/core.lua") end
local WSE = _G.WSE

local SKIN_SLOTS = { 6, 1 }
local GRID_H_MUL = 0.126
local IDENT = Idstring("wse_melee_skin")
WSE.MELEE_CATEGORY = "wse_melee"

local BUTTONS = {
	wse_mw_skins = { btn = "BTN_X", pc_btn = "menu_remove_item", name = "bm_menu_weapon_cosmetics", prio = 4, cb = "wse_melee_skins_callback" },
	wse_ms_equip = { btn = "BTN_A", name = "bm_menu_btn_equip_weapon_cosmetic", prio = 1, cb = "wse_melee_skin_equip_callback" },
	wse_ms_color = { btn = "BTN_A", name = "bm_menu_btn_equip_weapon_cosmetic", prio = 1, cb = "wse_melee_skin_customize_callback" },
	wse_ms_customize = { btn = "BTN_A", name = "bm_menu_btn_customize_weapon_color", prio = 1, cb = "wse_melee_skin_customize_callback" },
	wse_ms_remove = { btn = "BTN_X", pc_btn = "menu_remove_item", name = "bm_menu_btn_remove_weapon_cosmetic", prio = 2, cb = "wse_melee_skin_remove_callback" },
	wse_ms_preview = { btn = "BTN_STICK_R", pc_btn = "menu_preview_item", name = "bm_menu_btn_preview_weapon_cosmetic", prio = 3, cb = "wse_melee_skin_preview_callback" }
}

local function can_skin(melee_id)
	local td = melee_id and tweak_data.blackmarket.melee_weapons[melee_id]

	return WSE.settings.melee_skins and td and td.unit and true or false
end

local function full_skins(melee_id)
	local td = tweak_data.blackmarket.melee_weapons[melee_id]
	return td and td.unit and WSE.ccmap[td.unit] ~= nil
end

Hooks:PostHook(BlackMarketGui, "_setup", "WSE_AddButtons", function(self)
	if not self._btns or not alive(self._buttons) then
		return
	end
	for id, def in pairs(BUTTONS) do
		if not self._btns[id] then
			local data = {
				btn = def.btn,
				pc_btn = def.pc_btn,
				name = def.name,
				prio = def.prio,
				callback = callback(self, self, "overridable_callback", { button = id, callback = callback(self, self, def.cb) })
			}
			self._btns[id] = BlackMarketGuiButtonItem:new(self._buttons, data, 10)
		end
	end
end)

function WSE:melee_skin_icon(melee_id)
	local cos = self:melee_cosmetics(melee_id)
	local td = cos and tweak_data.blackmarket.weapon_skins[cos.id]
	local texture = td and td.is_a_color_skin and "guis/dlcs/wcs/textures/pd2/blackmarket/inv_mod_weaponcolor"
		or "guis/textures/pd2/blackmarket/inv_mod_weapon_cosmetics"
	return texture, td ~= nil
end

local function add_skin_button(data)
	for i = 1, #data do
		local item = data[i]
		if type(item) == "table" and item.name and can_skin(item.name) then
			if item.unlocked and not table.contains(item, "wse_mw_skins") then
				table.insert(item, "wse_mw_skins")
			end
			local texture, skinned = WSE:melee_skin_icon(item.name)
			item.mini_icons = item.mini_icons or {}

			local slot_right = 0
			for _, icon in ipairs(item.mini_icons) do
				if icon.right and not icon.top and icon.name ~= "wse_skin_icon" then
					slot_right = math.max(slot_right, icon.right + 18)
				end
			end
			table.insert(item.mini_icons, {
				name = "wse_skin_icon",
				texture = texture,
				right = slot_right,
				bottom = 0,
				w = 16,
				h = 16,
				layer = 1,
				stream = false,
				alpha = skinned and 1 or 0.25
			})
		end
	end
end

Hooks:PostHook(BlackMarketGui, "populate_melee_weapons", "WSE_MeleeSkinBtn", function(self, data)
	add_skin_button(data)
end)
Hooks:PostHook(BlackMarketGui, "populate_melee_weapons_new", "WSE_MeleeSkinBtnNew", function(self, data)
	add_skin_button(data)
end)

local function color_icon(id)
	local td = tweak_data.blackmarket.weapon_skins[id]
	local catalog = "guis/"
	if td and td.texture_bundle_folder then
		catalog = catalog .. "dlcs/" .. tostring(td.texture_bundle_folder) .. "/"
	end
	return catalog .. "textures/pd2/blackmarket/icons/weapon_color/" .. id
end

function BlackMarketGui:wse_melee_skins_callback(data)
	local melee_id = data.name
	local mtd = tweak_data.blackmarket.melee_weapons[melee_id]
	local node = {
		{
			name = "weapon_cosmetics",
			name_localized = managers.localization:text("bm_menu_weapon_cosmetics"),
			on_create_func_name = "wse_populate_melee_skins",
			on_create_data = { melee_id = melee_id },
			category = "melee_weapons",
			prev_node_data = data,
			override_slots = SKIN_SLOTS,
			identifier = IDENT
		}
	}
	node.topic_id = "bm_menu_blackmarket_title"
	node.topic_params = { item = managers.localization:text(mtd.name_id) }
	node.prev_node_data = data
	node.show_tabs = true
	node.panel_grid_h_mul = GRID_H_MUL
	node.panel_grid_top_padding = 1 - GRID_H_MUL
	node.skip_blur = true
	node.use_bgs = true
	node.blur_fade = self._data and self._data.blur_fade

	WSE._preview_cos = nil
	WSE:spawn_melee_preview(melee_id)
	managers.menu:open_node(self._crafting_node_name or "blackmarket_crafting_node", { node })

end

local function wanted_preview()
	local menu = managers.menu and managers.menu:active_menu()
	local node = menu and menu.logic and menu.logic:selected_node()
	local wcd = node and node.weapon_color_data
	if wcd and wcd.category == WSE.MELEE_CATEGORY then
		return wcd.slot, wcd.cosmetic_data, true
	end
	local gui = managers.menu_component and managers.menu_component._blackmarket_gui
	local tab = gui and gui._tabs and gui._selected and gui._tabs[gui._selected]
	if tab and tab._data and tab._data.identifier == IDENT then
		local melee_id = tab._data.on_create_data.melee_id
		return melee_id, WSE._preview_cos or WSE:melee_cosmetics(melee_id), false
	end
end

local function cos_key(c)
	return c and table.concat({ tostring(c.id), tostring(c.quality), tostring(c.color_index), tostring(c.pattern_scale) }, "/") or "none"
end
WSE.cos_key = cos_key

ModKit.every("WSE_MeleePreviewGuard", 0.25, function()
	local ok, err = pcall(function()
		local melee_id, cos = wanted_preview()
		if not melee_id then
			return
		end
		local item = managers.menu_scene and managers.menu_scene._item_unit
		if not item or not alive(item.unit) or item.wse_melee_id ~= melee_id then
			WSE:spawn_melee_preview(melee_id, cos)
		elseif item.wse_key ~= cos_key(cos) or (item.wse_cfg and item.unit:material_config() ~= item.wse_cfg) then
			WSE:skin_melee_preview(melee_id, cos)
		end
	end)
	if not ok then
		WSE:log("preview guard:", err)
	end
end, "menu")

function BlackMarketGui:wse_populate_melee_skins(data)
	local melee_id = data.on_create_data.melee_id
	local cur = WSE:melee_cosmetics(melee_id)
	local cur_td = cur and tweak_data.blackmarket.weapon_skins[cur.id]
	local full = full_skins(melee_id)
	local index = 0

	local function add(item)
		index = index + 1
		item.slot = index
		item.category = "melee_weapons"
		item.wse_melee_id = melee_id
		item.stream = true
		data[index] = item
	end

	do
		local is_color = cur_td and cur_td.is_a_color_skin
		local item = {
			name = is_color and cur.id or tweak_data.blackmarket.weapon_color_default,
			name_localized = managers.localization:text("bm_menu_customizable_weapon_color"),
			unlocked = true,
			equipped = is_color and true or false,
			bitmap_texture = is_color and color_icon(cur.id) or nil,
			is_a_color_skin = true,
			mid_text_no_change_alpha = true,
			mid_text = {
				selected_text = managers.localization:text("bm_menu_customizable_weapon_color"),
				noselected_text = managers.localization:text("bm_menu_customizable_weapon_color"),
				selected_color = tweak_data.screen_colors.text,
				noselected_color = tweak_data.screen_colors.text,
				font = tweak_data.menu.pd2_small_font,
				font_size = tweak_data.menu.pd2_small_font_size,
				vertical = "center"
			}
		}
		if is_color then
			table.insert(item, "wse_ms_customize")
			table.insert(item, "wse_ms_remove")
			item.double_click_btn = "wse_ms_customize"
		else
			table.insert(item, "wse_ms_color")
			item.double_click_btn = "wse_ms_color"
		end
		add(item)
	end

	if full then
		for _, s in ipairs(WSE:owned_skins()) do
			local td = tweak_data.blackmarket.weapon_skins[s.id]
			local wid = managers.blackmarket:get_weapon_id_by_cosmetic_id(s.id)
			local tex, bg = managers.blackmarket:get_weapon_icon_path(wid, { id = s.id })
			local equipped = cur and cur.id == s.id
			local item = {
				name = s.id,
				name_localized = managers.localization:text(td.name_id),
				unlocked = true,
				equipped = equipped,
				bitmap_texture = tex,
				bg_texture = bg,
				cosmetic_id = s.id,
				cosmetic_quality = s.quality,
				cosmetic_rarity = td.rarity or "common",
				global_value = td.global_value or "normal",
				wse_cos = s
			}
			table.insert(item, WSE._preview_cos and WSE._preview_cos.id == s.id and "wse_ms_equip" or "wse_ms_preview")
			if equipped then
				table.insert(item, "wse_ms_remove")
			elseif not table.contains(item, "wse_ms_equip") then
				table.insert(item, "wse_ms_equip")
			end

			item.double_click_btn = table.contains(item, "wse_ms_preview") and "wse_ms_preview" or (not equipped and "wse_ms_equip" or nil)
			add(item)
		end
	end

	for i = 1, self:calc_max_items(index, data.override_slots) do
		if not data[i] then
			data[i] = { name = "empty", name_localized = "", category = "melee_weapons", slot = i, unlocked = true, equipped = false }
		end
	end
end

function BlackMarketGui:wse_melee_skin_preview_callback(data)
	WSE._preview_cos = data.wse_cos
	WSE:spawn_melee_preview(data.wse_melee_id, data.wse_cos)
	self:reload()
end

function BlackMarketGui:wse_melee_skin_equip_callback(data)
	WSE._preview_cos = nil
	WSE:set_melee_cosmetics(data.wse_melee_id, data.wse_cos)
	WSE:spawn_melee_preview(data.wse_melee_id)
	self:reload()
end

function BlackMarketGui:wse_melee_skin_remove_callback(data)
	WSE._preview_cos = nil
	WSE:set_melee_cosmetics(data.wse_melee_id, nil)
	WSE:spawn_melee_preview(data.wse_melee_id)
	self:reload()
end

function BlackMarketGui:wse_melee_skin_customize_callback(data)
	local mtd = tweak_data.blackmarket.melee_weapons[data.wse_melee_id]
	managers.menu:open_node("blackmarket_customize_weapon_color", {
		{
			name = data.name,
			category = WSE.MELEE_CATEGORY,
			slot = data.wse_melee_id,
			cosmetic_quality = "mint",
			topic_id = "bm_menu_blackmarket_title",
			topic_params = { item = managers.localization:text(mtd.name_id) }
		}
	})
end

Hooks:PostHook(BlackMarketGui, "update_info_text", "WSE_InfoText", function(self)
	local tab = self._tabs and self._tabs[self._selected]
	if not tab or tab._data.identifier ~= IDENT or not self._slot_data or not self._slot_data.wse_melee_id then
		return
	end
	local info = self._info_texts and self._info_texts[1]
	if info then
		local mtd = tweak_data.blackmarket.melee_weapons[self._slot_data.wse_melee_id]
		info:set_text(utf8.to_upper(self._slot_data.name_localized or "") .. "\n" .. (mtd and managers.localization:text(mtd.name_id) or ""))
		info:set_visible(true)
	end
end)
