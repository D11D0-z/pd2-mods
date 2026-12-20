local scratch = Vector3()
local TOLERANCE = 250000

local function expire(list, slot, t)
	for i = #list, 1, -1 do
		if list[i][slot] < t then table.remove(list, i) end
	end
end

function RaycastWeaponBase:_check_alert(rays, fire_pos, direction, user_unit)
	if self:gadget_overrides_weapon_functions() and self:gadget_function_override("_check_alert", self, rays, fire_pos, direction, user_unit) ~= nil then
		return
	end

	local group_ai = managers.groupai:state()
	local t = TimerManager:game():time()
	local exp_t = t + 1.5
	local dis = mvector3.distance_sq
	local alerts = self._alert_events
	local alert_rad = self._alert_size / 4
	local filter = self._setup.alert_filter

	mvector3.set(scratch, direction)
	mvector3.multiply(scratch, -alert_rad)
	mvector3.add(scratch, fire_pos)

	local from_pos

	expire(alerts, 3, t)
	for _, ray in ipairs(rays) do
		local pos = ray.position
		for i = #alerts, 1, -1 do
			if dis(alerts[i][1], pos) < TOLERANCE and dis(alerts[i][2], scratch) < TOLERANCE then
				pos = nil
				break
			end
		end
		if pos then
			from_pos = from_pos or mvector3.copy(scratch)
			alerts[#alerts + 1] = { pos, from_pos, exp_t }
			group_ai:propagate_alert({ "bullet", pos, alert_rad, filter, user_unit, from_pos })
		end
	end

	local fires = self._alert_fires
	for i = #fires, 1, -1 do
		if fires[i][2] < t then
			table.remove(fires, i)
		elseif dis(fires[i][1], fire_pos) < TOLERANCE then
			return
		end
	end
	from_pos = from_pos or mvector3.copy(scratch)
	fires[#fires + 1] = { fire_pos, exp_t }
	group_ai:propagate_alert({ "bullet", fire_pos, self._alert_size, filter, user_unit, from_pos })
end
