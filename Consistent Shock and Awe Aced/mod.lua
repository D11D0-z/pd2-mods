local damage_required = 200

knockback_tracker = knockback_tracker or {}

if RequiredScript == "lib/units/weapons/raycastweaponbase" and RaycastWeaponBase and RaycastWeaponBase.chk_shield_knock then
	Hooks:OverrideFunction(RaycastWeaponBase, "chk_shield_knock", function (self, hit_unit, col_ray, weapon_unit, user_unit, damage)
		if not self:can_shield_knock() or not hit_unit:in_slot(self.shield_mask) then
			return false
		end

		local enemy_unit = hit_unit:parent()
		local char_dmg_ext = alive(enemy_unit) and enemy_unit:character_damage()

		if not char_dmg_ext or not char_dmg_ext.force_hurt then
			return false
		end

		if char_dmg_ext.is_immune_to_shield_knockback and char_dmg_ext:is_immune_to_shield_knockback() then
			return false
		end

		local key = hit_unit:key()

		knockback_tracker[key] = knockback_tracker[key] or 0
		knockback_tracker[key] = knockback_tracker[key] + damage * 10

		if knockback_tracker[key] >= damage_required then
			knockback_tracker[key] = 0

			local damage_info = {
				damage = 0,
				type = "shield_knock",
				variant = "melee",
				col_ray = col_ray,
				result = {
					variant = "melee",
					type = "shield_knock"
				}
			}

			char_dmg_ext:force_hurt(damage_info)

			return true
		end

		return false
	end)
end

if RequiredScript == "lib/units/enemies/cop/copmovement" and CopMovement then

	Hooks:PostHook(CopMovement, "play_redirect", "CSAA_CopMovement_play_redirect", function(self, redirect_name, at_time)
		if redirect_name == "shield_knock" and self._unit and self._unit:inventory()
		and self._unit:inventory()._shield_unit and knockback_tracker[self._unit:inventory()._shield_unit:key()] then
			knockback_tracker[self._unit:inventory()._shield_unit:key()] = nil
		end
	end)
end

if RequiredScript == "lib/managers/enemymanager" and EnemyManager then

	Hooks:PostHook(EnemyManager, "unregister_shield", "CSAA_EnemyManager_unregister_shield", function(self, shield_unit)
		if knockback_tracker[shield_unit:key()] then
			knockback_tracker[shield_unit:key()] = nil
		end
	end)
end
