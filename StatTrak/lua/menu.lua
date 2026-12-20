-- Options > Mod Options > StatTrak. Saved to mods/saves/stattrak_settings.json.
dofile(ModPath .. 'lua/core.lua')

local ST = StatTrak
local MENU_ID = 'stattrak_options'
local POSITION_KEYS = { 'side', 'flip', 'offset_side', 'offset_forward', 'offset_up', 'size' }

-- The gun the position buttons apply to: the one in your hands in a heist,
-- else the one last opened in the inventory, else your equipped primary.
local function current_weapon_id()
	local player = managers.player and managers.player:player_unit()
	if alive(player) and player:inventory() then
		local unit = player:inventory():equipped_unit()
		if alive(unit) and unit:base() and unit:base()._name_id then
			return unit:base()._name_id
		end
	end

	local bm = managers.blackmarket
	if not bm then return nil end
	local v = ST._last_viewed
	local crafted = v and bm:get_crafted_category_slot(v.category, v.slot)
	if crafted then return crafted.weapon_id end
	local primary = bm:equipped_primary()
	return primary and primary.weapon_id
end

local function changed()
	ST:save_settings()
	ST:rebuild_all()
end

ModKit.strings({
	stattrak_menu_title = 'StatTrak',
	stattrak_menu_desc = 'Kill counter attachment settings',
	stattrak_seed_title = 'Start from existing kills',
	stattrak_seed_desc = 'New counters start from the kills the game already recorded for that gun type. Only affects counters made after you change this.',
	stattrak_side_title = 'Side of the gun',
	stattrak_side_desc = 'Which side the counter sits on. Left is the side you see in first person.',
	stattrak_side_left = 'Left',
	stattrak_side_right = 'Right',
	stattrak_side_both = 'Both',
	stattrak_flip_title = 'Flip text',
	stattrak_flip_desc = 'Turn this on if the counter reads backwards.',
	stattrak_offset_side_title = 'Distance from gun (cm)',
	stattrak_offset_side_desc = 'How far out from the charm mount point the counter sits.',
	stattrak_offset_forward_title = 'Forward / back (cm)',
	stattrak_offset_forward_desc = 'Moves the counter along the barrel. Negative moves it towards the stock.',
	stattrak_offset_up_title = 'Up / down (cm)',
	stattrak_offset_up_desc = 'Moves the counter up or down.',
	stattrak_size_title = 'Size',
	stattrak_size_desc = 'Counter size. 1 = 3.6 x 1.1 cm.',
	stattrak_save_pos_title = 'Use this position for current gun only',
	stattrak_save_pos_desc = 'Saves the position settings above for the gun in your hands (or last opened in the inventory). Other guns keep the general settings.',
	stattrak_reset_pos_title = 'Reset current gun to general position',
	stattrak_reset_pos_desc = 'Removes the saved position for the gun in your hands (or last opened in the inventory).',
	stattrak_housing_title = 'Show housing',
	stattrak_housing_desc = 'Metal housing around the screen.',
	stattrak_debug_title = 'Log kills',
	stattrak_debug_desc = 'Writes each counted kill to the BLT log, for checking the counter.',
})

Hooks:Add('MenuManagerSetupCustomMenus', 'StatTrak_SetupMenu', function()
	MenuHelper:NewMenu(MENU_ID)
end)

