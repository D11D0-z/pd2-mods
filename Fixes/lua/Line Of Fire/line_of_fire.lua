if not FixesMerge.once(CopActionShoot, "lof") then
	return
end

local mvec3_set = mvector3.set
local aim = Vector3()
local ignore = {}
local INTERVAL = 0.15
local MAX_LOG = 20
local logged = 0
local civ_mask, wall_mask, enemy_mask, block_mask

local function init_masks()
	civ_mask = managers.slot:get_mask("civilians") + managers.slot:get_mask("hostages")
	wall_mask = managers.slot:get_mask("AI_visibility")
	enemy_mask = managers.slot:get_mask("enemies")
	block_mask = civ_mask + enemy_mask
end

local function team_of(unit)
	local mov = unit:movement()

	return mov and mov.team and mov:team()
end

local function friendly(self, unit)
	local my_team = team_of(self._unit)
	local team = team_of(unit)

	if my_team and team then
		return not (my_team.foes and my_team.foes[team.id])
	end

	return unit:in_slot(enemy_mask)
end

local function name_of(unit)
	local base = unit:base()

	return tostring(base and base._tweak_table or unit:name())
end

local function log_friendly(self, unit)
	if logged >= MAX_LOG then
		return
	end

	logged = logged + 1

	local my_team = team_of(self._unit)
	local team = team_of(unit)
	local brain = self._unit:brain()

	log(string.format("[LineOfFire] %s (team %s, logic %s) aimed at friendly %s (team %s), reaction %s",
		name_of(self._unit), tostring(my_team and my_team.id), tostring(brain and brain._current_logic_name),
		name_of(unit), tostring(team and team.id), tostring(self._attention.reaction)))
end

local function aim_pos(attention, unit)
	if attention.handler then
		mvec3_set(aim, attention.handler:get_attention_m_pos())

		return aim
	end

	if unit then
		local dmg = unit:character_damage()

		if dmg and dmg.shoot_pos_mid then
			dmg:shoot_pos_mid(aim)

			return aim
		end

		return nil
	end

	return attention.pos
end

local function blocked(self)
	local attention = self._attention
	local from = self._shoot_from_pos

	if not from then
		return false
	end

	local unit = attention.unit

	if unit and not alive(unit) then
		return false
	end

	if unit and unit:in_slot(civ_mask) then
		return true
	end

	if unit and friendly(self, unit) then
		log_friendly(self, unit)

		return true
	end

	local to = aim_pos(attention, unit)

	if not to then
		return false
	end

	if World:raycast("ray", from, to, "slot_mask", wall_mask, "ray_type", "ai_vision", "report") then
		return true
	end

	ignore[1] = self._unit
	ignore[2] = unit

	local hit = World:raycast("ray", from, to, "slot_mask", block_mask, "ignore_unit", ignore, "report")

	ignore[1] = nil
	ignore[2] = nil

	return hit and true or false
end

local orig_update = CopActionShoot.update

function CopActionShoot:update(t, ...)
	local common = self._common_data
	local allow = common and common.allow_fire

	if not allow or not self._attention then
		return orig_update(self, t, ...)
	end

	if not enemy_mask then
		init_masks()
	end

	if not self._unit:in_slot(enemy_mask) then
		return orig_update(self, t, ...)
	end

	if not self._lof_t or t >= self._lof_t then
		self._lof_t = t + INTERVAL
		self._lof_blocked = blocked(self)
	end

	if not self._lof_blocked then
		return orig_update(self, t, ...)
	end

	common.allow_fire = false

	local ok, err = pcall(orig_update, self, t, ...)

	if common.allow_fire == false then
		common.allow_fire = allow
	end

	FixesMerge.rethrow(ok, err)
end
