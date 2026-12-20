local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101695] = "_panic_hector",
	[100697] = "_camera",
	[102122] = "_rock",
	[102972] = "_ladder",
	[101441] = "_alarm_box",
	[101529] = "_boss",
	[101783] = function(self, rand)
		local _code_fetch = self:PickRandomFromList(rand, "_vault_type_1")
		if _code_fetch == 1 or _code_fetch == 2 then
			rand = _code_fetch
		end
		return rand
	end,
	[101710] = "_vault_type_2",
	[103006] = "_assets",
	[103010] = "_body_bag",
	[101779] = "_pole",
	[102225] = "_l_fence",
	[102226] = "_r_fence",
	[102141] = "_entry",
	[101691] = { flag = "_easy_laptop", rand = 3 },
	[101724] = { flag = "_easy_laptop", rand = 6 },
	[101726] = { flag = "_easy_laptop", rand = 8 },
	[101727] = { flag = "_easy_laptop", rand = 8 },
	[101728] = { flag = "_easy_laptop", rand = 7 },
	[101729] = { flag = "_easy_laptop", rand = 8 },
	[102309] = { flag = "_drill", rand = 7 },
	[102310] = { flag = "_drill", rand = 7 },
	[102311] = { flag = "_drill", rand = 6 },
	[102312] = { flag = "_drill", rand = 6 },
	[102313] = { flag = "_drill", rand = 6 },
	[102314] = { flag = "_drill", rand = 6 },
	[101899] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["select_keycard_003"] = _tmp_data[_level_id]["select_keycard_003"] or 0
		_tmp_data[_level_id]["select_keycard_003"] = _tmp_data[_level_id]["select_keycard_003"] + 1
		if _tmp_data[_level_id]["select_keycard_003"] == 1 then
			local _keycard_A = RNGModifier:SafeGetData(_level_id, "_keycard_A") or 0
			_keycard_A = _keycard_A - 1
			if _keycard_A > 0 then
				rand = _keycard_A
			end
		else
			local _keycard_B = RNGModifier:SafeGetData(_level_id, "_keycard_B") or 0
			_keycard_B = _keycard_B - 1
			local _keycard_C = RNGModifier:SafeGetData(_level_id, "_keycard_C") or 0
			_keycard_C = _keycard_C - 1
			if _keycard_B > 0 then
				rand = _keycard_B
			elseif _keycard_C > 0 then
				rand = _keycard_C
			end
		end
		return rand
	end,
	[101222] = "_select_chopper"
}
