if not _G.WSE then dofile(ModPath .. "lua/core.lua") end
local WSE = _G.WSE

local MENU_ID = "wse_options_menu"

ModKit.strings({
	wse_bm_btn_skins = "Weapon skins",
	wse_bm_btn_apply = "Apply skin",
	wse_bm_btn_remove = "Remove skin",
	wse_bm_btn_customize = "Customize color",
	wse_bm_tab_colors = "Weapon colors",
	wse_bm_tab_skins = "Weapon skins"
})

local function text(id)
	return managers.localization:text(id)
end

local function show(title, body, buttons)
	local dialog = {
		title = title,
		text = body or "",
		button_list = {},
		w = 520,
		h = 560,
		use_text_formating = true,
		clamp_to_screen = true,
		image_blend_mode = "normal",
		text_blend_mode = "add",
		title_font = tweak_data.menu.pd2_medium_font,
		title_font_size = tweak_data.menu.pd2_medium_font_size,
		font = tweak_data.menu.pd2_small_font,
		font_size = tweak_data.menu.pd2_small_font_size,
		text_formating_color = Color.white,
		text_formating_color_table = {}
	}
	for _, b in ipairs(buttons) do
		table.insert(dialog.button_list, {
			text = b.text,
			callback_func = b.callback,
			focus_callback_func = function() end
		})
	end
	table.insert(dialog.button_list, { no_text = true, no_selection = true })
	table.insert(dialog.button_list, { text = text("dialog_cancel"), cancel_button = true, focus_callback_func = function() end })
	managers.system_menu:show_buttons(dialog)
end

local function skin_name(cos)
	if not cos then
		return "None"
	end
	local td = tweak_data.blackmarket.weapon_skins[cos.id]
	if not td then
		return tostring(cos.id)
	end
	return managers.localization:text(td.name_id or ("bm_wskn_" .. cos.id))
end

