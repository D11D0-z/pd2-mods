if not restoration then

	if PickUpWeaponInteractionExt then
		Hooks:PreHook(PickUpWeaponInteractionExt, "interact", "resPickUpWeaponclearcache", function(self, player)

			managers.weapon_factory:_clear_parts_cache()
		end)
	end

end
