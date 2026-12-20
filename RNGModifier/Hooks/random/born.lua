local RNGModifier = rawget(_G, "RNGModifier")
local _tmp_data = RNGModifier._random_tmp
local _level_id = RNGModifier._random_level

RNGModifier._random_ids = {
	[101147] = "_random_truck_location",
	[100285] = "_ammo_bag",
	[100412] = "_grenade_case",
	[100404] = "_doctor_bag",
	[100424] = "_skull",
	[100264] = "_crate",
	[103045] = "_engine",
	[100087] = "_small_part",
	[100727] = function(self, rand)
		_tmp_data[_level_id] = _tmp_data[_level_id] or {}
		_tmp_data[_level_id]["spawnbig_part"] = _tmp_data[_level_id]["spawnbig_part"] or 0
		_tmp_data[_level_id]["spawnbig_part"] = _tmp_data[_level_id]["spawnbig_part"] + 1
		if _tmp_data[_level_id]["spawnbig_part"] == 1 then
			local _big_part_A = RNGModifier:SafeGetData(_level_id, "_big_part_A") or 0
			_big_part_A = _big_part_A - 1
			if _big_part_A > 0 then
				rand = _big_part_A
			end
		else
			local _big_part_B = RNGModifier:SafeGetData(_level_id, "_big_part_B") or 0
			_big_part_B = _big_part_B - 1
			if _big_part_B > 0 then
				rand = _big_part_B
			end
		end
		return rand
	end
}
