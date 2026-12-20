dofile(ModPath .. "lua/core.lua")

local M = MoveBagPopup

if M.menu_hooked then
	return
end

M.menu_hooked = true

local function apply()
	M:Apply()
end

ModKit.menu({
	id = "move_bag_popup_menu",
	title = "Bag Popup",
	desc = "Change how the 'carrying bag' popup appears, or move it. Changes apply right away.",
	settings = M.settings,
	items = {
		{ type = "toggle", id = "mbp_instant", key = "instant", title = "Skip Fly-In Animation", desc = "The bag popup appears straight above your health bar instead of popping up at the crosshair and sliding over. Default: ON." },
		{ type = "slider", id = "mbp_x", key = "x", min = -50, max = 50, step = 0.5, set = function(v) M.settings.x = v apply() end, title = "Horizontal Position", desc = "Moves the popup left (negative) or right (positive), in percent of the screen width. 0 = the game's normal spot." },
		{ type = "slider", id = "mbp_y", key = "y", min = -50, max = 50, step = 0.5, set = function(v) M.settings.y = v apply() end, title = "Vertical Position", desc = "Moves the popup up (negative) or down (positive), in percent of the screen height. 0 = the game's normal spot." },
		{
			type = "button",
			id = "mbp_reset",
			title = "Reset Position",
			desc = "Put the popup back in the game's normal spot.",
			callback = function(item)
				M.settings.x = 0
				M.settings.y = 0
				ModKit.save(M.settings)
				apply()
				MenuHelper:ResetItemsToDefaultValue(item, { mbp_x = true, mbp_y = true }, 0)
			end
		}
	}
})
