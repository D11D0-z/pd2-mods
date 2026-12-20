if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

FeedbackTweaks = FeedbackTweaks or {
	MEDIC_BLOCK_FALLBACK = 9,
	REPULSE_DELAY = 0.5
}

local FT = FeedbackTweaks

FT.settings = FT.settings or ModKit.settings((SavePath or "mods/saves/") .. "feedback_tweaks.json", { constant = true, map_wide = true })

local function now()
	return TimerManager:game():time()
end

local function shield_of(unit)
	local inv = unit.inventory and unit:inventory()
	local shield = inv and inv._shield_unit
	return alive(shield) and shield or nil
end

local function eligible(u_data)
	local unit = u_data.unit

	if not alive(unit) or not u_data.char_tweak.ecm_vulnerability then
		return false
	end

	if unit.brain and unit:brain().is_hostage and unit:brain():is_hostage() then
		return false
	end

	if unit:anim_data() and unit:anim_data().act then
		return false
	end

	return math.random() < u_data.char_tweak.ecm_vulnerability
end

local function give_stun(unit, head_pos, from_pos, device_unit, user_unit)
	unit:character_damage():damage_explosion({
		ach_source = "ecm",
		damage = 0,
		variant = "stun",
		attacker_unit = alive(user_unit) and user_unit or nil,
		weapon_unit = device_unit,
		col_ray = {
			position = mvector3.copy(head_pos),
			ray = (head_pos - from_pos):normalized()
		}
	})
end

local function stun_everyone(hit_pos, device_unit, user_unit)
	local function stun(u_data)
		if eligible(u_data) then
			give_stun(u_data.unit, u_data.unit:movement():m_head_pos(), hit_pos, device_unit, user_unit)
		end
	end

	for _, u_data in pairs(managers.enemy:all_enemies()) do
		stun(u_data)
	end

	for _, u_data in pairs(managers.enemy:all_civilians()) do
		stun(u_data)
	end
end

function FT.detect_and_give_dmg(hit_pos, device_unit, user_unit, range)
	if FT.settings.map_wide then
		return stun_everyone(hit_pos, device_unit, user_unit)
	end

	local mvec3_dis_sq = mvector3.distance_sq
	local slotmask = managers.slot:get_mask("bullet_impact_targets")
	local splinters = { mvector3.copy(hit_pos) }
	local dirs = {
		Vector3(range, 0, 0),
		Vector3(-range, 0, 0),
		Vector3(0, range, 0),
		Vector3(0, -range, 0),
		Vector3(0, 0, range),
		Vector3(0, 0, -range)
	}
	local pos = Vector3()

	for _, dir in ipairs(dirs) do
		mvector3.set(pos, dir)
		mvector3.add(pos, hit_pos)

		local splinter_ray = World:raycast("ray", hit_pos, pos, "slot_mask", slotmask)

		pos = (splinter_ray and splinter_ray.position or pos) - dir:normalized() * math.min(splinter_ray and splinter_ray.distance or 0, 10)

		local near_splinter = false

		for _, s_pos in ipairs(splinters) do
			if mvector3.distance_sq(pos, s_pos) < 300 then
				near_splinter = true
				break
			end
		end

		if not near_splinter then
			table.insert(splinters, mvector3.copy(pos))
		end
	end

	local range_sq = range * range
	local half_range_sq = range * 0.5

	half_range_sq = half_range_sq * half_range_sq

	local function chk(u_data)
		local unit = u_data.unit

		if not eligible(u_data) then
			return
		end

		local head_pos = unit:movement():m_head_pos()
		local dis_sq = mvec3_dis_sq(head_pos, hit_pos)

		if dis_sq > range_sq then
			return
		end

		local shield = shield_of(unit)
		local ignore = shield and { unit, shield } or unit

		for i_splinter, s_pos in ipairs(splinters) do
			local ray_hit = World:raycast("ray", s_pos, head_pos, "slot_mask", slotmask, "ignore_unit", ignore, "report")

			if not ray_hit and (i_splinter == 1 or dis_sq < half_range_sq) then
				give_stun(unit, head_pos, s_pos, device_unit, user_unit)

				break
			end
		end
	end

	for _, u_data in pairs(managers.enemy:all_enemies()) do
		chk(u_data)
	end

	for _, u_data in pairs(managers.enemy:all_civilians()) do
		chk(u_data)
	end
