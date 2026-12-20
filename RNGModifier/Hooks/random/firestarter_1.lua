local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[102208] = "_ehangar",
	[103396] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["RandomizeHanger001"] = _tmp_data[_level_id]["RandomizeHanger001"] or 0
		_tmp_data[_level_id]["RandomizeHanger001"] = _tmp_data[_level_id]["RandomizeHanger001"] + 1
		if _tmp_data[_level_id]["RandomizeHanger001"] == 1 then
			local _hangar_1 = RNGModifier:SafeGetData(_level_id, "_hangar_1") or 0
			_hangar_1 = _hangar_1 - 1
			if _hangar_1 > 0 then
				rand = _hangar_1
			end
		else
			local _hangar_2 = RNGModifier:SafeGetData(_level_id, "_hangar_2") or 0
			_hangar_2 = _hangar_2 - 1
			if _hangar_2 > 0 then
				rand = _hangar_2
			end
		end
		return rand
	end,
	[102794] = "_gas"
}
