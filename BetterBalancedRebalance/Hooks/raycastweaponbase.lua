function RaycastWeaponBase:_check_weapon_category(category)
	for _, type in ipairs(self:weapon_tweak_data().categories) do
		if type == category then
			return true
		end
	end
	return false
end

local init_original = RaycastWeaponBase.init
function RaycastWeaponBase:init(...)
	init_original(self, ...)
	-- Shock and Awe shotgun interaction restoration
	if table.contains(tweak_data.weapon[self._name_id].categories, "shotgun") then
		self.SHIELD_KNOCK_BACK_CHANCE = tweak_data.upgrades.values.player.shield_knock_bullet.chance / tweak_data.weapon[self._name_id].rays
	end
end

local old_run_and_shoot = RaycastWeaponBase.run_and_shoot_allowed
function RaycastWeaponBase:run_and_shoot_allowed()
	return old_run_and_shoot(self) or managers.player:has_category_upgrade("pistol", "hip_run_and_shoot") and self:_check_weapon_category("pistol")
end