function WSE:owned_colors()
	local list = {}
	for _, id in ipairs(tweak_data.blackmarket.weapon_colors or {}) do
		local td = tweak_data.blackmarket.weapon_skins[id]
		if td then
			local dlc = td.dlc or managers.dlc:global_value_to_dlc(td.global_value)
			local gv = td.global_value or managers.dlc:dlc_to_global_value(dlc)
			local unlocked = not dlc or managers.dlc:is_dlc_unlocked(dlc)
			if unlocked and managers.blackmarket:has_item(gv, "weapon_skins", id) then
				list[#list + 1] = id
			end
		end
	end
	return list
end

function WSE:owned_skins()
	local best = {}
	local qualities = tweak_data.economy.qualities
	for instance_id, item in pairs(managers.blackmarket:get_inventory_tradable() or {}) do
		local td = item.category == "weapon_skins" and tweak_data.blackmarket.weapon_skins[item.entry]
		if td and not td.is_a_color_skin and td.rarity ~= "legendary" and not td.default_blueprint then
			local cur = best[item.entry]
			local qi = qualities[item.quality] and qualities[item.quality].index or 0
			if not cur or qi > cur.qi then
				best[item.entry] = { id = item.entry, quality = item.quality, instance_id = instance_id, bonus = item.bonus, qi = qi }
			end
		end
	end
	local list = {}
	for _, v in pairs(best) do
		v.qi = nil
		list[#list + 1] = v
	end
	table.sort(list, function(a, b)
		return skin_name(a) < skin_name(b)
	end)
	return list
end

function WSE:set_melee_and_refresh(melee_id, cos)
	self:set_melee_cosmetics(melee_id, cos)
	if managers.menu_scene and managers.menu_scene.wse_refresh_melee_preview then
		managers.menu_scene:wse_refresh_melee_preview()
	end
	if self._picker_on_change then
		pcall(self._picker_on_change)
	end
end

function WSE:open_melee_picker(melee_id, on_change)
	if on_change then
		self._picker_on_change = on_change
	end
	melee_id = melee_id or self._picker_melee_id or managers.blackmarket:equipped_melee_weapon()
	self._picker_melee_id = melee_id
	local mtd = melee_id and tweak_data.blackmarket.melee_weapons[melee_id]
	if not mtd then
		return
	end
	local melee_name = managers.localization:text(mtd.name_id)
	local cur = self:melee_cosmetics(melee_id)
	local supported = mtd.unit and self.ccmap[mtd.unit] ~= nil

	local lines = { "Melee: " .. melee_name, "Skin: " .. skin_name(cur) }
	if cur then
		local ctd = tweak_data.blackmarket.weapon_skins[cur.id]
		if ctd and ctd.is_a_color_skin then
			lines[#lines + 1] = "Color variation: " .. text(tweak_data.blackmarket:get_weapon_color_index_string(cur.color_index or 1))
			local ps = tweak_data.blackmarket.weapon_color_pattern_scales[cur.pattern_scale or tweak_data.blackmarket.weapon_color_pattern_scale_default]
			if ps then
				lines[#lines + 1] = "Pattern size: " .. text(ps.name_id)
			end
		end
		local q = tweak_data.economy.qualities[cur.quality or "mint"]
		if q then
			lines[#lines + 1] = "Wear: " .. text(q.name_id)
		end
	end
	if not supported then
		lines[#lines + 1] = "\nThis melee weapon cannot take skins (no convertible material)."
	end
	if not self.settings.melee_skins then
		lines[#lines + 1] = "\nMelee skins are turned off in the mod options."
	end

	local reopen = function()
		self:open_melee_picker(melee_id)
	end
	local buttons = {}

	if supported then
		buttons[#buttons + 1] = { text = "Weapon color...", callback = function()
			local b = {}
			for _, id in ipairs(self:owned_colors()) do
				b[#b + 1] = { text = text("bm_wskn_" .. id), callback = function()
					local keep = cur and tweak_data.blackmarket.weapon_skins[cur.id] and tweak_data.blackmarket.weapon_skins[cur.id].is_a_color_skin and cur or {}
					self:set_melee_and_refresh(melee_id, {
						id = id,
						instance_id = id,
						quality = keep.quality or "mint",
						color_index = keep.color_index or 1,
						pattern_scale = keep.pattern_scale or tweak_data.blackmarket.weapon_color_pattern_scale_default
					})
					reopen()
				end }
			end
			show("Weapon color", melee_name, b)
		end }

		buttons[#buttons + 1] = { text = "My weapon skins...", callback = function()
			local b = {}
			for _, s in ipairs(self:owned_skins()) do
				local std = tweak_data.blackmarket.weapon_skins[s.id]
				local wid = managers.blackmarket:get_weapon_id_by_cosmetic_id(s.id)
				local wname = wid and tweak_data.weapon[wid] and managers.localization:text(tweak_data.weapon[wid].name_id) or ""
				b[#b + 1] = { text = skin_name(s) .. (wname ~= "" and ("  (" .. wname .. ")") or ""), callback = function()
					self:set_melee_and_refresh(melee_id, s)
					reopen()
				end }
			end
			if #b == 0 then
				b[1] = { text = "(no non-legendary weapon skins in your inventory)", callback = reopen }
			end
			show("My weapon skins", melee_name, b)
		end }
	end

	if cur and tweak_data.blackmarket.weapon_skins[cur.id] and tweak_data.blackmarket.weapon_skins[cur.id].is_a_color_skin then
		buttons[#buttons + 1] = { text = "Color variation...", callback = function()
			local b = {}
			for i = 1, #tweak_data.blackmarket.weapon_color_templates.color_variation do
				b[#b + 1] = { text = text(tweak_data.blackmarket:get_weapon_color_index_string(i)), callback = function()
					local c = clone(cur)
					c.color_index = i
					self:set_melee_and_refresh(melee_id, c)
					reopen()
				end }
			end
			show("Color variation", melee_name, b)
		end }
		buttons[#buttons + 1] = { text = "Pattern size...", callback = function()
			local b = {}
			for i, ps in ipairs(tweak_data.blackmarket.weapon_color_pattern_scales) do
				b[#b + 1] = { text = text(ps.name_id), callback = function()
					local c = clone(cur)
					c.pattern_scale = i
					self:set_melee_and_refresh(melee_id, c)
					reopen()
				end }
			end
			show("Pattern size", melee_name, b)
		end }
	end

	if cur then
		buttons[#buttons + 1] = { text = "Wear...", callback = function()
			local list = {}
			for qid, q in pairs(tweak_data.economy.qualities) do
				list[#list + 1] = { id = qid, q = q }
			end
			table.sort(list, function(a, b)
				return a.q.index > b.q.index
			end)
			local b = {}
			for _, e in ipairs(list) do
				b[#b + 1] = { text = text(e.q.name_id), callback = function()
					local c = clone(cur)
					c.quality = e.id
					self:set_melee_and_refresh(melee_id, c)
					reopen()
				end }
			end
			show("Wear", melee_name, b)
		end }
		buttons[#buttons + 1] = { text = "Remove skin", callback = function()
			self:set_melee_and_refresh(melee_id, nil)
			reopen()
		end }
	end

	show("Melee skin", table.concat(lines, "\n"), buttons)
end

ModKit.menu({
	id = MENU_ID,
	title = "Weapon Skins Everywhere",
	desc = "Cash Blaster skins, melee skins, per-profile skins.",
	settings = WSE.settings,
	items = {
		{ type = "toggle", id = "wse_per_profile", key = "per_profile", title = "Skins per profile", desc = "Each profile remembers its own skin for a weapon. Off = vanilla (skin belongs to the weapon slot)." },
		{ type = "toggle", id = "wse_melee_skins", key = "melee_skins", title = "Melee weapon skins", desc = "Show weapon skins on melee weapons (first person and inventory preview)." },
		{ type = "toggle", id = "wse_sync_melee", key = "sync_melee", title = "Show my melee skin to other players", desc = "Send your melee skin to other players who also have this mod, so they see it on your melee." },
		{ type = "toggle", id = "wse_cash_blaster_all_skins", key = "cash_blaster_all_skins", title = "Cash Blaster: allow every weapon's skins", desc = "Besides weapon colors, list other weapons' non-legendary skins for the Cash Blaster. Needs a game restart." },
		{ type = "divider", id = "wse_div" },
		{
			type = "button",
			id = "wse_melee_pick",
			title = "Choose skin for equipped melee...",
			desc = "Pick a weapon color or one of your weapon skins for the melee weapon of the current profile.",
			callback = function()
				WSE._picker_on_change = nil
				WSE:open_melee_picker(managers.blackmarket:equipped_melee_weapon())
			end
		}
	},
	on_build = function()
		if tweak_data and tweak_data.blackmarket then
			WSE:dump_melee_units()
		end
	end
})
