local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101823] = "_puzzle",
	[101111] = "_camera_room",
	[101109] = "_alarm_box",
	[102895] = "_keys",
	[102752] = "_power_switch",
	[102478] = "_hack_box",
	[103330] = "_keycard_1",
	[102403] = "_keycard_2",
	[102485] = "_locker",
	[102402] = "_crowbar",
	[102661] = "_crate_stairs",
	[100126] = "_spawn",
	[101859] = { flag = "_easy_code_1", rand = 1 },
	[101860] = { flag = "_easy_code_1", rand = 1 },
	[101861] = { flag = "_easy_code_1", rand = 1 },
	[101862] = { flag = "_easy_code_1", rand = 1 },
	[101902] = { flag = "_easy_code_2", rand = 1 },
	[101903] = { flag = "_easy_code_2", rand = 1 },
	[101904] = { flag = "_easy_code_2", rand = 1 },
	[101905] = { flag = "_easy_code_2", rand = 1 },
	[101951] = { flag = "_easy_code_3", rand = 1 },
	[101952] = { flag = "_easy_code_3", rand = 2 },
	[101953] = { flag = "_easy_code_3", rand = 2 },
	[101954] = { flag = "_easy_code_3", rand = 2 },
	[102028] = { flag = "_easy_code_4", rand = 1 },
	[102029] = { flag = "_easy_code_4", rand = 1 },
	[102030] = { flag = "_easy_code_4", rand = 1 },
	[102031] = { flag = "_easy_code_4", rand = 1 },
	[101323] = { flag = "_wires", rand = 1 },
	[101324] = { flag = "_wires", rand = 2 },
	[101325] = { flag = "_wires", rand = 3 },
	[101326] = { flag = "_wires", rand = 4 },
	[102360] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["spawncrate"] = _tmp_data[_level_id]["spawncrate"] or 0
		_tmp_data[_level_id]["spawncrate"] = _tmp_data[_level_id]["spawncrate"] + 1
		if _tmp_data[_level_id]["spawncrate"] == 1 then
			local _crate_A = RNGModifier:SafeGetData(_level_id, "_crate_A") or 0
			_crate_A = _crate_A - 1
			if _crate_A > 0 then
				rand = _crate_A
			end
		else
			local _crate_B = RNGModifier:SafeGetData(_level_id, "_crate_B") or 0
			_crate_B = _crate_B - 1
			if _crate_B > 0 then
				rand = _crate_B
			end
		end
		return rand
	end
}
