_G.ce = _G.ce or {}

ce.rt = ce.rt or { pending = false, m = false, w = nil }
local rt = ce.rt

local sd = 300

local wp = {
	{"^launcher_frag$", "gl"}, {"^gre_m79$", "gl"},
	{"^launcher_frag_m32$", "pg"}, {"^m32$", "pg"},
	{"^launcher_frag_slap$", "c4"}, {"^slap$", "c4"},
	{"^launcher_frag_china$", "cp"}, {"^china$", "cp"},
	{"^launcher_frag_arbiter$", "ar"}, {"^arbiter$", "ar"},
	{"^launcher_frag_ms3gl$", "bs"}, {"^ms3gl$", "bs"},
	{"^rocket_frag$", "hr"}, {"^rpg7$", "hr"},
	{"^rocket_ray_frag$", "cm"}, {"^ray$", "cm"},
	{"^crossbow_arrow", "pc"}, {"^hunter$", "pc"},
	{"^west_arrow", "pb"}, {"^plainsrider$", "pb"},
	{"^frankish_arrow", "lc"}, {"^frankish$", "lc"},
	{"^ecp_arrow", "ab"}, {"^ecp$", "ab"},
	{"^long_arrow", "lb"}, {"^long$", "lb"},
	{"^arblast_arrow", "hc"}, {"^arblast$", "hc"},
	{"^snowball$", "sb"}, {"^xmas_snowball$", "sb"}
}

local function match(name)
	if type(name) ~= "string" then
		return
	end
	for _, v in ipairs(wp) do
		if name:find(v[1]) then
			return v[2]
		end
	end
end

local function gk(u)
	local b = alive(u) and u:base()
	if not b then
		return
	end
	local k = match(b._projectile_entry) or match(b._projectile_type) or match(b._tweak_projectile_entry)
	if k then
		return k
	end
	if b.get_name_id then
		local ok, n = pcall(b.get_name_id, b)
		if ok and n then
			k = match(n)
			if k then
				return k
			end
			local w_tweak = tweak_data and tweak_data.weapon and tweak_data.weapon[n]
			if w_tweak and w_tweak.categories then
				for _, cat in ipairs(w_tweak.categories) do
					if cat == "shotgun" then
						return "sg"
					end
				end
			end
		end
	end
	return nil
end

local function mine(s)
	local player = managers.player and managers.player:player_unit()
	if not alive(player) then
		return false
	end
	return s._thrower_unit == player or s._owner == player
end

local getinfo, getlocal = debug.getinfo, debug.getlocal

local function fs()

	for level = 2, 9 do
		if not getinfo(level, "S") then
			break
		end
		local _, s = getlocal(level, 1)
		if type(s) == "table" and s._unit and mine(s) then
			return true, gk(s._unit)
		end
	end
	return false
end

if RequiredScript == "lib/managers/explosionmanager" and ExplosionManager and not ce.explosion_hooked then
	ce.explosion_hooked = true

	Hooks:PreHook(ExplosionManager, "detect_and_give_dmg", "ddg_f", function(self, params)
		local player = managers.player:player_unit()
		rt.pending = params and alive(params.user) and params.user == player or false

		rt.w = rt.pending and gk(params.owner) or nil
	end)

	Hooks:PostHook(ExplosionManager, "detect_and_give_dmg", "ddg_ca", function(self, params)
		rt.pending = false
		rt.w = nil
	end)

	Hooks:PreHook(ExplosionManager, "give_local_player_dmg", "ddg_fb", function(self, pos, range, damage, ignite_character)
		local f_pending, f_w = fs()
		if f_pending then
			rt.pending = f_pending
			rt.w = f_w
		end
		if not rt.pending then
			return
		end
		if tweak_data.weapon and tweak_data.weapon.trip_mines and damage == tweak_data.weapon.trip_mines.player_damage then
			rt.m = true
		end
	end)

	Hooks:PostHook(ExplosionManager, "give_local_player_dmg", "ddg_cb", function(self, pos, range, damage, ignite_character)
		rt.pending = false
		rt.m = false
		rt.w = nil
	end)
end

if RequiredScript == "lib/units/beings/player/playerdamage" and PlayerDamage and not ce.playerdamage_hooked then
	ce.playerdamage_hooked = true

	Hooks:PreHook(PlayerDamage, "damage_explosion", "ddg_nf", function(self, attack_data)
		if not rt.pending then
			return
		end
		rt.pending = false

		if not attack_data or not attack_data.position or not attack_data.range or not alive(self._unit) then
			return
		end

		local distance = mvector3.distance(attack_data.position, self._unit:position())
		if distance > sd then
			return
		end

		local settings = ce.settings or {}
		local k = rt.m and "mo" or rt.w or "eo"
		local o = (settings[k] or (rt.m and -0.75 or -3.225)) / 7.5

		attack_data.damage = math.max((attack_data.damage or 1) + o, 0)
		attack_data.range = 1000000000
	end)
end
