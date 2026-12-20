local DI = VHUDPlus.settings.DamageIndicator
if _G.IS_VR or not DI.ENABLED then
	return
end

local script = RequiredScript:lower()

if script == "lib/managers/hud/hudhitdirection" then
	local TYPES = { HEALTH = 1, ARMOUR = 2, VEHICLE = 3, CRIT = 4, FRIENDLY_FIRE = 5 }
	local TYPE_COLORS = { "HEALTH_COLOR", "SHIELD_COLOR", "VEHICLE_COLOR", "CRIT_COLOR", "FRIENDLY_FIRE_COLOR" }
	HUDHitDirection.indicator_count = 0
	HUDHitDirection.DAMAGE_TYPES = TYPES

	local mvec_set, mvec_sub, mvec_cross, mvec_norm, mvec_dot = mvector3.set, mvector3.subtract, mvector3.cross, mvector3.normalize, mvector3.dot
	local math_atan2, math_sin, math_cos, math_sqrt, math_clamp = math.atan2, math.sin, math.cos, math.sqrt, math.clamp
	local to_hit = Vector3()
	local right = Vector3()

	local init = HUDHitDirection.init
	function HUDHitDirection:init(...)
		init(self, ...)
		local panel = self._hit_direction_panel
		if alive(self._hud_panel) and alive(panel) then
			panel:set_size(self._hud_panel:w(), self._hud_panel:h())
			panel:set_center(panel:parent():w() * 0.5, panel:parent():h() * 0.5)
		end
	end

	local add_hit_indicator = HUDHitDirection._add_hit_indicator
	function HUDHitDirection:_add_hit_indicator(...)
		HUDHitDirection.PANEL_SIZE = DI.SIZE
		if self.indicator_count < DI.MAX_AMOUNT then
			self.indicator_count = self.indicator_count + 1
			add_hit_indicator(self, ...)
		end
	end

	function HUDHitDirection:_get_indicator_color(damage_type, t)
		local setting = TYPE_COLORS[damage_type]
		return setting and VHUDPlus:getColor(DI[setting]) or Color(1, t, t)
	end

	function HUDHitDirection:_animate(indicator, data, remove_func)
		local duration = DI.DURATION
		local panel = self._hit_direction_panel
		local setting = TYPE_COLORS[data.damage_type]
		data.duration = duration
		data.t = 0
		while data.t < duration do
			data.t = data.t + coroutine.yield()
			if alive(indicator) then
				local o = data.t / duration
				indicator:set_color(setting and VHUDPlus:getColor(DI[setting]) or Color(1, o, o))
				indicator:set_alpha(math_clamp(math_sin(o * 180), 0, 1))
				local player = managers.player:player_unit()
				local camera = player and player:camera()
				if camera then
					local angle = data.fixed_angle
					if angle == nil then
						local fwd = camera:forward()
						mvec_set(to_hit, camera:position())
						mvec_sub(to_hit, data.origin)
						mvec_cross(right, fwd, math.UP)
						mvec_norm(right)
						angle = math_atan2(-mvec_dot(to_hit, right), mvec_dot(to_hit, fwd))
					end
					local r = HUDHitDirection.PANEL_SIZE + (1 - math_sqrt(o)) * 100
					indicator:set_rotation(90 - angle)
					indicator:set_center(panel:w() * 0.5 - math_sin(angle + 180) * r, panel:h() * 0.5 - math_cos(angle + 180) * r)
				end
			end
		end
		remove_func(indicator, data)
	end

	local remove = HUDHitDirection._remove
	function HUDHitDirection:_remove(...)
		if not self.indicator_count then
			return remove(self, ...)
		end
		self.indicator_count = self.indicator_count - 1
	end

elseif script == "lib/units/beings/player/playerdamage" then
	local function friendly_fire(self, attack_data, needs_range)
		local position = attack_data.position or attack_data.col_ray.position
		if not (alive(self._unit) and position) then
			return
		end
		local in_range = not needs_range and attack_data.range == nil or mvector3.distance(position, self._unit:position()) <= attack_data.range
		if in_range and self:_chk_can_take_dmg() and not (self._god_mode or self._invulnerable or self._mission_damage_blockers.invulnerable or self:incapacitated() or self._bleed_out) then
			self:_hit_direction(attack_data.position, attack_data.col_ray and attack_data.col_ray.ray, HUDHitDirection.DAMAGE_TYPES.FRIENDLY_FIRE)
		end
	end

	local damage_explosion = PlayerDamage.damage_explosion
	function PlayerDamage:damage_explosion(attack_data, ...)
		damage_explosion(self, attack_data, ...)
		friendly_fire(self, attack_data, true)
	end

	local damage_fire = PlayerDamage.damage_fire
	function PlayerDamage:damage_fire(attack_data, ...)
		damage_fire(self, attack_data, ...)
		friendly_fire(self, attack_data, false)
	end

	function PlayerDamage:_hit_direction(position, direction, damage_type)
		if not position then
			return
		end
		local types = HUDHitDirection.DAMAGE_TYPES
		damage_type = damage_type or self:get_real_armor() > 0 and types.ARMOUR or self:get_real_health() / self:_max_health() <= 0.2 and types.CRIT or types.HEALTH
		managers.hud:on_hit_direction(position, damage_type)
		if not direction then
			return
		end
		local env = managers.environment_controller
		local fwd = self._unit:camera():forward()
		local infront = math.dot(fwd, direction)
		if infront < -0.9 then
			env:hit_feedback_front()
		elseif infront > 0.9 then
			env:hit_feedback_back()
		else
			local polar = fwd:to_polar_with_reference(-direction, math.UP)
			local d = Vector3(polar.spin, polar.pitch, 0):normalized()
			if math.abs(d.y) < math.abs(d.x) then
				if d.x < 0 then
					env:hit_feedback_left()
				else
					env:hit_feedback_right()
				end
			elseif d.y < 0 then
				env:hit_feedback_up()
			else
				env:hit_feedback_down()
			end
		end
	end
end
