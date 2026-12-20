if not _G.BSDValues then
	dofile(ModPath .. "bsd_values.lua")
end

local V = _G.BSDValues
local MENU_ID = "better_skill_descriptions_menu"

Hooks:Add("LocalizationManagerPostInit", "BSD_MenuLocalization", function(loc)
	loc:add_localized_strings({
		bsd_menu_title = "Better Skill Descriptions",
		bsd_menu_desc = "Options for the skill descriptions.",
		bsd_exact_values_title = "Show exact values",
		bsd_exact_values_desc = "Adds each skill's exact numbers, read from the game's own data, under its description."
	})
end)

Hooks:Add("MenuManagerSetupCustomMenus", "BSD_SetupMenu", function()
	MenuHelper:NewMenu(MENU_ID)
end)

Hooks:Add("MenuManagerPopulateCustomMenus", "BSD_PopulateMenu", function()
	MenuCallbackHandler.bsd_toggle_exact_values = function(_, item)
		V.enabled = item:value() == "on"
		V.reset_cache()
		V.save_settings()
	end

	MenuHelper:AddToggle({
		id = "bsd_exact_values",
		title = "bsd_exact_values_title",
		desc = "bsd_exact_values_desc",
		callback = "bsd_toggle_exact_values",
		value = V.enabled,
		menu_id = MENU_ID
	})
end)

Hooks:Add("MenuManagerBuildCustomMenus", "BSD_BuildMenu", function(_, nodes)
	nodes[MENU_ID] = MenuHelper:BuildMenu(MENU_ID)
	MenuHelper:AddMenuItem(nodes["blt_options"], MENU_ID, "bsd_menu_title", "bsd_menu_desc")
end)
