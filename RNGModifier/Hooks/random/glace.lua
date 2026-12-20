local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[100074] = function(self, rand)
		local _random_correct_bus = RNGModifier:SafeGetData(_level_id, "_random_correct_bus") or 0
		_random_correct_bus = _random_correct_bus - 1
		if _random_correct_bus > 0 then
			if _random_correct_bus == 1 then
				rand = 2
			elseif _random_correct_bus == 2 then
				rand = 3
			elseif _random_correct_bus == 3 then
				rand = 1
			elseif _random_correct_bus == 4 then
				rand = 4
			end
		end
		return rand
	end,
	[102956] = "_loot"
}
