APR = APR or {}
APR.custom_buffs = APR.custom_buffs or 0

local MIN_PLATE_DAMAGE = 0.5

local function armor_pierce_value(attack_data)
	local value = 0
	local attacker = attack_data.attacker_unit
	local player_unit = managers.player:player_unit()
	local weapon_base = alive(attack_data.weapon_unit) and attack_data.weapon_unit:base()

	if attacker == player_unit and weapon_base and not weapon_base.thrower_unit then
		value = value + (weapon_base.armor_piercing_chance and weapon_base:armor_piercing_chance() or 0)
		value = value + managers.player:upgrade_value("player", "armor_piercing_chance", 0)
		value = value + managers.player:upgrade_value("weapon", "armor_piercing_chance", 0)
		value = value + managers.player:upgrade_value("weapon", "armor_piercing_chance_2", 0)

		if weapon_base.got_silencer and weapon_base:got_silencer() then
			value = value + managers.player:upgrade_value("weapon", "armor_piercing_chance_silencer", 0)
		end

		if weapon_base.is_category and weapon_base:is_category("saw") then
			value = value + managers.player:upgrade_value("saw", "armor_piercing_chance", 0)
		end
	elseif alive(attacker) and attacker:base() and attacker:base().sentry_gun then
		local owner = attacker:base():get_owner()

		if alive(owner) then
			if owner == player_unit then
				value = value + managers.player:upgrade_value("sentry_gun", "armor_piercing_chance", 0)
				value = value + managers.player:upgrade_value("sentry_gun", "armor_piercing_chance_2", 0)
			elseif owner:base() and owner:base().upgrade_value then
				value = value + (owner:base():upgrade_value("sentry_gun", "armor_piercing_chance") or 0)
				value = value + (owner:base():upgrade_value("sentry_gun", "armor_piercing_chance_2") or 0)
			end
		end
	end

	return value
end

if CopDamage and not CopDamage._apr_hooked then
	CopDamage._apr_hooked = true

	local damage_bullet_original = CopDamage.damage_bullet

	function CopDamage:damage_bullet(attack_data, ...)
		local col_ray = attack_data and attack_data.col_ray
		local body = col_ray and col_ray.body

		if not self._has_plate or not body or attack_data.armor_piercing or self._dead or self._invulnerable
			or body:name() ~= self._ids_plate_name then
			return damage_bullet_original(self, attack_data, ...)
		end

		local pierce = armor_pierce_value(attack_data) + (APR.custom_buffs or 0)
		APR.custom_buffs = 0

		local original_damage = attack_data.damage

		attack_data.damage = original_damage * math.min(1, math.lerp(MIN_PLATE_DAMAGE, 1, pierce))
		attack_data.armor_piercing = true

		local result = damage_bullet_original(self, attack_data, ...)

		attack_data.armor_piercing = nil

		if result == nil or result == "friendly_fire" then
			attack_data.damage = original_damage
		end

		return result
	end
end
