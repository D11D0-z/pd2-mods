function JobManager:heat_to_experience_value(heat)
	local value = 100
	if heat > 0 then
		local x = heat
		value = math.clamp(-0.00032 * x * x * x + 0.048 * x * x - 0.6 * x, 0, 100)
		value = math.max(value * (tweak_data.narrative.HEATED_MAX_XP_MUL - 1), 0) + 100
	end

	return math.round(value)
end
