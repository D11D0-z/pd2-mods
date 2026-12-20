local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101364] = "_camera",
	[101654] = "_pc",
	[100186] = "_validation",
	[103781] = "_usb",
	[102323] = "_generator",
	[102803] = "_blowtorch_l",
	[102814] = "_blowtorch_r",
	[102263] = "_bridge",
	[102351] = "_laptop",
	[101672] = "_server",
	[103169] = "_keycard",
	[102422] = "_purity",
	[102424] = "_purity",
	[102431] = "_purity",
	[102417] = "_well",
	[102764] = "_hint",
	[102765] = "_hint",
	[103393] = { flag = "_office_code", rand = 1 },
	[103394] = { flag = "_office_code", rand = 1 },
	[103395] = { flag = "_office_code", rand = 1 },
	[103396] = { flag = "_office_code", rand = 1 },
	[102368] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["spawnphone"] = _tmp_data[_level_id]["spawnphone"] or 0
		_tmp_data[_level_id]["spawnphone"] = _tmp_data[_level_id]["spawnphone"] + 1
		if _tmp_data[_level_id]["spawnphone"] == 1 then
			local _phone_A = RNGModifier:SafeGetData(_level_id, "_phone_A") or 0
			_phone_A = _phone_A - 1
			if _phone_A > 0 then
				rand = _phone_A
			end
		else
			local _phone_B = RNGModifier:SafeGetData(_level_id, "_phone_B") or 0
			_phone_B = _phone_B - 1
			if _phone_B > 0 then
				rand = _phone_B
			end
		end
		return rand
	end
}
