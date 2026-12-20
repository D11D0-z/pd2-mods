local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[105038] = "_keycard",
	[104404] = "_ammo_bag",
	[104403] = "_grenade_case",
	[104402] = "_doctor_bag",
	[101288] = { flag = "_pig", rand = 14 },
	[100846] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["spawngas1"] = _tmp_data[_level_id]["spawngas1"] or 0
		_tmp_data[_level_id]["spawngas1"] = _tmp_data[_level_id]["spawngas1"] + 1
		if _tmp_data[_level_id]["spawngas1"] == 1 then
			local _gas1_A = RNGModifier:SafeGetData(_level_id, "_gas1_A") or 0
			_gas1_A = _gas1_A - 1
			if _gas1_A > 0 then
				rand = _gas1_A
			end
		else
			local _gas1_B = RNGModifier:SafeGetData(_level_id, "_gas1_B") or 0
			_gas1_B = _gas1_B - 1
			if _gas1_B > 0 then
				rand = _gas1_B
			end
		end
		return rand
	end,
	[103178] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["spawngas2"] = _tmp_data[_level_id]["spawngas2"] or 0
		_tmp_data[_level_id]["spawngas2"] = _tmp_data[_level_id]["spawngas2"] + 1
		if _tmp_data[_level_id]["spawngas2"] == 1 then
			local _gas2_A = RNGModifier:SafeGetData(_level_id, "_gas2_A") or 0
			_gas2_A = _gas2_A - 1
			if _gas2_A > 0 then
				rand = _gas2_A
			end
		else
			local _gas2_B = RNGModifier:SafeGetData(_level_id, "_gas2_B") or 0
			_gas2_B = _gas2_B - 1
			local _gas2_C = RNGModifier:SafeGetData(_level_id, "_gas2_C") or 0
			_gas2_C = _gas2_C - 1
			local _gas2_D = RNGModifier:SafeGetData(_level_id, "_gas2_D") or 0
			_gas2_D = _gas2_D - 1
			if _gas2_B > 0 then
				rand = _gas2_B
			elseif _gas2_C > 0 then
				rand = _gas2_C
			end
		end
		return rand
	end,
	[103179] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["spawngas3"] = _tmp_data[_level_id]["spawngas3"] or 0
		_tmp_data[_level_id]["spawngas3"] = _tmp_data[_level_id]["spawngas3"] + 1
		if _tmp_data[_level_id]["spawngas3"] == 1 then
			local _gas3_A = RNGModifier:SafeGetData(_level_id, "_gas3_A") or 0
			_gas3_A = _gas3_A - 1
			if _gas3_A > 0 then
				rand = _gas3_A
			end
		else
			local _gas3_B = RNGModifier:SafeGetData(_level_id, "_gas3_B") or 0
			_gas3_B = _gas3_B - 1
			local _gas3_C = RNGModifier:SafeGetData(_level_id, "_gas3_C") or 0
			_gas3_C = _gas3_C - 1
			local _gas3_D = RNGModifier:SafeGetData(_level_id, "_gas3_D") or 0
			_gas3_D = _gas3_D - 1
			if _gas3_B > 0 then
				rand = _gas3_B
			elseif _gas3_C > 0 then
				rand = _gas3_C
			end
		end
		return rand
	end
}
