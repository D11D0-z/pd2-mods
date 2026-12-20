local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[100694] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["pick_2"] = _tmp_data[_level_id]["pick_2"] or 0
		_tmp_data[_level_id]["pick_2"] = _tmp_data[_level_id]["pick_2"] + 1
		if _tmp_data[_level_id]["pick_2"] == 1 then
			local _crowbar_A = RNGModifier:SafeGetData(_level_id, "_crowbar_A") or 0
			_crowbar_A = _crowbar_A - 1
			if _crowbar_A > 0 then
				rand = _crowbar_A
			end
		else
			local _crowbar_B = RNGModifier:SafeGetData(_level_id, "_crowbar_B") or 0
			_crowbar_B = _crowbar_B - 1
			if _crowbar_B > 0 then
				rand = _crowbar_B
			end
		end
		return rand
	end,
	[103172] = "_containerA",
	[100238] = "_containerB",
	[103622] = "_cage",
	[106081] = "_escape",
	[107061] = "_loot",
	[105515] = "_ammo_bag",
	[105514] = "_doctor_bag"
}
