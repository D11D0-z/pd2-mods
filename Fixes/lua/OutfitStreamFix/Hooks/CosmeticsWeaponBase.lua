local orig_update_materials = NewRaycastWeaponBase._update_materials

function NewRaycastWeaponBase:_update_materials(...)
	local parts = self._parts

	if not parts then
		return
	end

	if type(parts) == "table" then
		local pruned = 0

		for part_id, part in pairs(parts) do
			if type(part) == "table" and part.unit ~= nil and not alive(part.unit) then
				if part.package then
					managers.weapon_factory:unload_package(part.package)
				end

				parts[part_id] = nil
				pruned = pruned + 1
			end
		end

		if pruned > 0 then
			OutfitStreamFix:log("WARNING: pruned " .. pruned ..
				" dead part unit(s) before updating materials")
		end
	end

	return orig_update_materials(self, ...)
end

local orig_apply_cosmetics = NewRaycastWeaponBase._apply_cosmetics

function NewRaycastWeaponBase:_apply_cosmetics(async_clbk, ...)
	if not alive(self._unit) then
		OutfitStreamFix:log("Skipped cosmetics, the weapon no longer exists")

		return
	end

	return orig_apply_cosmetics(self, async_clbk, ...)
end
