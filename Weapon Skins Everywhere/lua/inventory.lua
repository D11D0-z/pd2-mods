if not _G.WSE then dofile(ModPath .. "lua/core.lua") end
local WSE = _G.WSE

Hooks:PostHook(PlayerInventoryGui, "_update_mod_boxes", "WSE_MeleeSkinIcon", function(self)
	local melee = self._boxes_by_name and self._boxes_by_name.melee
	local melee_id = managers.blackmarket:equipped_melee_weapon()
	local mtd = melee_id and tweak_data.blackmarket.melee_weapons[melee_id]
	if not melee or not alive(melee.panel) or not mtd or not mtd.unit or not WSE.settings.melee_skins or not WSE.melee_skin_icon then
		return
	end
	local panel = melee.panel
	local texture, skinned = WSE:melee_skin_icon(melee_id)
	local w = (panel:w() - 4) / 8
	local icon_box = self:create_box({
		name = "icon_melee_wse_skin",
		bg_blend_mode = "normal",
		layer = 2,
		padding = 0,
		text = false,
		use_borders = false,
		w = w,
		h = w,
		image = texture,
		alpha = skinned and 1 or 0.25,
		clbks = {
			left = function()
				BlackMarketGui.wse_melee_skins_callback(self, { name = melee_id })
			end
		},
		links = { up = "melee", down = "melee", left = "melee", right = "melee" }
	})
	icon_box:set_rightbottom(panel:right() - 2, panel:bottom() - 2)
	icon_box:set_visible(panel:visible())
end)
