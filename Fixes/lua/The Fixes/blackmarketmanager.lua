TheFixesPreventer = TheFixesPreventer or {}
if not TheFixesPreventer.crash_custom_weap_and_parts then

	local origfunc = BlackMarketManager.get_silencer_concealment_modifiers
	function BlackMarketManager:get_silencer_concealment_modifiers(weapon, ...)
		if type(weapon) ~= "table" then
			return 0
		end
		for k,v in pairs(weapon.blueprint or {}) do
			if not tweak_data.weapon.factory.parts[v] then
				weapon.blueprint[k] = nil
			end
		end
		local weapon_id = weapon.weapon_id or (weapon.factory_id and managers.weapon_factory:get_weapon_id_by_factory_id(weapon.factory_id) or nil)
		if weapon_id and tweak_data.weapon[weapon_id] then
			return origfunc(self, weapon, ...)
		else
			return 0
		end
	end
end

if not TheFixesPreventer.crash_custom_deployable then

	local origfunc3 = BlackMarketManager.equipped_deployable
	function BlackMarketManager:equipped_deployable(slot, ...)
		local res = origfunc3(self, slot, ...)

		if not tweak_data.equipments[res] then
			return nil
		end

		if slot == 2 and not managers.player:has_category_upgrade("player", "second_deployable") then
			return nil
		end

		return res
	end
end

if not TheFixesPreventer.crash_custom_van_skin then

	local van_skin_orig = BlackMarketManager.equipped_van_skin
	function BlackMarketManager:equipped_van_skin(...)
		local res = van_skin_orig(self, ...) or ''

		if not tweak_data.van.skins[res] then
			return tweak_data.van.default_skin_id
		end

		return res
	end
end

if not TheFixesPreventer.crash_weapon_platform_blackmarket then

	local acq_weap_plm_orig = BlackMarketManager.on_aquired_weapon_platform
	function BlackMarketManager:on_aquired_weapon_platform(upgrade, ...)
		if upgrade
			and upgrade.weapon_id
			and tweak_data.weapon[upgrade.weapon_id]
			and tweak_data.weapon[upgrade.weapon_id].use_data
		then
			acq_weap_plm_orig(self, upgrade, ...)
		end
	end
end

if not TheFixesPreventer.crash_add_to_inv_blackmarket then
	local add_crafted_to_inv_orig = BlackMarketManager.add_crafted_weapon_blueprint_to_inventory
	function BlackMarketManager:add_crafted_weapon_blueprint_to_inventory(category, slot, ...)
		if not self._global.crafted_items[category] or not self._global.crafted_items[category][slot]
			or not self._global.crafted_items[category][slot].blueprint
		then
			if self._global.crafted_items[category] then
				self._global.crafted_items[category][slot] = nil
			end
			return
		end

		add_crafted_to_inv_orig(self, category, slot, ...)
	end
end

if not TheFixesPreventer.crash_get_char_by_name_blackmarket then

	local get_char_by_name_orig = BlackMarketManager.get_character_id_by_character_name
	function BlackMarketManager:get_character_id_by_character_name(...)
		local res = get_char_by_name_orig(self, ...)

		if not tweak_data.blackmarket.characters[res] then
			return 'ai_dallas'
		end

		return res
	end
end

if not TheFixesPreventer.crash_calc_sus_offset_blackmarket then

	local calc_sus_offset_orig = BlackMarketManager._calculate_suspicion_offset
	function BlackMarketManager:_calculate_suspicion_offset(index, ...)
		if type(tweak_data.weapon.stats.concealment) == "table" and not tweak_data.weapon.stats.concealment[index] then
			index = #tweak_data.weapon.stats.concealment
		end

		return calc_sus_offset_orig(self, index, ...)
	end
end

if not TheFixesPreventer.crash_weap_unlock_by_craft_blackmarket then

	local weap_unlock_by_craft_orig = BlackMarketManager.weapon_unlocked_by_crafted
	function BlackMarketManager:weapon_unlocked_by_crafted(category, slot, ...)
		local crafted = self._global.crafted_items[category][slot]

		if crafted and crafted.weapon_id then
			if not Global.blackmarket_manager.weapons[crafted.weapon_id] then
				return false
			end
		end

		return weap_unlock_by_craft_orig(self, category, slot, ...)
	end
end

if not TheFixesPreventer.crash_weapon_colors_have_boost_field then

	local _f_get_weapon_stats = BlackMarketManager._get_weapon_stats
	function BlackMarketManager:_get_weapon_stats(weapon_id, blueprint, cosmetics, ...)
		if cosmetics and cosmetics.id then
			local skin = tweak_data.blackmarket.weapon_skins[cosmetics.id]
			if skin and skin.is_a_color_skin then
				cosmetics.bonus = nil
			end
		end
		return _f_get_weapon_stats(self, weapon_id, blueprint, cosmetics, ...)
	end
end

if not TheFixesPreventer.crash_event_mask_unowned then

    Hooks:PreHook(BlackMarketManager, "_verify_dlc_items", "TF_BlackMarketManager__verify_dlc_items", function(self, ...)
        local equipped_mask = managers.blackmarket:equipped_mask()

        if not equipped_mask then
            return
        end

        local event_job_challenge = managers.event_jobs:get_challenge_from_reward("masks", equipped_mask.mask_id)

        if event_job_challenge and not event_job_challenge.completed then
            self:equip_mask(1)
        end
    end)
end