end

local function wrap_medic(cls)
	if not FixesMerge.once(cls, "ft") then
		return
	end

	local orig = cls.is_available_for_healing

	cls.is_available_for_healing = function(self, ...)
		if self._ft_stunned_t and now() < self._ft_stunned_t then
			return false
		end

		return orig(self, ...)
	end
end

local script = RequiredScript and RequiredScript:lower()

if script == "lib/units/beings/player/states/playerstandard" then
	local orig = PlayerStandard._check_action_primary_attack

	PlayerStandard._check_action_primary_attack = function(self, t, input, ...)
		local r = orig(self, t, input, ...)

		if r and input and input.btn_throw_grenade_press and managers.blackmarket:equipped_grenade() == "pocket_ecm_jammer" then
			self:_check_action_use_ability(t, input)
		end

		return r
	end
elseif script == "lib/units/enemies/cop/copmovement" then
	local orig = CopMovement.damage_clbk

	CopMovement.damage_clbk = function(self, my_unit, damage_info, ...)
		local inv = self._ext_inventory
		local result = damage_info and damage_info.result

		if inv and alive(inv._shield_unit) and result and result.type == "hurt_sick" and damage_info.variant == "stun" then
			local shield = inv._shield_unit

			inv._shield_unit = nil

			local ok, r = pcall(orig, self, my_unit, damage_info, ...)

			inv._shield_unit = shield

			FixesMerge.rethrow(ok, r)

			local a = self._active_actions and self._active_actions[1]

			if not (a and a:type() == "hurt" and a.hurt_type and a:hurt_type() == "hurt_sick") and alive(self._unit) and not self._unit:character_damage():dead() then
				damage_info.result = {
					type = "concussion",
					variant = "stun"
				}

				return orig(self, my_unit, damage_info, ...)
			end

			return r
		end

		return orig(self, my_unit, damage_info, ...)
	end
elseif script == "lib/units/enemies/cop/copdamage" then
	Hooks:PostHook(CopDamage, "damage_explosion", "FeedbackTweaks_medic_stun", function(self, attack_data)
		if not self.is_available_for_healing or not attack_data or attack_data.variant ~= "stun" then
			return
		end

		local result = attack_data.result

		if not result or result.type ~= "hurt_sick" then
			return
		end

		local hurts = self._char_tweak and self._char_tweak.ecm_hurts
		local dur = 0

		for _, d in pairs(hurts or {}) do
			dur = math.max(dur, d)
		end

		self._ft_stunned_t = now() + (dur > 0 and dur or FT.MEDIC_BLOCK_FALLBACK)
	end)
elseif script == "lib/units/enemies/medic/medicdamage" then
	wrap_medic(MedicDamage)
elseif script == "lib/setups/gamesetup" then
	Hooks:PostHook(GameSetup, "init_finalize", "FeedbackTweaks_install", function()
		if not ECMJammerBase then
			return
		end

		ECMJammerBase._detect_and_give_dmg = FT.detect_and_give_dmg

		if not FT.pulse_wrapped then
			FT.pulse_wrapped = true

			local orig = ECMJammerBase.clbk_feedback

			ECMJammerBase.clbk_feedback = function(self, ...)
				orig(self, ...)

				if FT.settings.constant and self._feedback_clbk_id then
					managers.enemy:reschedule_delayed_clbk(self._feedback_clbk_id, TimerManager:game():time() + FT.REPULSE_DELAY)
				end
			end
		end
	end)
elseif script == "lib/managers/menumanager" then
	ModKit.menu({
		id = "feedback_tweaks_menu",
		title = "ECM Feedback",
		desc = "Changes how ECM feedback hits enemies.",
		settings = FT.settings,
		items = {
			{
				type = "toggle",
				id = "ft_constant",
				key = "constant",
				title = "Constant stun",
				desc = "Host only. ON: feedback pulses every 0.5 s, so enemies are stunned again the moment their hurt animation ends and never get a gap to shoot. OFF: vanilla pulses about every 1.5 s."
			},
			{
				type = "toggle",
				id = "ft_map_wide",
				key = "map_wide",
				title = "Map-wide range",
				desc = "Host only. ON: every enemy and civilian on the map is hit, with no distance limit and no line-of-sight check. OFF: vanilla range (25 m) and line of sight."
			}
		}
	})
end
