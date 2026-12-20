local mvec3_set = mvector3.set
local mvec3_set_z = mvector3.set_z
local mvec3_dot = mvector3.dot
local mvec3_len = mvector3.length
local mvec3_norm = mvector3.normalize
local mvec3_mul = mvector3.multiply
local mvec3_add = mvector3.add
local mvec3_set_len = mvector3.set_length
local math_min = math.min

local AIR_SPEED = 185
local AIR_ACCEL_PER_POINT = 175
local AIR_DRIFT_DECEL = 250
local SPRINT_SPEED = 575

local wish_dir = Vector3()
local tmp_vec = Vector3()
local new_pos = Vector3()

local function settings()
	local s = ModernMovement and ModernMovement.settings
	return s
end

local function enabled()
	local s = settings()
	return s and s.airstrafe ~= false
end

function PlayerStandard:_mm_airstrafe_active()
	local sd = self._state_data
	return sd.in_air and not sd.on_ladder and not sd.on_zipline and not self._is_sliding and not self._pd3ms_vaulting and not self:on_ladder()
end

local orig_update_movement = PlayerStandard._update_movement

function PlayerStandard:_update_movement(t, dt, ...)
	self._mm_as_now = t

	if not enabled() or not dt or dt <= 0 or not self:_mm_airstrafe_active() then
		self._mm_as_vel = nil
		self._mm_as_last_pos = nil
		return orig_update_movement(self, t, dt, ...)
	end

	local s = settings()
	local air_accel = tonumber(s.airaccel) or 10

	local vel = self._mm_as_vel
	if vel and self._mm_as_jump_t ~= self._jump_t then
		vel = nil
		self._mm_as_vel = nil
		self._mm_as_last_pos = nil
	end
	self._mm_as_jump_t = self._jump_t
	if not vel then
		vel = Vector3()
		mvec3_set(vel, self._last_velocity_xy)
		mvec3_set_z(vel, 0)
		self._mm_as_vel = vel

		self._mm_as_max = math.max(SPRINT_SPEED, mvec3_len(vel))
		self._mm_as_spd1, self._mm_as_spd2 = nil, nil
	elseif self._mm_as_last_pos and self._mm_as_last_dt and self._mm_as_spd2 then

		mvec3_set(tmp_vec, self._pos)
		mvector3.subtract(tmp_vec, self._mm_as_last_pos)
		mvec3_set_z(tmp_vec, 0)
		mvector3.divide(tmp_vec, self._mm_as_last_dt)
		local actual = mvec3_len(tmp_vec)
		local expected = math.min(self._mm_as_spd1, self._mm_as_spd2)
		if expected > 100 and actual < expected * 0.6 then
			mvec3_set(vel, tmp_vec)
		end
	end

	local input = 0

	if self._move_dir then
		mvec3_set(wish_dir, self._move_dir)
		mvec3_set_z(wish_dir, 0)
		input = math_min(1, mvec3_len(wish_dir))
	end

	if input <= 0 then
		local speed = mvec3_len(vel)
		if speed > 0 then
			mvec3_mul(vel, math.max(0, speed - AIR_DRIFT_DECEL * dt) / speed)
		end
	else
		mvec3_norm(wish_dir)

		local ok, max_walk = pcall(self._get_max_walk_speed, self, t)
		local wanted = (ok and tonumber(max_walk) or AIR_SPEED) * input
		local speed = mvec3_len(vel)
		local was_still = speed <= 0

		mvec3_set(tmp_vec, wish_dir)
		mvec3_mul(tmp_vec, wanted)

		if self._jump_vel_xy and speed > 0 and mvec3_dot(self._jump_vel_xy, vel) > 0 then
			local jx, jy = vel.x / speed, vel.y / speed
			local fwd_dot = jx * tmp_vec.x + jy * tmp_vec.y

			if fwd_dot < speed then
				local extra = speed * (jx * wish_dir.x + jy * wish_dir.y) - fwd_dot
				mvector3.set_static(tmp_vec, tmp_vec.x + jx * extra, tmp_vec.y + jy * extra, 0)
			end
		end

		mvector3.step(vel, vel, tmp_vec, AIR_ACCEL_PER_POINT * air_accel * dt)

		if was_still then
			mvec3_set_len(vel, math.max(mvec3_len(vel), 100))
		end
	end

	local max_speed = self._mm_as_max or SPRINT_SPEED
	if mvec3_len(vel) > max_speed then
		mvec3_set_len(vel, max_speed)
	end

	local ret = orig_update_movement(self, t, dt, ...)

	if self:_mm_airstrafe_active() then
		local cur = self._unit:position()
		mvec3_set(new_pos, vel)
		mvec3_mul(new_pos, dt)
		mvec3_add(new_pos, self._pos)
		mvec3_set_z(new_pos, cur.z)
		self._unit:movement():set_position(new_pos)
		mvec3_set(self._last_velocity_xy, vel)
		self._mm_as_last_pos = self._mm_as_last_pos or Vector3()
		mvec3_set(self._mm_as_last_pos, self._pos)
		self._mm_as_last_dt = dt
		self._mm_as_spd2 = self._mm_as_spd1 or mvec3_len(vel)
		self._mm_as_spd1 = mvec3_len(vel)
	else
		self._mm_as_vel = nil
		self._mm_as_last_pos = nil
	end

	return ret
end
