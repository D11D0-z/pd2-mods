local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[102431] = "_inspector",
	[101927] = "_camera_room",
	[100972] = "_phone",
	[102846] = "_car",
	[102856] = "_button",
	[100962] = "_office_safe",
	[102889] = "_briefcase_red",
	[102890] = "_briefcase_green",
	[102894] = "_briefcase_blue",
	[100645] = { flag = "_pc", rand = 1 },
	[101033] = { flag = "_pc", rand = 8 },
	[102877] = { flag = "_lab_safe_code", rand = 2 },
	[102878] = { flag = "_lab_safe_code", rand = 2 },
	[102879] = { flag = "_lab_safe_code", rand = 2 },
	[101079] = { flag = "_office_safe_code", rand = 10 },
	[101081] = { flag = "_office_safe_code", rand = 1 },
	[101082] = { flag = "_office_safe_code", rand = 1 },
	[101083] = { flag = "_office_safe_code", rand = 1 },
	[101642] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["spawnkeycard"] = _tmp_data[_level_id]["spawnkeycard"] or 0
		_tmp_data[_level_id]["spawnkeycard"] = _tmp_data[_level_id]["spawnkeycard"] + 1
		if _tmp_data[_level_id]["spawnkeycard"] == 1 then
			local _keycard_A = RNGModifier:SafeGetData(_level_id, "_keycard_A") or 0
			_keycard_A = _keycard_A - 1
			if _keycard_A > 0 then
				rand = _keycard_A
			end
		else
			local _keycard_B = RNGModifier:SafeGetData(_level_id, "_keycard_B") or 0
			_keycard_B = _keycard_B - 1
			if _keycard_B > 0 then
				rand = _keycard_B
			end
		end
		return rand
	end
}
