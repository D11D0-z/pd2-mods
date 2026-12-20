if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

local M = rawget(_G, "MainMenuToggles")

if M and M.hooked then
	return
end

M = M or {}
_G.MainMenuToggles = M
M.hooked = true

local ENTRIES = {
	{ key = "hide_social_hub", text_id = "menu_social_hub", title = "Hide Social Hub" },
	{ key = "hide_achievements", text_id = "menu_achievements", title = "Hide Achievements" },
	{ key = "hide_fbi_files", text_id = "menu_visit_fbi_files", title = "Hide FBI Files" },
	{ key = "hide_steam_items", text_id = "menu_steam_inventory", title = "Hide Steam Items" },
	{ key = "hide_community", text_id = "menu_visit_community", title = "Hide Community" },
	{ key = "hide_modworkshop", text_id = "menu_mws", title = "Hide ModWorkshop" },
	{ key = "hide_the_end", text_id = "menu_movie_the_end", title = "Hide The End" },
	{ key = "hide_career", text_id = "menu_story_missions", title = "Hide Career" }
}

local defaults = {}
local by_text = {}
local items = {}

for _, entry in ipairs(ENTRIES) do
	defaults[entry.key] = true
	by_text[entry.text_id] = entry.key
	items[#items + 1] = {
		type = "toggle",
		id = "mmt_" .. entry.key,
		key = entry.key,
		title = entry.title,
		desc = "Removes this button from the main menu. Takes effect the next time the main menu is built."
	}
end

defaults.new_layout = true
table.insert(items, 1, {
	type = "toggle",
	id = "mmt_new_layout",
	key = "new_layout",
	title = "Redesigned main menu layout",
	desc = "Top tabs with a large Play Online button. Takes effect the next time the main menu is built."
})

defaults.layout_style = 1
table.insert(items, 2, {
	type = "multi",
	id = "mmt_layout_style",
	key = "layout_style",
	title = "Main menu style",
	desc = "Kinetic: slanted blue bars. Quiet rail: top tabs. Takes effect the next time the main menu is built.",
	choices = { "Kinetic (blue bars)", "Quiet rail (top tabs)" }
})

M.settings = ModKit.settings(SavePath .. "main_menu_toggles.json", defaults)

local Item = rawget(_G, "CoreMenuItem") and CoreMenuItem.Item

if Item and not Item._mmt_wrapped then
	Item._mmt_wrapped = true

	local set_callback_handler_original = Item.set_callback_handler

	function Item:set_callback_handler(...)
		set_callback_handler_original(self, ...)

		local params = self._parameters
		local key = params and by_text[params.text_id]

		if key then
			self._visible_callback_list = self._visible_callback_list or {}
			self._visible_callback_list[#self._visible_callback_list + 1] = function()
				return not M.settings[key]
			end
		end
	end
end

ModKit.menu({
	id = "main_menu_toggles_menu",
	title = "Main Menu Buttons",
	desc = "Hide buttons from the main menu.",
	settings = M.settings,
	items = items
})
