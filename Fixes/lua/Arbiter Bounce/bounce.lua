_G.ArbiterBounce = _G.ArbiterBounce or {}
local AB = _G.ArbiterBounce

AB.RESTITUTION = 0.6
AB.LIFT = 4
AB.BOUNCE_OFF_CHARACTERS = false
AB.GRACE = 0.1
AB.MAX_AFTER_BOUNCE = 1
AB.BOUNCES = 1
AB.REST_SPEED = 150
AB.PROXIMITY = 150

local function now()
	return TimerManager and TimerManager:game() and TimerManager:game():time() or 0
end

AB.now = now

function AB.is_arbiter_entry(entry)
	return type(entry) == "string" and entry:sub(-8) == "_arbiter"
end

local function is_arbiter(self)
	return AB.is_arbiter_entry(self._projectile_entry or self._tweak_projectile_entry)
end

function AB.is_character(unit)
	if not (unit and alive(unit) and unit.character_damage and unit:character_damage() ~= nil) then
		return false
	end

	AB.sentry_mask = AB.sentry_mask or managers.slot:get_mask("sentry_gun")

	return not unit:in_slot(AB.sentry_mask)
end

local is_character = AB.is_character

local function watchdog(self)
	if not self._ab_bounced or self._detonated or not Network:is_server() or not alive(self._unit) then
		return
	end

	local since = now() - (self._ab_bounce_t or now())
	local stop = since >= AB.MAX_AFTER_BOUNCE

	if not stop and since >= AB.GRACE + 0.05 then
		local body = self._unit:body(0)
		local v = body and body:velocity() or self._unit:velocity()
		stop = mvector3.length(v) < AB.REST_SPEED
	end

	if stop then
		self._timer = nil
		pcall(self._detonate, self)
	end
end

local function proximity(self)
	if self._detonated or not is_arbiter(self) or not alive(self._unit) then
		return
	end

	local player = managers.player and managers.player:player_unit()

	if not player or self:thrower_unit() ~= player then
		return
	end

	AB.enemy_mask = AB.enemy_mask or managers.slot:get_mask("enemies")

	for _, unit in ipairs(World:find_units_quick("sphere", self._unit:position(), AB.PROXIMITY, AB.enemy_mask)) do
		local dmg = unit:character_damage()

		if dmg and not (dmg.dead and dmg:dead()) then
			self._timer = nil
			self:_detonate()

			return
		end
	end
end

local function bounce(self, normal, position, velocity)
	self._ab_bounced = true
	self._ab_bounces = (self._ab_bounces or 0) + 1
	self._ab_bounce_t = now()
	self._ab_grace_t = self._ab_bounce_t + AB.GRACE

	local unit = self._unit

	if not alive(unit) or not normal then
		return false
	end

	local v = velocity or unit:velocity()
	local n = Vector3(normal.x, normal.y, normal.z)
	local d = mvector3.dot(v, n)

	if d > 0 then
		mvector3.negate(n)
		d = -d
	end

	local out = Vector3(v.x - 2 * d * n.x, v.y - 2 * d * n.y, v.z - 2 * d * n.z)
	mvector3.multiply(out, AB.RESTITUTION)

	if position then
		unit:set_position(Vector3(position.x + n.x * AB.LIFT, position.y + n.y * AB.LIFT, position.z + n.z * AB.LIFT))
	end

	for i = 0, unit:num_bodies() - 1 do
		local body = unit:body(i)

		if body then
			pcall(body.set_velocity, body, out)
		end
	end

	if not self._simulated then
		self._velocity = out
	end

	self._collided = false

	if self._sweep_data then
		unit:m_position(self._sweep_data.last_pos)
	end

	return true
end

local function in_grace(self, position, normal, velocity)
	if not (self._ab_grace_t and now() < self._ab_grace_t) then
		return false
	end

	local unit = self._unit

	if not position or not normal or not alive(unit) then
		return true
	end

	local v = velocity or unit:velocity()
	local side = mvector3.dot(unit:position() - position, normal) >= 0 and 1 or -1

	return mvector3.dot(v, normal) * side >= 0
end

local function wants_bounce(self, other_unit)
	if (self._ab_bounces or 0) >= AB.BOUNCES or self._detonated or not is_arbiter(self) then
		return false
	end

	if not AB.BOUNCE_OFF_CHARACTERS and is_character(other_unit) then
		return false
	end

	return true
end

local function wrap(class)
	if not FixesMerge.once(class, "ab") then
		return
	end

	local orig_collision = class._on_collision

	class._on_collision = function(self, col_ray, ...)
		if in_grace(self, col_ray and col_ray.position, col_ray and col_ray.normal, col_ray and col_ray.velocity) then
			self._collided = false
			return
		end

		if col_ray and col_ray.normal and wants_bounce(self, col_ray.unit) and bounce(self, col_ray.normal, col_ray.position, col_ray.velocity) then
			return
		end

		return orig_collision(self, col_ray, ...)
	end

	local orig_impact = class.clbk_impact

	class.clbk_impact = function(self, tag, unit, body, other_unit, other_body, position, normal, collision_velocity, velocity, ...)
		if in_grace(self, position, normal, velocity) then
			return
		end

		if normal and wants_bounce(self, other_unit) and bounce(self, normal, position, velocity) then
			return
		end

		return orig_impact(self, tag, unit, body, other_unit, other_body, position, normal, collision_velocity, velocity, ...)
	end
end

local function wrap_update(class)
	if not class or not rawget(class, "update") or not FixesMerge.once(class, "ab_update") then
		return
	end

	local orig_update = class.update

	class.update = function(self, ...)
		orig_update(self, ...)
		watchdog(self)
		proximity(self)
	end
end

wrap(rawget(_G, "FragGrenade"))
wrap(rawget(_G, "ElectricGrenade"))
wrap_update(rawget(_G, "GrenadeBase"))
wrap_update(rawget(_G, "PoisonGasGrenade"))
