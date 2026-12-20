dofile(ModPath .. "core.lua")

local TDG = _G.TimelockDoorGlitch

ModKit.menu({
	id = "timelock_door_glitch_menu",
	title_id = "tdg_menu_title",
	desc_id = "tdg_menu_desc",
	strings = {
		tdg_menu_title = "Timelock Door Glitch",
		tdg_menu_desc = "Lets the turret + Arbiter glitch work on the Big Bank timelock doors and First World Bank vault gates.",
		tdg_enabled_title = "Enabled",
		tdg_enabled_desc = "ON: the glitch blocker body on timelock / vault doors is removed, so the glitch lets you through. OFF: the game's normal blockers. Changes apply right away, also mid-heist."
	},
	items = {
		{
			id = "tdg_enabled",
			type = "toggle",
			title_id = "tdg_enabled_title",
			desc_id = "tdg_enabled_desc",
			get = function()
				return TDG.settings.enabled ~= false
			end,
			set = function(value)
				TDG:set_enabled(value)
			end
		}
	}
})
