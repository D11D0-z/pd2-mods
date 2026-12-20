local function is_head_hit(hit)
	local unit = hit and hit.unit

	if not unit or not alive(unit) or not hit.body then
		return false
	end

	local cd = unit:character_damage()

	return cd and cd._head_body_name and hit.body:name() == cd._ids_head_body_name or false
end

local function head_multipliers(weapon, unit, user_unit)
	local cd = unit:character_damage()
	local tweak = cd and cd._char_tweak

	if not tweak or tweak.ignore_headshot or cd._damage_reduction_multiplier or not tweak.headshot_dmg_mul then
		return
	end

	local m = tweak.headshot_dmg_mul

	if alive(user_unit) and user_unit == managers.player:player_unit() then
		m = m * managers.player:upgrade_value("weapon", "passive_headshot_damage_multiplier", 1)
	end

	local b = 1

	if not tweak.no_headshot_add_mul and weapon.get_add_head_shot_mul then
		local add = weapon:get_add_head_shot_mul()

		if add then
			b = math.max(0, tweak.headshot_dmg_mul - 1) * add + 1
		end
	end

	return m, b
end

local disabled, checked

local function weaponlib_in_the_way()
	local function has_hook(class, func, phase, id)
		local hook = Hooks._function_hooks[class] and Hooks._function_hooks[class][func]
		if not hook then return false end

		for _, entry in ipairs(hook.overrides[phase]) do
			if entry.id == id then return true end
		end

		return false
	end

	if has_hook(ShotgunBase, "_fire_raycast", "pre", "weaponlib_shotgun_stack_pre")
		or has_hook(NewRaycastWeaponBase, "get_damage_falloff", "post", "weaponlib_shotgun_stack_damage") then
		return "WeaponLib pellet stacking"
	end

	if _G.WeaponLib then
		return "WeaponLib"
	end
end

local function inactive()
	if disabled then return true end

	if not checked then
		checked = true

		local reason = weaponlib_in_the_way()

		if reason then
			disabled = true
			log("[PelletStack] disabled, " .. reason .. " is installed")
		end
	end

	return disabled
end

Hooks:PreHook(ShotgunBase, "_fire_raycast", "pelletstack_pre", function(self)
	if inactive() then return end

	local on = self:weapon_tweak_data().stack_pellets

	self._pelletstack_hits = on and {} or nil
	self._pelletstack_heads = on and {} or nil
end)

Hooks:PostHook(RaycastWeaponBase, "_collect_hits", "pelletstack_collect", function(self)
	if inactive() then return end

	local counts = self._pelletstack_hits
	if not counts then return end

	local ray_hits, _, enemies_hit = Hooks:GetReturn()
	if not enemies_hit then return end

	local heads = self._pelletstack_heads
	local head_keys

	if heads and ray_hits then
		for _, hit in ipairs(ray_hits) do
			if is_head_hit(hit) then
				head_keys = head_keys or {}
				head_keys[hit.unit:key()] = true
			end
		end
	end

	for u_key in pairs(enemies_hit) do
		counts[u_key] = (counts[u_key] or 0) + 1

		if head_keys and head_keys[u_key] then
			heads[u_key] = (heads[u_key] or 0) + 1
		end
	end
end)

Hooks:PostHook(NewRaycastWeaponBase, "get_damage_falloff", "pelletstack_damage", function(self, damage, col_ray, user_unit)
	if inactive() then return end

	local counts = self._pelletstack_hits
	if not counts then return end

	local dmg = Hooks:GetReturn()
	local unit = col_ray and col_ray.unit
	local u_key = unit and alive(unit) and unit:key()
	local n = u_key and counts[u_key]
	if not dmg or not n or n < 2 then return end

	local h = (self._pelletstack_heads and self._pelletstack_heads[u_key]) or 0
	local max = tonumber(self:weapon_tweak_data().stack_pellets)

	if max then
		n = math.min(n, max)
		h = math.min(h, n)
	end

	local factor = n
	local m, b

	if h > 0 and is_head_hit(col_ray) then
		m, b = head_multipliers(self, unit, user_unit)

		if m and m > 0 then
			factor = h + (n - h) * b / m
		end
	end

	return dmg * factor
end)
