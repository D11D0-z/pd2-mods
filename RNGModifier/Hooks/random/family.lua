local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[100028] = "_rand_keypad",
	[100751] = "_rand_escape",
	[101332] = "_rand_safe",
	[102619] = "_escape_day",
	[100033] = function(self, rand)
		local n_rand = self:PickRandomFromList(rand, "_camera_001")
		if n_rand == 1 then
			_tmp_data["family"] = _tmp_data["family"] or {}
			if not _tmp_data["family"]["_camera_001"] then
				_tmp_data["family"]["_camera_001"] = true
				rand = 1
			elseif rand == 1 then
				local __try = 50
				while rand == 1 and __try > 0 do
					__try = __try - 1
					rand = math.random(#self._unused_randoms)
				end
			end
		elseif n_rand == 2 and rand == 1 then
			local __try = 50
			while rand == 1 and __try > 0 do
					__try = __try - 1
				rand = math.random(#self._unused_randoms)
			end
		end
		return rand
	end
}
