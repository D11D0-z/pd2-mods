if not _G.WSE then dofile(ModPath .. "lua/core.lua") end
local WSE = _G.WSE

if RequiredScript == "lib/setups/setup" then

	for _, fn in ipairs({ "load_level", "load_start_menu", "quit", "restart" }) do
		if Setup[fn] then
			Hooks:PreHook(Setup, fn, "WSE_ReleaseHeld_" .. fn, function()
				WSE:release_held()
			end)
		end
	end
elseif RequiredScript == "lib/units/cameras/fpcameraplayerbase" then

	Hooks:PostHook(FPCameraPlayerBase, "init", "WSE_PreloadMeleeSkin", function()
		local melee_id = managers.blackmarket and managers.blackmarket:equipped_melee_weapon()
		local td = melee_id and tweak_data.blackmarket.melee_weapons[melee_id]
		if td and td.unit then
			WSE:preload_melee_skin(td.unit, WSE:melee_cosmetics(melee_id))
		end
	end)

	Hooks:PostHook(FPCameraPlayerBase, "spawn_melee_item", "WSE_SkinMeleeFP", function(self)
		if not self._melee_item_units then
			return
		end
		local melee_id = managers.blackmarket:equipped_melee_weapon()
		for _, unit in ipairs(self._melee_item_units) do
			WSE:apply_melee(unit, melee_id)
		end
	end)
elseif RequiredScript == "lib/managers/menu/menuscenemanager" then

	Hooks:PostHook(MenuSceneManager, "spawn_melee_weapon_clbk", "WSE_SkinMeleeMenu", function(self, melee_weapon_id)
		local item = self._item_unit
		if item and alive(item.unit) then
			item.wse_melee_id = melee_weapon_id
			WSE:apply_melee(item.unit, melee_weapon_id)
		end
	end)

	function MenuSceneManager:wse_refresh_melee_preview()
		local item = self._item_unit
		if item and alive(item.unit) and item.wse_melee_id then
			self:spawn_melee_weapon(item.wse_melee_id)
		end
	end
end