Hooks:Add('MenuManagerPopulateCustomMenus', 'StatTrak_PopulateMenu', function()
	local s = ST.settings

	MenuCallbackHandler.stattrak_toggle = function(_, item)
		s[item:name():gsub('^stattrak_', '')] = item:value() == 'on'
		changed()
	end

	MenuCallbackHandler.stattrak_slider = function(_, item)
		s[item:name():gsub('^stattrak_', '')] = item:value()
		changed()
	end

	MenuCallbackHandler.stattrak_side = function(_, item)
		s.side = item:value()
		changed()
	end

	MenuCallbackHandler.stattrak_save_pos = function()
		local weapon_id = current_weapon_id()
		if not weapon_id then return end
		local pos = {}
		for _, k in ipairs(POSITION_KEYS) do pos[k] = s[k] end
		ST.positions[weapon_id] = pos
		ModKit.write_json(ST.positions_path, ST.positions)
		ST:log('saved position for', weapon_id)
		ST:rebuild_all()
	end

	MenuCallbackHandler.stattrak_reset_pos = function()
		local weapon_id = current_weapon_id()
		if not weapon_id or not ST.positions[weapon_id] then return end
		ST.positions[weapon_id] = nil
		ModKit.write_json(ST.positions_path, ST.positions)
		ST:rebuild_all()
	end

	local p = 100
	local function prio() p = p - 1 return p end

	MenuHelper:AddToggle({
		id = 'stattrak_seed_from_stats', title = 'stattrak_seed_title', desc = 'stattrak_seed_desc',
		callback = 'stattrak_toggle', value = s.seed_from_stats, menu_id = MENU_ID, priority = prio(),
	})
	MenuHelper:AddMultipleChoice({
		id = 'stattrak_side', title = 'stattrak_side_title', desc = 'stattrak_side_desc',
		callback = 'stattrak_side', items = { 'stattrak_side_left', 'stattrak_side_right', 'stattrak_side_both' },
		value = s.side, menu_id = MENU_ID, priority = prio(),
	})
	MenuHelper:AddToggle({
		id = 'stattrak_housing', title = 'stattrak_housing_title', desc = 'stattrak_housing_desc',
		callback = 'stattrak_toggle', value = s.housing, menu_id = MENU_ID, priority = prio(),
	})
	MenuHelper:AddToggle({
		id = 'stattrak_flip', title = 'stattrak_flip_title', desc = 'stattrak_flip_desc',
		callback = 'stattrak_toggle', value = s.flip, menu_id = MENU_ID, priority = prio(),
	})
	local sliders = {
		{ 'offset_side', -2, 8, 0.1 },
		{ 'offset_forward', -30, 30, 0.5 },
		{ 'offset_up', -10, 10, 0.1 },
		{ 'size', 0.25, 4, 0.05 },
	}
	for _, sl in ipairs(sliders) do
		MenuHelper:AddSlider({
			id = 'stattrak_' .. sl[1], title = 'stattrak_' .. sl[1] .. '_title', desc = 'stattrak_' .. sl[1] .. '_desc',
			callback = 'stattrak_slider', value = s[sl[1]], min = sl[2], max = sl[3], step = sl[4],
			show_value = true, menu_id = MENU_ID, priority = prio(),
		})
	end
	MenuHelper:AddButton({
		id = 'stattrak_save_pos', title = 'stattrak_save_pos_title', desc = 'stattrak_save_pos_desc',
		callback = 'stattrak_save_pos', menu_id = MENU_ID, priority = prio(),
	})
	MenuHelper:AddButton({
		id = 'stattrak_reset_pos', title = 'stattrak_reset_pos_title', desc = 'stattrak_reset_pos_desc',
		callback = 'stattrak_reset_pos', menu_id = MENU_ID, priority = prio(),
	})
	MenuHelper:AddToggle({
		id = 'stattrak_debug', title = 'stattrak_debug_title', desc = 'stattrak_debug_desc',
		callback = 'stattrak_toggle', value = s.debug, menu_id = MENU_ID, priority = prio(),
	})
end)

Hooks:Add('MenuManagerBuildCustomMenus', 'StatTrak_BuildMenu', function(menu_manager, nodes)
	nodes[MENU_ID] = MenuHelper:BuildMenu(MENU_ID)
	MenuHelper:AddMenuItem(nodes.blt_options, MENU_ID, 'stattrak_menu_title', 'stattrak_menu_desc')
end)
