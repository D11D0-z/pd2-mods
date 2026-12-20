local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[103010] = "_camera",
	[103414] = "_artifact",
	[102416] = "_escape_day",
	[100515] = function(self, rand)
		local _paintings = RNGModifier:SafeGetData(_level_id, "_paintings") or 0
		_paintings = _paintings - 1
		if _paintings > 0 then
			rand = 35
		end
		return rand
	end
}
